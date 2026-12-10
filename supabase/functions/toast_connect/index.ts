// toast_connect — owner-facing link management for one location:
//   link     verify the Toast restaurant GUID and store the link (mapping)
//   config   list Toast dining options, payment types, discounts, charges
//   map      save the GUID mapping
//   status   testing / live / paused (+ where the kitchen runs)
//   unlink   back to a Prime29-only store
import { z } from "zod";
import { handler, HttpError, json, parseBody } from "../_shared/http.ts";
import { adminClient } from "../_shared/supabase.ts";
import { toastClient, toastEnabled, ToastError } from "../_shared/toast/client.ts";
import { TOAST_PATHS } from "../_shared/toast/paths.ts";
import { configList } from "../_shared/toast/types.ts";
import { goLiveProblems, requireLocationRole } from "../_shared/toast/auth.ts";

const guid = z.string().uuid();
const mapping = z.object({
  dining_option_delivery: guid.nullable(),
  dining_option_takeout: guid.nullable(),
  dining_option_curbside: guid.nullable(),
  revenue_center_guid: guid.nullable(),
  alt_payment_type_guid: guid.nullable(),
  discount_promo_guid: guid.nullable(),
  discount_reward_guid: guid.nullable(),
  service_charge_delivery_guid: guid.nullable(),
  service_charge_service_guid: guid.nullable(),
  service_charge_other_guid: guid.nullable(),
}).partial();

const schema = z.discriminatedUnion("action", [
  z.object({ action: z.literal("link"), location_id: guid, restaurant_guid: guid }),
  z.object({ action: z.literal("config"), location_id: guid }),
  z.object({ action: z.literal("map"), location_id: guid, mapping }),
  z.object({
    action: z.literal("status"),
    location_id: guid,
    status: z.enum(["testing", "live", "paused"]),
    kitchen_source: z.enum(["prime29", "toast"]).optional(),
  }),
  z.object({ action: z.literal("unlink"), location_id: guid }),
]);

Deno.serve(handler(async (req) => {
  const body = await parseBody(req, schema);
  const db = adminClient();
  await requireLocationRole(
    req,
    db,
    body.location_id,
    body.action === "config" ? "manager" : "owner",
  );
  const needToast = () => {
    if (!toastEnabled()) {
      throw new HttpError(
        409,
        "toast_off",
        "Toast sync is off. Add the Toast credentials, then try again.",
      );
    }
    return toastClient(db);
  };

  switch (body.action) {
    case "link": {
      const client = needToast();
      let name: string | null = null;
      try {
        const r = await client.get<any>(
          TOAST_PATHS.restaurant(body.restaurant_guid),
          body.restaurant_guid,
        );
        name = r?.general?.name ?? r?.name ?? null;
      } catch (e) {
        if (e instanceof ToastError && (e.status === 403 || e.status === 404)) {
          throw new HttpError(
            400,
            "not_connected",
            "Toast doesn't know that restaurant, or our integration isn't enabled for it yet.",
          );
        }
        throw e;
      }
      const { error } = await db.from("toast_location_links").upsert({
        location_id: body.location_id,
        restaurant_guid: body.restaurant_guid,
        status: "mapping",
        last_error: null,
      });
      if (error) {
        throw error.code === "23505"
          ? new HttpError(409, "taken", "That Toast restaurant is already linked to another store.")
          : error;
      }
      await db.from("locations").update({ pos_provider: "toast" }).eq("id", body.location_id);
      return json({ name });
    }
    case "config": {
      const client = needToast();
      const { data: link } = await db.from("toast_location_links").select("restaurant_guid")
        .eq("location_id", body.location_id).single();
      const r = (link as any).restaurant_guid as string;
      const read = async (path: string) => {
        try {
          return configList.parse(await client.get(path, r) ?? []).map((e) => ({
            guid: e.guid,
            name: e.name ?? e.guid,
          }));
        } catch (e) {
          console.warn("toast config", path, (e as Error).message);
          return [];
        }
      };
      const [dining, payments, discounts, charges, revenue] = await Promise.all([
        read(TOAST_PATHS.diningOptions),
        read(TOAST_PATHS.alternatePaymentTypes),
        read(TOAST_PATHS.discounts),
        read(TOAST_PATHS.serviceCharges),
        read(TOAST_PATHS.revenueCenters),
      ]);
      return json({ dining, payments, discounts, charges, revenue });
    }
    case "map": {
      const { error } = await db.from("toast_location_links")
        .update({ ...body.mapping, updated_at: new Date().toISOString() })
        .eq("location_id", body.location_id);
      if (error) throw error;
      return json({ ok: true });
    }
    case "status": {
      const { data: link } = await db.from("toast_location_links").select("*")
        .eq("location_id", body.location_id).single();
      if (!link) throw new HttpError(404, "not_linked", "Link this store to Toast first.");
      if (body.status === "live") {
        const { data: loc } = await db.from("locations").select("accepts_delivery, accepts_pickup")
          .eq("id", body.location_id).single();
        const modes = [
          ...((loc as any)?.accepts_delivery ? ["delivery"] : []),
          ...((loc as any)?.accepts_pickup ? ["pickup"] : []),
        ];
        const { count } = await db.from("toast_entity_map").select("*", {
          count: "exact",
          head: true,
        })
          .eq("location_id", body.location_id).eq("entity", "item");
        const problems = goLiveProblems(link, modes, (count ?? 0) > 0);
        if (problems.length) throw new HttpError(422, "not_ready", problems.join(" "));
      }
      await db.from("toast_location_links").update({
        status: body.status,
        updated_at: new Date().toISOString(),
      })
        .eq("location_id", body.location_id);
      if (body.kitchen_source) {
        await db.from("locations").update({ kitchen_source: body.kitchen_source }).eq(
          "id",
          body.location_id,
        );
      }
      return json({ ok: true });
    }
    case "unlink": {
      await db.from("toast_location_links").delete().eq("location_id", body.location_id);
      await db.from("locations").update({ pos_provider: "none", kitchen_source: "prime29" })
        .eq("id", body.location_id);
      return json({ ok: true });
    }
  }
}));
