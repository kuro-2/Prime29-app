import { assertEquals } from "@std/assert";
import {
  allocate,
  applicationFee,
  bps,
  chooseDiscounts,
  computeFees,
  computeTip,
  type ItemRow,
  pointsToEarn,
  priceLines,
  type PromoContext,
  promoIneligibility,
  type PromoRow,
  type RewardRow,
  roundHalfUp,
  subtotalOf,
  total,
} from "../_shared/pricing.ts";

const now = new Date("2030-07-02T18:00:00Z");

const pizza: ItemRow = {
  id: "pizza",
  name: "Build Your Own",
  categoryId: "c-pizza",
  basePriceCents: 1299,
  active: true,
  modes: ["delivery", "pickup", "curbside"],
  allowNotes: true,
  groups: [
    {
      id: "size",
      name: "Size",
      selection: "single",
      minSelect: 1,
      maxSelect: 1,
      required: true,
      allowPlacement: false,
      freeQuantity: 0,
      modifiers: [
        { id: "med", name: "Medium", priceCents: 0, active: true },
        { id: "lg", name: "Large", priceCents: 300, active: true },
      ],
    },
    {
      id: "top",
      name: "Toppings",
      selection: "multi",
      minSelect: 0,
      maxSelect: 3,
      required: false,
      allowPlacement: true,
      freeQuantity: 1,
      modifiers: [
        { id: "pep", name: "Pepperoni", priceCents: 200, active: true },
        { id: "mush", name: "Mushrooms", priceCents: 150, active: true },
        {
          id: "oli",
          name: "Olives",
          priceCents: 150,
          active: true,
          soldOutUntil: "2030-07-03T00:00:00Z",
        },
      ],
    },
  ],
};

const knots: ItemRow = {
  id: "knots",
  name: "Garlic Knots",
  categoryId: "c-sides",
  basePriceCents: 649,
  locationPriceCents: 699,
  active: true,
  modes: ["delivery", "pickup"],
  allowNotes: false,
  groups: [],
};

const items = new Map([pizza, knots].map((i) => [i.id, i]));

const ctx: PromoContext = {
  mode: "delivery",
  localWeekday: 2,
  localTime: "14:00",
  now,
  isFirstOrder: false,
  isMember: true,
  deliveryFeeCents: 199,
};

const promo = (p: Partial<PromoRow>): PromoRow => ({
  id: "p",
  name: "Promo",
  code: null,
  type: "percent_off",
  value: 2000,
  minSubtotalCents: 0,
  itemIds: [],
  categoryIds: [],
  modes: ["delivery", "pickup", "curbside"],
  firstOrderOnly: false,
  membersOnly: false,
  autoApply: true,
  active: true,
  uses: 0,
  customerUses: 0,
  ...p,
});

const priced = () =>
  priceLines(
    items,
    [
      {
        itemId: "pizza",
        quantity: 2,
        modifiers: [
          { modifierId: "lg" },
          { modifierId: "pep" },
          { modifierId: "mush", placement: "left" },
        ],
        notes: "  well done ",
      },
      { itemId: "knots", quantity: 1, modifiers: [], notes: "ignored" },
    ],
    "delivery",
    now,
  );

Deno.test("half-up rounding is exact at .5", () => {
  assertEquals(roundHalfUp(5, 2), 3);
  assertEquals(roundHalfUp(-5, 2), -3);
  assertEquals(bps(1234, 1000), 123); // 123.4
  assertEquals(bps(1235, 1000), 124); // 123.5 → 124
  assertEquals(bps(1, 5000), 1); // 0.5 → 1
});

Deno.test("lines: modifiers, free quantity, half placement, overrides", () => {
  const { lines, issues } = priced();
  assertEquals(issues, []);
  // 1299 + 300 (large) + 0 (pep free) + 150 (mushrooms half) = 1749 × 2
  assertEquals(lines[0].unitPriceCents, 1749);
  assertEquals(lines[0].lineTotalCents, 3498);
  assertEquals(lines[0].notes, "well done");
  assertEquals(lines[0].modifiers.map((m) => m.placement), ["whole", "whole", "left"]);
  // Location override; notes dropped when the item disallows them.
  assertEquals(lines[1].unitPriceCents, 699);
  assertEquals(lines[1].notes, null);
  assertEquals(subtotalOf(lines), 4197);
});

