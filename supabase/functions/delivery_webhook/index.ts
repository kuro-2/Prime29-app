// delivery_webhook — courier status from DoorDash Drive (or the dev
// simulator). Authenticated per provider; updates the order and driver
// position via apply_delivery_update. Always 200 for events we ignore so
// providers don't retry forever.
import { handler, HttpError, json } from "../_shared/http.ts";
import { adminClient } from "../_shared/supabase.ts";
import { doordash } from "../_shared/delivery/doordash.ts";
import { simulated } from "../_shared/delivery/simulated.ts";
import { isProd } from "../_shared/http.ts";
import type { DeliveryProvider } from "../_shared/delivery/types.ts";

Deno.serve(handler(async (req) => {
  if (req.method !== "POST") throw new HttpError(405, "method", "POST only");
  const raw = await req.text();
  const providers: DeliveryProvider[] = isProd() ? [doordash] : [doordash, simulated];
  for (const p of providers) {
    let event;
    try {
      event = await p.parseWebhook(req, raw);
    } catch {
      continue;
    }
    if (!event) continue;
    const db = adminClient();
    const { data: order } = await db.from("orders").select("id")
      .eq("delivery_external_id", event.externalId).maybeSingle();
    if (!order) return json({ ok: true, ignored: "unknown delivery" });
    const res = await db.rpc("apply_delivery_update", {
      p_order: (order as any).id,
      p_status: event.status,
      p_tracking_url: event.trackingUrl ?? null,
      p_driver: event.driver ?? null,
      p_cost_cents: event.feeCents ?? null,
    });
    if (res.error) throw new HttpError(500, "update_failed", res.error.message);
    return json({ ok: true, status: res.data });
  }
  throw new HttpError(401, "unauthorized", "Unrecognised webhook.");
}));
