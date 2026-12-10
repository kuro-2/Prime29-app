// toast_webhook — one public endpoint for every Toast webhook category.
// Verifies Toast-Signature with that category's secret, dedupes by event
// GUID, then routes: menus → menu sync, stock → stock sync, orders →
// status, partners → link status. Always 200 once stored, so Toast
// doesn't retry events we've already got.
import { env, handler, HttpError, json } from "../_shared/http.ts";
import { adminClient } from "../_shared/supabase.ts";
import { toastClient, toastEnabled } from "../_shared/toast/client.ts";
import { verifyToastSignature } from "../_shared/toast/mapper.ts";
import { webhookEvent } from "../_shared/toast/types.ts";
import { TOAST_PATHS } from "../_shared/toast/paths.ts";
import { applyToastOrder, syncMenu, syncStock } from "../_shared/toast/worker.ts";

export function secretFor(category: string) {
  const c = category.toLowerCase();
  if (c.startsWith("menu")) return env("TOAST_WEBHOOK_SECRET_MENUS");
  if (c.includes("stock")) return env("TOAST_WEBHOOK_SECRET_STOCK");
  if (c.includes("order")) return env("TOAST_WEBHOOK_SECRET_ORDERS");
  if (c.includes("partner")) return env("TOAST_WEBHOOK_SECRET_PARTNER");
  return "";
}

Deno.serve(handler(async (req) => {
  if (req.method !== "POST") throw new HttpError(405, "method", "POST only");
  const raw = await req.text();
  let event;
  try {
    event = webhookEvent.parse(JSON.parse(raw));
  } catch {
    throw new HttpError(400, "bad_event", "Not a Toast event.");
  }
  const ok = await verifyToastSignature(
    raw,
    req.headers.get("Toast-Signature"),
    secretFor(event.eventCategory),
    req.headers.get("Toast-Timestamp"),
  );
  if (!ok) throw new HttpError(401, "bad_signature", "Signature check failed.");

  const db = adminClient();
  const restaurantGuid = req.headers.get("Toast-Restaurant-External-ID") ??
    (event.details as any)?.restaurantGuid ?? null;
  const { data: inserted, error } = await db.from("toast_webhook_events").upsert({
    event_guid: event.guid,
    category: event.eventCategory,
    type: event.eventType,
    restaurant_guid: restaurantGuid,
    payload: event,
  }, { onConflict: "event_guid", ignoreDuplicates: true }).select("event_guid");
  if (error) throw new HttpError(500, "store_failed", error.message);
  if (!inserted?.length) return json({ ok: true, duplicate: true });

  const { data: links } = await db.from("toast_location_links").select("location_id, status")
    .eq("restaurant_guid", restaurantGuid ?? "00000000-0000-0000-0000-000000000000");
  const locations = (links ?? []) as { location_id: string; status: string }[];
  for (const l of locations) {
    await db.from("toast_location_links").update({ last_webhook_at: new Date().toISOString() })
      .eq("location_id", l.location_id);
  }

  let errorText: string | null = null;
  try {
    const c = event.eventCategory.toLowerCase();
    const t = event.eventType.toLowerCase();
    if (c.includes("partner")) {
      const status = t.includes("removed") ? "paused" : undefined;
      for (const l of locations) {
        if (status) {
          await db.from("toast_location_links").update({
            status,
            last_error: "Toast removed this integration from the restaurant.",
          }).eq("location_id", l.location_id);
        }
      }
    } else if (toastEnabled()) {
      const client = toastClient(db);
      for (const l of locations.filter((x) => x.status === "live" || x.status === "testing")) {
        if (c.startsWith("menu")) await syncMenu(db, client, l.location_id);
        else if (c.includes("stock")) await syncStock(db, client, l.location_id);
        else if (c.includes("order")) {
          const d = event.details as any;
          const order = d?.order ??
            (d?.orderGuid || d?.guid
              ? await client.get(TOAST_PATHS.order(d.orderGuid ?? d.guid), restaurantGuid)
              : null);
          if (order) await applyToastOrder(db, order);
        }
      }
    }
  } catch (e) {
    errorText = (e as Error).message.slice(0, 500);
    console.error("toast webhook handling", event.guid, errorText);
  }
  await db.from("toast_webhook_events").update({
    processed_at: new Date().toISOString(),
    error: errorText,
  }).eq("event_guid", event.guid);
  return json({ ok: true });
}));