Deno.test("lines: validation issues", () => {
  const { lines, issues } = priceLines(
    items,
    [
      { itemId: "pizza", quantity: 1, modifiers: [] },
      { itemId: "pizza", quantity: 1, modifiers: [{ modifierId: "med" }, { modifierId: "oli" }] },
      { itemId: "knots", quantity: 1, modifiers: [] },
      { itemId: "ghost", quantity: 1, modifiers: [] },
      { itemId: "knots", quantity: 0, modifiers: [] },
    ],
    "curbside",
    now,
  );
  assertEquals(lines.length, 0);
  assertEquals(issues.map((i) => i.code), [
    "group_min",
    "modifier_sold_out",
    "mode_not_allowed",
    "unknown_item",
    "mode_not_allowed",
  ]);
});

Deno.test("best automatic promo wins; one promo per order", () => {
  const { lines } = priced();
  const d = chooseDiscounts({
    lines,
    ctx,
    promos: [
      promo({ id: "pct", value: 1000 }), // 10% of 4197 = 420
      promo({ id: "amt", type: "amount_off", value: 500 }),
      promo({ id: "fd", type: "free_delivery" }), // worth 199
    ],
    stackRewardWithPromo: false,
  });
  assertEquals(d.promo?.id, "amt");
  assertEquals(d.promoDiscountCents, 500);
  assertEquals(d.freeDelivery, false);
});

Deno.test("code promo: valid, invalid and below minimum", () => {
  const { lines } = priced();
  const welcome = promo({ id: "w", code: "WELCOME20", autoApply: false, value: 2000 });
  let d = chooseDiscounts({
    lines,
    ctx,
    promos: [welcome],
    code: "welcome20",
    stackRewardWithPromo: false,
  });
  assertEquals(d.promoDiscountCents, 839); // 20% of 4197 = 839.4
  d = chooseDiscounts({ lines, ctx, promos: [welcome], code: "NOPE", stackRewardWithPromo: false });
  assertEquals(d.promo, null);
  assertEquals(d.notices, ["That promo code isn't valid here."]);
  const big = promo({ id: "b", code: "BIG", autoApply: false, minSubtotalCents: 5000 });
  d = chooseDiscounts({ lines, ctx, promos: [big], code: "BIG", stackRewardWithPromo: false });
  assertEquals(d.promo, null);
  assertEquals(d.notices, ["Spend $50.00 to use this offer."]);
});

Deno.test("promo eligibility: limits, first order, members, schedule, items", () => {
  const { lines } = priced();
  assertEquals(
    promoIneligibility(promo({ usageLimit: 10, uses: 10 }), lines, ctx),
    "This offer has been fully claimed.",
  );
  assertEquals(
    promoIneligibility(promo({ perCustomerLimit: 1, customerUses: 1 }), lines, ctx),
    "You've already used this offer.",
  );
  assertEquals(
    promoIneligibility(promo({ firstOrderOnly: true }), lines, ctx),
    "This offer is for your first order.",
  );
  assertEquals(
    promoIneligibility(promo({ membersOnly: true }), lines, { ...ctx, isMember: false }),
    "This offer is for rewards members.",
  );
  assertEquals(
    promoIneligibility(
      promo({ schedule: [{ weekday: 2, starts: "15:00:00", ends: "17:00:00" }] }),
      lines,
      ctx,
    ),
    "This offer isn't available right now.",
  );
  assertEquals(
    promoIneligibility(promo({ itemIds: ["wings"] }), lines, ctx),
    "Add an eligible item to use this offer.",
  );
  assertEquals(
    promoIneligibility(promo({ type: "free_delivery" }), lines, { ...ctx, mode: "pickup" }),
    "Free delivery applies to delivery orders.",
  );
});

Deno.test("category promo, free item and BOGO", () => {
  const { lines } = priced();
  let d = chooseDiscounts({
    lines,
    ctx,
    promos: [promo({ categoryIds: ["c-sides"], value: 5000 })],
    stackRewardWithPromo: false,
  });
  assertEquals(d.promoDiscountCents, 350); // 50% of 699 = 349.5 → 350
  d = chooseDiscounts({
    lines,
    ctx,
    promos: [promo({ type: "free_item", itemIds: ["knots"] })],
    stackRewardWithPromo: false,
  });
  assertEquals(d.promoDiscountCents, 699);
  d = chooseDiscounts({
    lines,
    ctx,
    promos: [promo({ type: "bogo", itemIds: ["pizza"] })],
    stackRewardWithPromo: false,
  });
  assertEquals(d.promoDiscountCents, 1749); // 2 pizzas → 1 free
});

