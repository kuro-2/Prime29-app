// toast_reconcile — nightly: compare yesterday's synced Prime29 orders
// with Toast (missing or different totals) and email owners on mismatch.
import { handler, HttpError, json } from "../_shared/http.ts";
import { adminClient } from "../_shared/supabase.ts";
import { toastClient, toastEnabled } from "../_shared/toast/client.ts";
import { TOAST_PATHS } from "../_shared/toast/paths.ts";
import { cents } from "../_shared/toast/mapper.ts";
import { isCron, liveLocations } from "../_shared/toast/auth.ts";

Deno.serve(handler(async (req) => {
  if (!isCron(req)) throw new HttpError(401, "unauthorized", "Cron only.");
  if (!toastEnabled()) return json({ enabled: false });
  const db = adminClient();
  const client = toastClient(db);
  const end = new Date();
  end.setUTCHours(9, 0, 0, 0); // ~4–5 AM Eastern: after US close-out
  const start = new Date(end.getTime() - 86_400_000);
  const day = start.toISOString().slice(0, 10);
  const out: Record<string, number> = {};

  for (const locationId of await liveLocations(db)) {
    const { data: link } = await db.from("toast_location_links").select("restaurant_guid")
      .eq("location_id", locationId).single();
    const { data: ours } = await db.from("orders")
      .select(
        "id, short_code, total_cents, tip_cents, toast_order_guid, pos_sync_status, restaurant_id",
      )
      .eq("location_id", locationId).gte("created_at", start.toISOString()).lt(
        "created_at",
        end.toISOString(),
      )
      .in("pos_sync_status", ["synced", "failed", "pending"]);
    const toast = await client.get<any[]>(TOAST_PATHS.ordersBulk, (link as any).restaurant_guid, {
      startDate: start.toISOString(),
      endDate: end.toISOString(),
      pageSize: "100",
    }) ?? [];
    const byGuid = new Map(toast.map((o) => [o.guid, o]));
    const mismatches: unknown[] = [];
    for (const o of (ours ?? []) as any[]) {
      const t = o.toast_order_guid ? byGuid.get(o.toast_order_guid) : null;
      if (!t || t.voided) {
        mismatches.push({
          order: o.short_code,
          problem: t ? "voided in Toast" : "missing in Toast",
        });
        continue;
      }
      const total = (t.checks ?? []).reduce((s: number, c: any) => s + cents(c.totalAmount), 0) +
        o.tip_cents;
      if (Math.abs(total - o.total_cents) > 1) {
        mismatches.push({
          order: o.short_code,
          problem: "total differs",
          ours: o.total_cents,
          toast: total,
        });
      }
    }
    await db.from("toast_reconcile_reports").upsert({
      location_id: locationId,
      business_date: day,
      checked: ours?.length ?? 0,
      mismatches,
    }, { onConflict: "location_id,business_date" });
    if (mismatches.length && ours?.length) {
      const { data: owners } = await db.from("restaurant_members").select("user_id")
        .eq("restaurant_id", (ours[0] as any).restaurant_id).eq("role", "owner");
      if (owners?.length) {
        await db.from("audit_log").insert({
          restaurant_id: (ours[0] as any).restaurant_id,
          action: "pos.reconcile_mismatch",
          entity: "location",
          entity_id: locationId,
          after: { day, mismatches },
        });
      }
    }
    out[locationId] = mismatches.length;
  }
  return json({ day, mismatches: out });
}));
