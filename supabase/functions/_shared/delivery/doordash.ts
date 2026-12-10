// DoorDash Drive (v2) — white-label delivery. Credentials live only in
// Supabase secrets: DOORDASH_DEVELOPER_ID, DOORDASH_KEY_ID,
// DOORDASH_SIGNING_SECRET, DOORDASH_WEBHOOK_SECRET (the Authorization header
// value configured for webhooks in the DoorDash Developer Portal).
import type {
  DeliveryEvent,
  DeliveryProvider,
  DeliveryStatus,
  DispatchRequest,
  DispatchResult,
  Driver,
} from "./types.ts";
import { env } from "../http.ts";

const API = "https://openapi.doordash.com/drive/v2";

const b64url = (bytes: Uint8Array) =>
  btoa(String.fromCharCode(...bytes)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
const b64urlJson = (v: unknown) => b64url(new TextEncoder().encode(JSON.stringify(v)));
const fromB64url = (s: string) =>
  Uint8Array.from(atob(s.replace(/-/g, "+").replace(/_/g, "/")), (c) => c.charCodeAt(0));

/** DoorDash's DD-JWT-V1: HS256 with the base64url-decoded signing secret. */
export async function doordashJwt(
  developerId: string,
  keyId: string,
  signingSecret: string,
  nowSeconds = Math.floor(Date.now() / 1000),
): Promise<string> {
  const header = b64urlJson({ alg: "HS256", typ: "JWT", "dd-ver": "DD-JWT-V1" });
  const payload = b64urlJson({
    aud: "doordash",
    iss: developerId,
    kid: keyId,
    iat: nowSeconds,
    exp: nowSeconds + 300,
  });
  const key = await crypto.subtle.importKey(
    "raw",
    fromB64url(signingSecret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = new Uint8Array(
    await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(`${header}.${payload}`)),
  );
  return `${header}.${payload}.${b64url(sig)}`;
}

/** DoorDash event/status names → ours. */
export function mapDoordashStatus(name: string): DeliveryStatus | null {
  switch (name.toUpperCase()) {
    case "CREATED":
    case "DELIVERY_CREATED":
      return "created";
    case "DASHER_CONFIRMED":
    case "CONFIRMED":
      return "assigned";
    case "DASHER_CONFIRMED_PICKUP_ARRIVAL":
    case "ENROUTE_TO_PICKUP":
    case "ARRIVED_AT_PICKUP":
      return "arriving_pickup";
    case "DASHER_PICKED_UP":
    case "PICKED_UP":
      return "picked_up";
    case "DASHER_CONFIRMED_DROPOFF_ARRIVAL":
    case "ENROUTE_TO_DROPOFF":
    case "ARRIVED_AT_DROPOFF":
      return "arriving_dropoff";
    case "DASHER_DROPPED_OFF":
    case "DELIVERED":
      return "delivered";
    case "DELIVERY_CANCELLED":
    case "CANCELLED":
      return "cancelled";
    case "DELIVERY_RETURNED":
    case "RETURNED":
      return "failed";
    default:
      return null;
  }
}

function driverFrom(b: Record<string, any>): Driver | undefined {
  const d: Driver = {};
  if (b.dasher_name) d.name = b.dasher_name;
  if (b.dasher_dropoff_phone_number ?? b.dasher_phone_number) {
    d.phone = b.dasher_dropoff_phone_number ?? b.dasher_phone_number;
  }
  if (b.dasher_location?.lat != null) {
    d.lat = Number(b.dasher_location.lat);
    d.lng = Number(b.dasher_location.lng);
  }
  if (b.dasher_vehicle_make) {
    d.vehicle = [b.dasher_vehicle_make, b.dasher_vehicle_model].filter(Boolean).join(" ");
  }
  return Object.keys(d).length ? d : undefined;
}

/** Constant-time string compare for webhook secrets. */
function same(a: string, b: string) {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

async function call(method: string, path: string, body?: unknown) {
  const jwt = await doordashJwt(
    env("DOORDASH_DEVELOPER_ID"),
    env("DOORDASH_KEY_ID"),
    env("DOORDASH_SIGNING_SECRET"),
  );
  const res = await fetch(`${API}${path}`, {
    method,
    headers: { Authorization: `Bearer ${jwt}`, "Content-Type": "application/json" },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await res.text();
  if (!res.ok) throw new Error(`doordash ${res.status}: ${text.slice(0, 300)}`);
  return text ? JSON.parse(text) : {};
}

export function doordashConfigured() {
  return !!(env("DOORDASH_DEVELOPER_ID") && env("DOORDASH_KEY_ID") &&
    env("DOORDASH_SIGNING_SECRET"));
}

/** Request body for "create delivery" (pure, unit-tested). */
export function doordashCreateBody(req: DispatchRequest) {
  return {
    external_delivery_id: req.orderId,
    pickup_address: req.pickup.address,
    pickup_business_name: req.pickup.name,
    pickup_phone_number: req.pickup.phone,
    pickup_reference_tag: `Order #${req.shortCode}`,
    dropoff_address: req.dropoff.address,
    dropoff_location: { lat: req.dropoff.lat, lng: req.dropoff.lng },
    dropoff_phone_number: req.dropoff.phone,
    dropoff_contact_given_name: req.dropoff.name,
    dropoff_instructions: req.dropoff.instructions ?? "",
    order_value: req.orderValueCents,
    tip: req.tipCents,
    ...(req.pickupAt ? { pickup_time: req.pickupAt } : {}),
  };
}

export const doordash: DeliveryProvider = {
  name: "doordash",
  async create(req: DispatchRequest): Promise<DispatchResult> {
    const r = await call("POST", "/deliveries", doordashCreateBody(req));
    return {
      externalId: r.external_delivery_id ?? req.orderId,
      status: mapDoordashStatus(r.delivery_status ?? "created") ?? "created",
      trackingUrl: r.tracking_url,
      feeCents: typeof r.fee === "number" ? r.fee : undefined,
      driver: driverFrom(r),
    };
  },
  async cancel(externalId: string) {
    await call("PUT", `/deliveries/${encodeURIComponent(externalId)}/cancel`);
  },
  parseWebhook(req: Request, raw: string): Promise<DeliveryEvent | null> {
    const secret = env("DOORDASH_WEBHOOK_SECRET");
    const auth = req.headers.get("authorization") ?? "";
    if (!secret || !same(auth, secret)) return Promise.resolve(null);
    const b = JSON.parse(raw);
    const status = mapDoordashStatus(b.event_name ?? b.delivery_status ?? "");
    if (!b.external_delivery_id || !status) return Promise.resolve(null);
    return Promise.resolve({
      externalId: b.external_delivery_id,
      status,
      trackingUrl: b.tracking_url,
      driver: driverFrom(b),
      feeCents: typeof b.fee === "number" ? b.fee : undefined,
    });
  },
};