Deno.test("reward vs promo stacking and free delivery reward", () => {
  const { lines } = priced();
  const reward: RewardRow = {
    id: "r",
    name: "$5 off",
    pointsCost: 500,
    type: "amount_off",
    value: 500,
    itemId: null,
    minSubtotalCents: 0,
  };
  const auto = promo({ id: "auto", value: 1000 });
  let d = chooseDiscounts({ lines, ctx, promos: [auto], reward, stackRewardWithPromo: false });
  assertEquals([d.promo, d.rewardDiscountCents, d.promoDiscountCents], [null, 500, 0]);
  d = chooseDiscounts({ lines, ctx, promos: [auto], reward, stackRewardWithPromo: true });
  assertEquals([d.promo?.id, d.rewardDiscountCents, d.promoDiscountCents], ["auto", 500, 420]);
  d = chooseDiscounts({
    lines,
    ctx,
    promos: [],
    reward: { ...reward, type: "free_delivery", value: 0 },
    stackRewardWithPromo: false,
  });
  assertEquals(d.freeDelivery, true);
  d = chooseDiscounts({
    lines,
    ctx,
    promos: [],
    reward: { ...reward, type: "free_item", itemId: "wings" },
    stackRewardWithPromo: false,
  });
  assertEquals(d.notices, ["Add the item for $5 off to your cart."]);
});

Deno.test("discount never exceeds the subtotal", () => {
  const { lines } = priceLines(
    items,
    [{ itemId: "knots", quantity: 1, modifiers: [] }],
    "delivery",
    now,
  );
  const d = chooseDiscounts({
    lines,
    ctx,
    promos: [promo({ type: "amount_off", value: 5000 })],
    reward: {
      id: "r",
      name: "$10",
      pointsCost: 1,
      type: "amount_off",
      value: 1000,
      itemId: null,
      minSubtotalCents: 0,
    },
    stackRewardWithPromo: true,
  });
  assertEquals(d.rewardDiscountCents + d.promoDiscountCents, 699);
});

Deno.test("fees: capped service fee, small order threshold, packaging", () => {
  const fees = computeFees(
    [
      {
        type: "service",
        mode: "percent_capped",
        pctBps: 500,
        flatCents: 99,
        capCents: 300,
        active: true,
      },
      { type: "small_order", mode: "flat", flatCents: 200, thresholdCents: 1200, active: true },
      { type: "packaging", mode: "flat", flatCents: 25, active: true },
      { type: "packaging", mode: "flat", flatCents: 999, active: false },
    ],
    1000,
    0,
  );
  assertEquals(fees, { serviceFeeCents: 99, smallOrderFeeCents: 200, packagingFeeCents: 25 });
  const big = computeFees(
    [
      {
        type: "service",
        mode: "percent_capped",
        pctBps: 500,
        flatCents: 99,
        capCents: 300,
        active: true,
      },
      { type: "small_order", mode: "flat", flatCents: 200, thresholdCents: 1200, active: true },
    ],
    10000,
    1000,
  );
  assertEquals(big, { serviceFeeCents: 300, smallOrderFeeCents: 0, packagingFeeCents: 0 });
});

Deno.test("tip on pre-discount subtotal, custom tip, points and totals", () => {
  assertEquals(computeTip({ percentBps: 1800 }, 4197), 755); // 755.46
  assertEquals(computeTip({ customCents: 300 }, 4197), 300);
  assertEquals(computeTip(null, 4197), 0);
  assertEquals(pointsToEarn(3697, 10, 1), 369);
  assertEquals(pointsToEarn(3697, 10, 1.25), 462);
  assertEquals(pointsToEarn(900, 10, 1, 1000), 0);
  const t = total({
    subtotalCents: 4197,
    discountCents: 500,
    deliveryFeeCents: 199,
    serviceFeeCents: 185,
    otherFeesCents: 0,
    taxCents: 245,
    tipCents: 755,
    totalCents: 0,
  } as never);
  assertEquals(t.totalCents, 4197 - 500 + 199 + 185 + 245 + 755);
});

Deno.test("allocation adds up exactly", () => {
  assertEquals(allocate(500, [3498, 699]), [417, 83]);
  assertEquals(allocate(100, [1, 1, 1]), [34, 33, 33]);
  assertEquals(allocate(0, [10, 20]), [0, 0]);
  const parts = allocate(839, [3498, 699, 1]);
  assertEquals(parts.reduce((a, b) => a + b, 0), 839);
});

Deno.test("application fee: commission + service + tax (+ courier pass-through)", () => {
  const t = total({
    subtotalCents: 4000,
    discountCents: 0,
    deliveryFeeCents: 399,
    serviceFeeCents: 200,
    otherFeesCents: 0,
    taxCents: 300,
    tipCents: 600,
  });
  assertEquals(applicationFee(t, 1000, false), 400 + 200 + 300);
  assertEquals(applicationFee(t, 1000, true), 400 + 200 + 300 + 399 + 600);
});
