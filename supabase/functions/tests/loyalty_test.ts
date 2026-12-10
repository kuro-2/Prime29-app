import { assert, assertEquals } from "@std/assert";
import { loyaltyEarn } from "../_shared/pricing.ts";
import { renderAccount } from "../_shared/templates.ts";

const base = {
  subtotalAfterDiscount: 2500,
  pointsPerDollar: 10,
  tierMultiplier: 1,
  minOrderToEarnCents: 0,
  lines: [{ itemId: "pizza", quantity: 2 }, { itemId: "soda", quantity: 1 }],
  events: [],
  capPerDay: 0,
  earnedToday: 0,
};

Deno.test("earn: 10 pts per $1 on subtotal after discounts", () => {
  assertEquals(loyaltyEarn(base), { points: 250, capped: false });
});

Deno.test("earn: tier × best double-points event, plus item bonus", () => {
  const r = loyaltyEarn({
    ...base,
    tierMultiplier: 1.25,
    events: [
      { kind: "multiplier", multiplier: 2, itemId: null, points: 0 },
      { kind: "multiplier", multiplier: 1.5, itemId: null, points: 0 },
      { kind: "item", multiplier: 1, itemId: "pizza", points: 50 },
    ],
  });
  assertEquals(r.points, 625 + 100);
});

Deno.test("earn: nothing under the minimum, even with item bonuses", () => {
  const r = loyaltyEarn({
    ...base,
    minOrderToEarnCents: 3000,
    events: [{ kind: "item", multiplier: 1, itemId: "pizza", points: 50 }],
  });
  assertEquals(r, { points: 0, capped: false });
});

Deno.test("earn: daily cap clips and reports", () => {
  assertEquals(loyaltyEarn({ ...base, capPerDay: 1000, earnedToday: 900 }), {
    points: 100,
    capped: true,
  });
  assertEquals(loyaltyEarn({ ...base, capPerDay: 1000, earnedToday: 1200 }), {
    points: 0,
    capped: true,
  });
  assertEquals(loyaltyEarn({ ...base, capPerDay: 1000, earnedToday: 0 }), {
    points: 250,
    capped: false,
  });
});

Deno.test("loyalty notices", () => {
  const p = { restaurant_name: "Tony's", program_name: "Tony's Club", points: 1240, days: 7 };
  const exp = renderAccount("loyalty_points_expiring", p);
  assertEquals(exp.push?.title, "1,240 points expire in 7 days");
  assert(exp.email?.text.includes("Tony's"));
  assert(renderAccount("loyalty_birthday", { ...p, reward: "Free dessert" }).email);
  assertEquals(
    renderAccount("loyalty_tier_up", { ...p, tier: "Gold" }).push?.title,
    "You're Gold now 🎉",
  );
  assertEquals(renderAccount("nope", p), {});
});
