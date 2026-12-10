// Courier dispatch for delivery orders. A zone's provider decides who
// delivers: in-house drivers (no API call) or a white-label courier.
// Dispatch happens when the store accepts (DoorDash times the pickup from
// pickup_time); cancelling the order cancels the courier.
import type { SupabaseClient } from "@supabase/supabase-js";
import type { DeliveryProvider, DispatchRequest } from "./types.ts";
import { doordash, doordashConfigured } from "./doordash.ts";
import { simulated } from "./simulated.ts";
import { isProd } from "../http.ts";
import { onTransition } from "../hooks.ts";

/** In dev, third-party zones use the simulator until real keys exist. */
export function providerFor(
  zoneProvider: string | null | undefined,
  opts = { prod: isProd(), doordashReady: doordashConfigured() },
): DeliveryProvider | null {
  if (!zoneProvider || zoneProvider === "in_house") return null;
  if (zoneProvider === "doordash" && opts.doordashReady) return doordash;
  return opts.prod ? null : simulated;
}

export function providerByName(name: string): DeliveryProvider | null {
  if (name === "doordash") return doordash;
  if (name === "simulated") return simulated;
  return null;
}

const addressLine = (a: Record<string, any>) =>
  [a.line1, a.line2, `${a.city}, ${a.state} ${a.zip}`].filter(Boolean).join(", ");

/** Builds the provider request from our rows (pure, unit-tested). */
export function dispatchRequest(
  order: Record<string, any>,
  location: Record<string, any>,
  restaurantName: string,
): DispatchRequest {
  const a = order.address_snapshot ?? {};
  const c = order.customer_snapshot ?? {};
  return {
    orderId: order.id,
    shortCode: order.short_code,
    pickup: {
      name: restaurantName,
      phone: location.phone ?? "",
      address: addressLine(location),
      lat: location.lat,
      lng: location.lng,
    },
    dropoff: {
      name: (c.name as string | undefined)?.split(/\s+/)[0] ?? "Guest",
      phone: c.phone ?? "",
      address: addressLine(a),
      lat: a.lat,
      lng: a.lng,
      instructions: [a.dropoff_type, a.instructions].filter(Boolean).join(". ") ||
        undefined,
    },
    orderValueCents: order.subtotal_cents,
    tipCents: order.tip_cents ?? 0,
    pickupAt: order.promised_at ?? undefined,
  };
}

export type DispatchOutcome =
  | { dispatched: true; provider: string; externalId: string }
  | {
    dispatched: false;
    reason: "not_delivery" | "in_house" | "already" | "failed";
    error?: string;
  };

export async function dispatchOrder(db: SupabaseClient, orderId: string): Promise<DispatchOutcome> {
  const { data: order, error } = await db
    .from("orders")
    .select(
      "id, short_code, restaurant_id, mode, status, subtotal_cents, tip_cents, promised_at, address_snapshot, " +
        "customer_snapshot, delivery_zone_id, delivery_external_id, delivery_status, location_id, " +
        "locations(name, phone, line1, line2, city, state, zip, lat, lng), restaurants(name)",
    )
    .eq("id", orderId)
    .maybeSingle();
  if (error || !order) throw new Error(`order ${orderId}: ${error?.message ?? "not found"}`);
  const o = order as Record<string, any>;
  if (o.mode !== "delivery") return { dispatched: false, reason: "not_delivery" };
  if (o.delivery_external_id && !["cancelled", "failed"].includes(o.delivery_status)) {
    return { dispatched: false, reason: "already" };
  }
  const { data: zone } = await db.from("delivery_zones").select("provider")
    .eq("id", o.delivery_zone_id ?? "00000000-0000-0000-0000-000000000000").maybeSingle();
  const provider = providerFor((zone as any)?.provider);
  if (!provider) return { dispatched: false, reason: "in_house" };

  try {
    const res = await provider.create(dispatchRequest(o, o.locations, o.restaurants.name));
    await db.from("orders").update({ delivery_provider: (zone as any).provider }).eq("id", o.id);
    await db.rpc("apply_delivery_update", {
      p_order: o.id,
      p_status: res.status,
      p_external_id: res.externalId,
      p_tracking_url: res.trackingUrl ?? null,
      p_driver: res.driver ?? null,
      p_cost_cents: res.feeCents ?? null,
    });
    return { dispatched: true, provider: provider.name, externalId: res.externalId };
  } catch (e) {
    // Loud for the store: the board shows "Courier request failed — Retry".
    const message = (e as Error).message;
    console.error("delivery dispatch failed", o.id, message);
    await db.rpc("apply_delivery_update", { p_order: o.id, p_status: "failed" });
    await db.from("audit_log").insert({
      restaurant_id: o.restaurant_id,
      action: "delivery.dispatch_failed",
      entity: "order",
      entity_id: o.id,
      after: { error: message.slice(0, 500) },
    });
    return { dispatched: false, reason: "failed", error: message };
  }
}

export async function cancelDispatch(db: SupabaseClient, orderId: string) {
  const { data } = await db.from("orders")
    .select("delivery_provider, delivery_external_id, delivery_status")
    .eq("id", orderId).maybeSingle();
  const o = data as Record<string, any> | null;
  if (!o?.delivery_external_id || ["cancelled", "delivered"].includes(o.delivery_status)) return;
  const provider = providerFor(o.delivery_provider);
  if (provider) await provider.cancel(o.delivery_external_id);
  await db.rpc("apply_delivery_update", { p_order: orderId, p_status: "cancelled" });
}

let registered = false;

/** Call once per function that changes order status. */
export function registerDeliveryHooks() {
  if (registered) return;
  registered = true;
  onTransition(async (db, orderId, to) => {
    if (to === "accepted") await dispatchOrder(db, orderId);
    if (["cancelled", "cancelled_by_store", "rejected"].includes(to)) {
      await cancelDispatch(db, orderId);
    }
  });
}
