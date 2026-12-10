import { assert, assertEquals } from "@std/assert";
import {
  doordashCreateBody,
  doordashJwt,
  mapDoordashStatus,
} from "../_shared/delivery/doordash.ts";
import { dispatchRequest, providerFor } from "../_shared/delivery/dispatch.ts";

const order = {
  id: "o-1",
  short_code: "A7K2",
  subtotal_cents: 2500,
  tip_cents: 400,
  promised_at: "2030-07-02T23:40:00Z",
  address_snapshot: {
    line1: "221 Washington St",
    line2: "Apt 3",
    city: "Hoboken",
    state: "NJ",
    zip: "07030",
    lat: 40.74,
    lng: -74.03,
    dropoff_type: "Leave at door",
    instructions: "Buzz 3",
  },
  customer_snapshot: { name: "Maria Lopez", phone: "+12015550101" },
};
const location = {
  phone: "+12015550100",
  line1: "1 Main St",
  city: "Hoboken",
  state: "NJ",
  zip: "07030",
  lat: 40.73,
  lng: -74.02,
};

Deno.test("dispatch request uses first name, full addresses and instructions", () => {
  const r = dispatchRequest(order, location, "Tony's Pizza");
  assertEquals(r.dropoff.name, "Maria");
  assertEquals(r.dropoff.address, "221 Washington St, Apt 3, Hoboken, NJ 07030");
  assertEquals(r.pickup.address, "1 Main St, Hoboken, NJ 07030");
  assertEquals(r.dropoff.instructions, "Leave at door. Buzz 3");
  assertEquals(r.orderValueCents, 2500);
});

Deno.test("DoorDash create body maps fields in cents", () => {
  const b = doordashCreateBody(dispatchRequest(order, location, "Tony's Pizza"));
  assertEquals(b.external_delivery_id, "o-1");
  assertEquals(b.order_value, 2500);
  assertEquals(b.tip, 400);
  assertEquals(b.pickup_reference_tag, "Order #A7K2");
  assertEquals(b.pickup_time, "2030-07-02T23:40:00Z");
  assertEquals(b.dropoff_location, { lat: 40.74, lng: -74.03 });
});

Deno.test("DoorDash JWT is HS256 DD-JWT-V1 with a verifiable signature", async () => {
  const secret = btoa("super-secret-signing-key").replace(/=+$/, "");
  const jwt = await doordashJwt("dev-1", "key-1", secret, 1_900_000_000);
  const [h, p, s] = jwt.split(".");
  const header = JSON.parse(atob(h.replace(/-/g, "+").replace(/_/g, "/")));
  const payload = JSON.parse(atob(p.replace(/-/g, "+").replace(/_/g, "/")));
  assertEquals(header, { alg: "HS256", typ: "JWT", "dd-ver": "DD-JWT-V1" });
  assertEquals(payload.iss, "dev-1");
  assertEquals(payload.kid, "key-1");
  assertEquals(payload.exp - payload.iat, 300);
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode("super-secret-signing-key"),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["verify"],
  );
  const sig = Uint8Array.from(
    atob(s.replace(/-/g, "+").replace(/_/g, "/")),
    (c) => c.charCodeAt(0),
  );
  assert(
    await crypto.subtle.verify("HMAC", key, sig, new TextEncoder().encode(`${h}.${p}`)),
  );
});

Deno.test("DoorDash statuses map onto ours", () => {
  assertEquals(mapDoordashStatus("DASHER_CONFIRMED"), "assigned");
  assertEquals(mapDoordashStatus("DASHER_PICKED_UP"), "picked_up");
  assertEquals(mapDoordashStatus("dasher_dropped_off"), "delivered");
  assertEquals(mapDoordashStatus("DELIVERY_CANCELLED"), "cancelled");
  assertEquals(mapDoordashStatus("SOMETHING_NEW"), null);
});

Deno.test("provider choice: in-house, simulator in dev, never simulated in prod", () => {
  assertEquals(providerFor("in_house"), null);
  assertEquals(providerFor("doordash", { prod: false, doordashReady: false })?.name, "simulated");
  assertEquals(providerFor("doordash", { prod: true, doordashReady: true })?.name, "doordash");
  assertEquals(providerFor("doordash", { prod: true, doordashReady: false }), null);
  assertEquals(providerFor("uber", { prod: true, doordashReady: true }), null);
});
