import { assert, assertEquals, assertRejects, assertThrows } from "@std/assert";
import {
  buildToastOrder,
  type GuidLookup,
  MappingError,
  normalizeMenus,
  type OrderForToast,
  signForTest,
  toastStatus,
  totalsMatch,
  verifyToastSignature,
} from "../_shared/toast/mapper.ts";
import { ToastClient, ToastError } from "../_shared/toast/client.ts";
import { createMockToast, MOCK } from "../_shared/toast/mock_server.ts";
import { TOAST_PATHS } from "../_shared/toast/paths.ts";
import { menusV3, order as orderSchema } from "../_shared/toast/types.ts";
import { goLiveProblems } from "../_shared/toast/auth.ts";

const link = {
  dining_option_delivery: MOCK.diningDelivery,
  dining_option_takeout: MOCK.diningTakeout,
  dining_option_curbside: null,
  revenue_center_guid: MOCK.revenueCenter,
  alt_payment_type_guid: MOCK.altPayment,
  discount_promo_guid: MOCK.discountPromo,
  discount_reward_guid: MOCK.discountReward,
  service_charge_delivery_guid: MOCK.chargeDelivery,
  service_charge_service_guid: MOCK.chargeService,
  service_charge_other_guid: null,
};

const guids: GuidLookup = {
  item: (id) =>
    id === "marg"
      ? {
        guid: "30000000-0000-4000-8000-000000000001",
        groupGuid: "20000000-0000-4000-8000-000000000001",
      }
      : undefined,
  modifier: (id) => id === "large" ? "50000000-0000-4000-8000-000000000002" : undefined,
  modifierGroup: (id) => id === "size" ? "40000000-0000-4000-8000-000000000001" : undefined,
};

function order(over: Partial<OrderForToast> = {}): OrderForToast {
  return {
    id: "8f0e0000-0000-4000-8000-000000000001",
    short_code: "A7K2",
    mode: "delivery",
    scheduled_for: null,
    instructions: "Ring twice",
    customer_snapshot: {
      name: "Jamie Rivera",
      phone: "+1 (201) 555-0100",
      email: "j@example.test",
    },
    address_snapshot: {
      line1: "221 Washington St",
      city: "Hoboken",
      state: "NJ",
      zip: "07030",
      instructions: "Leave at door",
    },
    curbside_details: null,
    subtotal_cents: 3798,
    delivery_fee_cents: 299,
    service_fee_cents: 150,
    other_fees_cents: 0,
    tax_cents: 0,
    tip_cents: 500,
    total_cents: 4547,
    promo_discount_cents: 200,
    reward_discount_cents: 0,
    promo_code: "PIZZA2",
    items: [{
      item_id: "marg",
      name_snapshot: "Margherita",
      quantity: 2,
      notes: "Well done",
      modifiers: [
        { modifier_id: "large", group_id: "size", name: '16"' },
        { name: "Extra basil", placement: "left" },
      ],
    }],
    ...over,
  };
}

Deno.test("mapper: full delivery order", () => {
  const t = buildToastOrder(order(), link, guids) as any;
  assertEquals(t.externalId, "prime29-8f0e0000-0000-4000-8000-000000000001");
  assertEquals(t.diningOption.guid, MOCK.diningDelivery);
  assertEquals(t.deliveryInfo.zipCode, "07030");
  const check = t.checks[0];
  assertEquals(check.tabName, "Prime29 – Jamie R. #A7K2");
  assertEquals(check.customer.phone, "2015550100");
  const sel = check.selections[0];
  assertEquals(sel.quantity, 2);
  assertEquals(sel.itemGroup.guid, "20000000-0000-4000-8000-000000000001");
  assertEquals(sel.modifiers[0].optionGroup.guid, "40000000-0000-4000-8000-000000000001");
  const special = sel.modifiers.filter((m: any) => m.selectionType === "SPECIAL_REQUEST").map((
    m: any,
  ) => m.displayName);
  assertEquals(special[0], "Extra basil; Well done");
  assert(special[1].startsWith("ORDER NOTE: Ring twice"));
  assertEquals(check.appliedDiscounts[0].discountAmount, 2);
  assertEquals(check.appliedServiceCharges.map((c: any) => c.chargeAmount), [2.99, 1.5]);
  assertEquals(check.payments[0], {
    type: "OTHER",
    otherPayment: { guid: MOCK.altPayment, entityType: "AlternatePaymentType" },
    amount: 40.47,
    tipAmount: 5,
  });
});

Deno.test("mapper: pickup, scheduled, curbside falls back to takeout", () => {
  const t = buildToastOrder(
    order({
      mode: "curbside",
      scheduled_for: "2030-07-02T23:30:00Z",
      curbside_details: { color: "Red", make: "Honda", spot: "3" },
    }),
    link,
    guids,
  ) as any;
  assertEquals(t.diningOption.guid, MOCK.diningTakeout);
  assertEquals(t.promisedDate, "2030-07-02T23:30:00.000Z");
  assertEquals(t.deliveryInfo, undefined);
  assert(JSON.stringify(t).includes("Curbside: Red Honda, spot 3"));
});

Deno.test("mapper: unmapped item or missing config fails loudly", () => {
  assertThrows(
    () =>
      buildToastOrder(order({ items: [{ ...order().items[0], item_id: "nope" }] }), link, guids),
    MappingError,
  );
  assertThrows(
    () => buildToastOrder(order(), { ...link, alt_payment_type_guid: null }, guids),
    MappingError,
  );
  assertThrows(
    () => buildToastOrder(order(), { ...link, service_charge_delivery_guid: null }, guids),
    MappingError,
  );
  assertThrows(
    () => buildToastOrder(order({ address_snapshot: { line1: "x" } }), link, guids),
    MappingError,
  );
});

