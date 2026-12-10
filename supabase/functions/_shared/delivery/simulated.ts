// Dev/test provider: "dispatches" instantly with a fake courier. Advance a
// delivery by POSTing { external_id, status } to delivery_webhook with the
// header x-simulated-delivery: <DELIVERY_WEBHOOK_SECRET>. Never used in prod.
import type { DeliveryEvent, DeliveryProvider, DispatchRequest, DispatchResult } from "./types.ts";
import { env } from "../http.ts";

const STATUSES = new Set([
  "created",
  "assigned",
  "arriving_pickup",
  "picked_up",
  "arriving_dropoff",
  "delivered",
  "cancelled",
  "failed",
]);

export const simulated: DeliveryProvider = {
  name: "simulated",
  create(req: DispatchRequest): Promise<DispatchResult> {
    return Promise.resolve({
      externalId: req.orderId,
      status: "assigned",
      feeCents: 0,
      driver: { name: "Sim Courier", lat: req.pickup.lat, lng: req.pickup.lng, vehicle: "Bike" },
    });
  },
  cancel(): Promise<void> {
    return Promise.resolve();
  },
  parseWebhook(req: Request, raw: string): Promise<DeliveryEvent | null> {
    const secret = env("DELIVERY_WEBHOOK_SECRET");
    if (!secret || req.headers.get("x-simulated-delivery") !== secret) return Promise.resolve(null);
    const body = JSON.parse(raw);
    if (typeof body.external_id !== "string" || !STATUSES.has(body.status)) {
      return Promise.resolve(null);
    }
    return Promise.resolve({
      externalId: body.external_id,
      status: body.status,
      driver: body.driver,
    });
  },
};