Deno.test("totals match within a cent", () => {
  const toast = orderSchema.parse({ checks: [{ totalAmount: 40.47, selections: [] }] });
  assert(totalsMatch(toast, 4547, 500).ok);
  assert(!totalsMatch(toast, 4600, 500).ok);
});

Deno.test("status mapping", () => {
  const o = (sels: string[], extra: any = {}) =>
    orderSchema.parse({
      guid: "g",
      checks: [{ selections: sels.map((s) => ({ fulfillmentStatus: s })) }],
      ...extra,
    });
  assertEquals(toastStatus(o(["NEW"])), null);
  assertEquals(toastStatus(o(["SENT", "NEW"])), "preparing");
  assertEquals(toastStatus(o(["READY", "SENT"])), "preparing");
  assertEquals(toastStatus(o(["READY", "READY"])), "ready");
  assertEquals(
    toastStatus(o(["READY"], { deliveryInfo: { deliveryState: "PICKED_UP" } })),
    "picked_up",
  );
  assertEquals(
    toastStatus(o(["READY"], { deliveryInfo: { deliveryState: "DELIVERED" } })),
    "delivered",
  );
  assertEquals(toastStatus(o(["NEW"], { voided: true })), "voided");
  // Prepaid orders close at once in Toast: closed ≠ picked up.
  assertEquals(toastStatus(o(["NEW"], { closedDate: "2030-01-01", paidDate: "2030-01-01" })), null);
});

Deno.test("webhook signature: valid, wrong secret, tampered", async () => {
  const raw = JSON.stringify({
    timestamp: "2030-01-01T00:00:00Z",
    eventCategory: "menus",
    eventType: "menus_updated",
    guid: "e1",
    details: {},
  });
  const sig = await signForTest("s3cret", raw + "2030-01-01T00:00:00Z");
  assert(await verifyToastSignature(raw, sig, "s3cret"));
  assert(await verifyToastSignature(raw, await signForTest("s3cret", raw), "s3cret"));
  assert(!await verifyToastSignature(raw, sig, "other"));
  assert(!await verifyToastSignature(raw.replace("e1", "e2"), sig, "s3cret"));
  assert(!await verifyToastSignature(raw, null, "s3cret"));
  assert(!await verifyToastSignature(raw, sig, ""));
});

Deno.test("menus v3 normalize", () => {
  const mock = createMockToast();
  const n = normalizeMenus(menusV3.parse(mock.state.menu));
  assertEquals(n.menus[0].groups.map((g) => g.name), ["Pizza", "Drinks"]);
  const marg: any = n.menus[0].groups[0].items[0];
  assertEquals([marg.price_cents, marg.multi_location_id, marg.modifier_groups.length], [
    1499,
    "ML-MARG",
    1,
  ]);
  assertEquals(n.modifier_groups[0].options.map((o) => o.price_cents), [0, 400]);
});

function client(mock = createMockToast()) {
  return {
    mock,
    c: new ToastClient({
      host: "https://toast.mock",
      clientId: `c-${crypto.randomUUID()}`,
      clientSecret: "x",
      fetch: mock.fetch,
      sleep: () => Promise.resolve(),
    }),
  };
}

Deno.test("client: create, duplicate externalId, void", async () => {
  const { c, mock } = client();
  const body = buildToastOrder(order(), link, guids);
  const created = await c.post(TOAST_PATHS.orders, MOCK.restaurantGuid, body);
  assert(created.guid);
  const parsed = orderSchema.parse(created);
  assertEquals(parsed.checks[0].paymentStatus, "CLOSED");
  const dup = await assertRejects(
    () => c.post(TOAST_PATHS.orders, MOCK.restaurantGuid, body),
    ToastError,
  );
  assertEquals(dup.status, 400);
  assertEquals(mock.state.orders.size, 1);
  const voided = await c.post(TOAST_PATHS.voidOrder(created.guid), MOCK.restaurantGuid, {
    selections: { voidAll: true },
    payments: { voidAll: true },
  });
  assertEquals(toastStatus(orderSchema.parse(voided)), "voided");
});

Deno.test("client: retries 429 and 500, gives up on 400", async () => {
  const { c, mock } = client();
  mock.state.failNext = [429, 500];
  const menu = await c.get(TOAST_PATHS.menus, MOCK.restaurantGuid);
  assertEquals(menu.menus.length, 1);
  mock.state.failNext = [400];
  const e = await assertRejects(() => c.get(TOAST_PATHS.menus, MOCK.restaurantGuid), ToastError);
  assert(!e.retryable);
  mock.state.failNext = [503, 503, 503, 503, 503];
  await assertRejects(() => c.get(TOAST_PATHS.menus, MOCK.restaurantGuid), ToastError);
});

Deno.test("client: stock and config", async () => {
  const { c, mock } = client();
  mock.state.stock = [
    { guid: "a", status: "OUT_OF_STOCK", quantity: null },
    { guid: "b", status: "IN_STOCK", quantity: null },
  ];
  assertEquals((await c.get(TOAST_PATHS.inventory, MOCK.restaurantGuid)).length, 1);
  assertEquals(
    (await c.get(TOAST_PATHS.alternatePaymentTypes, MOCK.restaurantGuid))[0].guid,
    MOCK.altPayment,
  );
  await assertRejects(() => c.get(TOAST_PATHS.menus, null), ToastError);
});

Deno.test("go-live checklist", () => {
  assertEquals(goLiveProblems(link, ["delivery", "pickup"], true), []);
  const p = goLiveProblems({ ...link, alt_payment_type_guid: null }, ["delivery"], false);
  assertEquals(p.length, 2);
});
