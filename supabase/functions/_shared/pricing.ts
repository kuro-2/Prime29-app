// Server pricing (ARCHITECTURE.md §6). Pure: no I/O, integer cents only.
//
// subtotal     = Σ (unit + Σ modifier prices) × qty   (location overrides applied)
// discount     = best promotion (or code) + reward      (stacking rules, ≤ subtotal)
// delivery_fee = zone fee (0 with a free-delivery promo or reward)
// service_fee  = min(cap, max(flat, (subtotal − discount) × pct))
// small_order  = subtotal < threshold ? fee : 0
// tax          = provider (Stripe Tax) on discounted lines + taxable fees
// tip          = pct × subtotal (pre-discount) or custom
// total        = subtotal − discount + fees + tax + tip
// points       = floor((subtotal − discount) / 100 × ppd × tier multiplier)
// Rounding: half-up to the cent, per line.

export type Mode = "delivery" | "pickup" | "curbside";
export type Placement = "whole" | "left" | "right";

export interface ModifierRow {
  id: string;
  name: string;
  priceCents: number;
  active: boolean;
  soldOutUntil?: string | null;
}

export interface GroupRow {
  id: string;
  name: string;
  selection: "single" | "multi";
  minSelect: number;
  maxSelect: number | null;
  required: boolean;
  allowPlacement: boolean;
  freeQuantity: number;
  modifiers: ModifierRow[];
}

export interface ItemRow {
  id: string;
  name: string;
  categoryId: string | null;
  basePriceCents: number;
  locationPriceCents?: number | null;
  active: boolean;
  hidden?: boolean;
  soldOutUntil?: string | null;
  modes: Mode[];
  taxCode?: string | null;
  allowNotes: boolean;
  groups: GroupRow[];
}

export interface CartLineInput {
  itemId: string;
  quantity: number;
  notes?: string | null;
  modifiers: { modifierId: string; placement?: Placement }[];
}

export interface PricedModifier {
  groupId: string;
  group: string;
  modifierId: string;
  name: string;
  priceCents: number;
  placement: Placement;
}

export interface PricedLine {
  itemId: string;
  name: string;
  categoryId: string | null;
  quantity: number;
  unitPriceCents: number;
  lineTotalCents: number;
  notes: string | null;
  modifiers: PricedModifier[];
  taxCode: string | null;
}

export interface LineIssue {
  index: number;
  itemId: string;
  code:
    | "unknown_item"
    | "unavailable"
    | "sold_out"
    | "mode_not_allowed"
    | "bad_quantity"
    | "unknown_modifier"
    | "modifier_sold_out"
    | "group_min"
    | "group_max"
    | "placement_not_allowed";
  message: string;
}

export interface FeeRow {
  type: "service" | "small_order" | "packaging";
  mode: "flat" | "percent" | "percent_capped";
  pctBps?: number | null;
  flatCents?: number | null;
  capCents?: number | null;
  thresholdCents?: number | null;
  active: boolean;
}

export interface PromoRow {
  id: string;
  name: string;
  code: string | null;
  type: "percent_off" | "amount_off" | "free_item" | "bogo" | "free_delivery";
  value: number;
  minSubtotalCents: number;
  itemIds: string[];
  categoryIds: string[];
  modes: Mode[];
  startsAt?: string | null;
  endsAt?: string | null;
  schedule?: { weekday: number; starts: string; ends: string }[] | null;
  usageLimit?: number | null;
  perCustomerLimit?: number | null;
  firstOrderOnly: boolean;
  membersOnly: boolean;
  autoApply: boolean;
  active: boolean;
  /** Redemptions so far (all customers / this customer). */
  uses: number;
  customerUses: number;
}

export interface RewardRow {
  id: string;
  name: string;
  pointsCost: number;
  type: "free_item" | "amount_off" | "percent_off" | "free_delivery";
  value: number;
  itemId: string | null;
  minSubtotalCents: number;
}

export interface PromoContext {
  mode: Mode;
  /** Local wall time at the store (for promo schedules). */
  localWeekday: number;
  localTime: string; // "HH:MM"
  now: Date;
  isFirstOrder: boolean;
  isMember: boolean;
  deliveryFeeCents: number;
}

export function roundHalfUp(numerator: number, denominator: number): number {
  // Exact for integers: avoids floating error on .5 boundaries.
  const sign = Math.sign(numerator) * Math.sign(denominator);
  const n = Math.abs(numerator);
  const d = Math.abs(denominator);
  return sign * Math.floor((2 * n + d) / (2 * d));
}

/** Basis-points share of `cents`, half-up. */
export function bps(cents: number, basisPoints: number): number {
  return roundHalfUp(cents * basisPoints, 10000);
}

const isSoldOut = (until: string | null | undefined, now: Date) =>
  until != null && new Date(until).getTime() > now.getTime();

/** Validates each cart line and prices it. */
export function priceLines(
  items: Map<string, ItemRow>,
  lines: CartLineInput[],
  mode: Mode,
  now: Date,
): { lines: PricedLine[]; issues: LineIssue[] } {
  const priced: PricedLine[] = [];
  const issues: LineIssue[] = [];
  lines.forEach((line, index) => {
    const item = items.get(line.itemId);
    const issue = (code: LineIssue["code"], message: string) =>
      issues.push({ index, itemId: line.itemId, code, message });
    if (!item) return issue("unknown_item", "This item is no longer on the menu.");
    if (!item.active || item.hidden) {
      return issue("unavailable", `${item.name} isn't available right now.`);
    }
    if (isSoldOut(item.soldOutUntil, now)) {
      return issue("sold_out", `${item.name} is sold out.`);
    }
    if (!item.modes.includes(mode)) {
      return issue("mode_not_allowed", `${item.name} isn't available for ${mode}.`);
    }
    if (!Number.isInteger(line.quantity) || line.quantity < 1 || line.quantity > 99) {
      return issue("bad_quantity", "Quantity must be between 1 and 99.");
    }

    const chosen: PricedModifier[] = [];
    let ok = true;
    const byGroup = new Map<string, { modifierId: string; placement: Placement }[]>();
    for (const m of line.modifiers) {
      const group = item.groups.find((g) => g.modifiers.some((x) => x.id === m.modifierId));
      if (!group) {
        issue("unknown_modifier", `An option on ${item.name} is no longer offered.`);
        ok = false;
        continue;
      }
      const list = byGroup.get(group.id) ?? [];
      list.push({ modifierId: m.modifierId, placement: m.placement ?? "whole" });
      byGroup.set(group.id, list);
    }
    for (const g of item.groups) {
      const picks = byGroup.get(g.id) ?? [];
      const min = g.required ? Math.max(1, g.minSelect) : g.minSelect;
      const max = g.selection === "single" ? 1 : g.maxSelect;
      if (picks.length < min) {
        issue("group_min", `Choose ${g.name.toLowerCase()} for ${item.name}.`);
        ok = false;
      }
      if (max != null && picks.length > max) {
        issue("group_max", `Too many ${g.name.toLowerCase()} choices for ${item.name}.`);
        ok = false;
      }
      let free = g.freeQuantity;
      for (const p of picks) {
        const mod = g.modifiers.find((x) => x.id === p.modifierId)!;
        if (!mod.active || isSoldOut(mod.soldOutUntil, now)) {
          issue("modifier_sold_out", `${mod.name} is sold out.`);
          ok = false;
          continue;
        }
        if (p.placement !== "whole" && !g.allowPlacement) {
          issue("placement_not_allowed", `${mod.name} can't go on half.`);
          ok = false;
          continue;
        }
        let price = mod.priceCents;
        if (free > 0) {
          free--;
          price = 0;
        }
        chosen.push({
          groupId: g.id,
          group: g.name,
          modifierId: mod.id,
          name: mod.name,
          priceCents: price,
          placement: p.placement,
        });
      }
    }
    if (!ok) return;
    const unit = (item.locationPriceCents ?? item.basePriceCents) +
      chosen.reduce((a, m) => a + m.priceCents, 0);
    priced.push({
      itemId: item.id,
      name: item.name,
      categoryId: item.categoryId,
      quantity: line.quantity,
      unitPriceCents: unit,
      lineTotalCents: unit * line.quantity,
      notes: item.allowNotes ? (line.notes?.trim() || null) : null,
      modifiers: chosen,
      taxCode: item.taxCode ?? null,
    });
  });
  return { lines: priced, issues };
}

export const subtotalOf = (lines: PricedLine[]) => lines.reduce((a, l) => a + l.lineTotalCents, 0);

function promoLines(promo: { itemIds: string[]; categoryIds: string[] }, lines: PricedLine[]) {
  if (promo.itemIds.length === 0 && promo.categoryIds.length === 0) return lines;
  return lines.filter((l) =>
    promo.itemIds.includes(l.itemId) ||
    (l.categoryId != null && promo.categoryIds.includes(l.categoryId))
  );
}

/** Why a promotion doesn't apply, or null when it does. */
export function promoIneligibility(
  promo: PromoRow,
  lines: PricedLine[],
  ctx: PromoContext,
): string | null {
  const subtotal = subtotalOf(lines);
  if (!promo.active) return "This offer has ended.";
  if (promo.startsAt && new Date(promo.startsAt) > ctx.now) return "This offer hasn't started yet.";
  if (promo.endsAt && new Date(promo.endsAt) <= ctx.now) return "This offer has ended.";
  if (!promo.modes.includes(ctx.mode)) return `This offer isn't valid for ${ctx.mode}.`;
  if (subtotal < promo.minSubtotalCents) {
    return `Spend $${(promo.minSubtotalCents / 100).toFixed(2)} to use this offer.`;
  }
  if (promo.usageLimit != null && promo.uses >= promo.usageLimit) {
    return "This offer has been fully claimed.";
  }
  if (promo.perCustomerLimit != null && promo.customerUses >= promo.perCustomerLimit) {
    return "You've already used this offer.";
  }
  if (promo.firstOrderOnly && !ctx.isFirstOrder) return "This offer is for your first order.";
  if (promo.membersOnly && !ctx.isMember) return "This offer is for rewards members.";
  if (promo.schedule && promo.schedule.length > 0) {
    const inWindow = promo.schedule.some((s) =>
      s.weekday === ctx.localWeekday && ctx.localTime >= s.starts.slice(0, 5) &&
      ctx.localTime < s.ends.slice(0, 5)
    );
    if (!inWindow) return "This offer isn't available right now.";
  }
  if (promoLines(promo, lines).length === 0) return "Add an eligible item to use this offer.";
  if (promo.type === "free_delivery" && ctx.mode !== "delivery") {
    return "Free delivery applies to delivery orders.";
  }
  return null;
}

/** Discount in cents a promotion gives (free delivery returns 0 here). */
export function promoValue(promo: PromoRow, lines: PricedLine[]): number {
  const eligible = promoLines(promo, lines);
  const eligibleSubtotal = subtotalOf(eligible);
  switch (promo.type) {
    case "percent_off":
      return bps(eligibleSubtotal, promo.value);
    case "amount_off":
      return Math.min(promo.value, eligibleSubtotal);
    case "free_item": {
      const cheapest = Math.min(...eligible.map((l) => l.unitPriceCents));
      return Number.isFinite(cheapest) ? cheapest : 0;
    }
    case "bogo": {
      // Every second unit (cheapest first) is free.
      const units = eligible.flatMap((l) => Array(l.quantity).fill(l.unitPriceCents) as number[])
        .sort((a, b) => a - b);
      const freeCount = Math.floor(units.length / 2);
      return units.slice(0, freeCount).reduce((a, b) => a + b, 0);
    }
    case "free_delivery":
      return 0;
  }
}

/** Reward discount (free delivery returns 0 here), or an error message. */
export function rewardValue(
  reward: RewardRow,
  lines: PricedLine[],
  mode: Mode,
): { value: number } | { error: string } {
  const subtotal = subtotalOf(lines);
  if (subtotal < reward.minSubtotalCents) {
    return { error: `Spend $${(reward.minSubtotalCents / 100).toFixed(2)} to use ${reward.name}.` };
  }
  switch (reward.type) {
    case "free_item": {
      const line = lines.filter((l) => l.itemId === reward.itemId)
        .sort((a, b) => a.unitPriceCents - b.unitPriceCents)[0];
      if (!line) return { error: `Add the item for ${reward.name} to your cart.` };
      return { value: line.unitPriceCents };
    }
    case "amount_off":
      return { value: Math.min(reward.value, subtotal) };
    case "percent_off":
      return { value: bps(subtotal, reward.value) };
    case "free_delivery":
      return mode === "delivery"
        ? { value: 0 }
        : { error: "Free delivery applies to delivery orders." };
  }
}

export interface FeeResult {
  serviceFeeCents: number;
  smallOrderFeeCents: number;
  packagingFeeCents: number;
}

export function computeFees(fees: FeeRow[], subtotal: number, discount: number): FeeResult {
  const base = Math.max(0, subtotal - discount);
  const out: FeeResult = { serviceFeeCents: 0, smallOrderFeeCents: 0, packagingFeeCents: 0 };
  for (const f of fees.filter((f) => f.active)) {
    const pct = f.pctBps != null ? bps(base, f.pctBps) : 0;
    const flat = f.flatCents ?? 0;
    let amount = 0;
    switch (f.mode) {
      case "flat":
        amount = flat;
        break;
      case "percent":
        amount = pct;
        break;
      case "percent_capped":
        amount = Math.max(flat, pct);
        if (f.capCents != null) amount = Math.min(f.capCents, amount);
        break;
    }
    if (f.type === "small_order") {
      if (f.thresholdCents == null || subtotal >= f.thresholdCents) amount = 0;
      out.smallOrderFeeCents += amount;
    } else if (f.type === "service") {
      out.serviceFeeCents += amount;
    } else {
      out.packagingFeeCents += amount;
    }
  }
  return out;
}

/**
 * Spreads a discount over lines in proportion to their totals (largest
 * remainder), so the parts add up exactly. Used for tax lines.
 */
export function allocate(total: number, weights: number[]): number[] {
  const sum = weights.reduce((a, b) => a + b, 0);
  if (sum <= 0 || total <= 0) return weights.map(() => 0);
  const raw = weights.map((w) => (total * w) / sum);
  const floors = raw.map(Math.floor);
  let left = total - floors.reduce((a, b) => a + b, 0);
  const order = raw.map((r, i) => ({ i, frac: r - Math.floor(r) }))
    .sort((a, b) => b.frac - a.frac || a.i - b.i);
  for (const { i } of order) {
    if (left <= 0) break;
    floors[i]++;
    left--;
  }
  return floors;
}

export interface TipChoice {
  percentBps?: number | null;
  customCents?: number | null;
}

export function computeTip(tip: TipChoice | null | undefined, subtotal: number): number {
  if (!tip) return 0;
  if (tip.customCents != null) return Math.max(0, Math.round(tip.customCents));
  if (tip.percentBps != null) return bps(subtotal, Math.max(0, tip.percentBps));
  return 0;
}

export function pointsToEarn(
  subtotalAfterDiscount: number,
  pointsPerDollar: number,
  tierMultiplier: number,
  minOrderToEarnCents = 0,
): number {
  if (subtotalAfterDiscount < minOrderToEarnCents || subtotalAfterDiscount <= 0) return 0;
  // Work in hundredths to avoid float drift: cents × ppd × mult / 100.
  const ppd = Math.round(pointsPerDollar * 100);
  const mult = Math.round(tierMultiplier * 100);
  return Math.floor((subtotalAfterDiscount * ppd * mult) / (100 * 100 * 100));
}

export interface DiscountDecision {
  promo: PromoRow | null;
  promoDiscountCents: number;
  rewardDiscountCents: number;
  freeDelivery: boolean;
  rewardApplied: boolean;
  /** Message for the guest when their code or reward didn't apply. */
  notices: string[];
}

/**
 * One promo per order: the entered code if valid, else the best automatic
 * offer. A reward stacks with a promo only when the program allows it;
 * otherwise the reward (an explicit choice) wins and the promo is dropped.
 */
export function chooseDiscounts(args: {
  lines: PricedLine[];
  ctx: PromoContext;
  promos: PromoRow[];
  code?: string | null;
  reward?: RewardRow | null;
  stackRewardWithPromo: boolean;
}): DiscountDecision {
  const { lines, ctx, promos, code, reward } = args;
  const notices: string[] = [];
  const subtotal = subtotalOf(lines);
  const valueOf = (p: PromoRow) =>
    p.type === "free_delivery" ? ctx.deliveryFeeCents : promoValue(p, lines);

  let promo: PromoRow | null = null;
  if (code && code.trim()) {
    const entered = promos.find((p) =>
      p.code != null && p.code.toUpperCase() === code.trim().toUpperCase()
    );
    if (!entered) {
      notices.push("That promo code isn't valid here.");
    } else {
      const why = promoIneligibility(entered, lines, ctx);
      if (why) notices.push(why);
      else promo = entered;
    }
  }
  if (!promo) {
    const auto = promos
      .filter((p) => p.code == null && p.autoApply && !promoIneligibility(p, lines, ctx))
      .map((p) => ({ p, v: valueOf(p) }))
      .filter((x) => x.v > 0)
      .sort((a, b) => b.v - a.v)[0];
    promo = auto?.p ?? null;
  }

  let rewardDiscount = 0;
  let rewardFreeDelivery = false;
  let rewardApplied = false;
  if (reward) {
    const r = rewardValue(reward, lines, ctx.mode);
    if ("error" in r) {
      notices.push(r.error);
    } else {
      rewardDiscount = r.value;
      rewardApplied = true;
      rewardFreeDelivery = reward.type === "free_delivery";
      if (promo && !args.stackRewardWithPromo) {
        if (promo.code) notices.push("Rewards can't be combined with promo codes here.");
        promo = null;
      }
    }
  }

  let promoDiscount = promo ? promoValue(promo, lines) : 0;
  // Cap the combined discount at the subtotal (reward first, it was chosen).
  rewardDiscount = Math.min(rewardDiscount, subtotal);
  promoDiscount = Math.min(promoDiscount, subtotal - rewardDiscount);
  return {
    promo,
    promoDiscountCents: promoDiscount,
    rewardDiscountCents: rewardDiscount,
    freeDelivery: rewardFreeDelivery || promo?.type === "free_delivery",
    rewardApplied,
    notices,
  };
}

export interface Totals {
  subtotalCents: number;
  discountCents: number;
  deliveryFeeCents: number;
  serviceFeeCents: number;
  otherFeesCents: number;
  taxCents: number;
  tipCents: number;
  totalCents: number;
}

export function total(parts: Omit<Totals, "totalCents">): Totals {
  const totalCents = parts.subtotalCents - parts.discountCents + parts.deliveryFeeCents +
    parts.serviceFeeCents + parts.otherFeesCents + parts.taxCents + parts.tipCents;
  return { ...parts, totalCents };
}

/**
 * Platform application fee on a destination charge: commission on food
 * after discounts + service fee + tax (the platform is the marketplace
 * facilitator that remits sales tax) + third-party delivery fee and tip
 * (the platform pays the courier). Tips on in-house/pickup orders go to the
 * restaurant in full.
 */
export function applicationFee(t: Totals, commissionBps: number, thirdPartyDelivery: boolean) {
  const food = Math.max(0, t.subtotalCents - t.discountCents);
  return bps(food, commissionBps) + t.serviceFeeCents + t.taxCents +
    (thirdPartyDelivery ? t.deliveryFeeCents + t.tipCents : 0);
}

export interface BonusEvent {
  kind: "multiplier" | "item";
  multiplier: number;
  itemId: string | null;
  points: number;
}

/**
 * Points for an order (PRD §6.1): base × tier × the best running
 * "double points" event, plus per-item bonuses; nothing under the
 * minimum; clipped to the program's daily cap.
 */
export function loyaltyEarn(args: {
  subtotalAfterDiscount: number;
  pointsPerDollar: number;
  tierMultiplier: number;
  minOrderToEarnCents: number;
  lines: { itemId: string; quantity: number }[];
  events: BonusEvent[];
  capPerDay: number;
  earnedToday: number;
}): { points: number; capped: boolean } {
  const eventMult = Math.max(
    1,
    ...args.events.filter((e) => e.kind === "multiplier").map((e) => e.multiplier),
  );
  const base = pointsToEarn(
    args.subtotalAfterDiscount,
    args.pointsPerDollar,
    args.tierMultiplier * eventMult,
    args.minOrderToEarnCents,
  );
  if (base === 0) return { points: 0, capped: false };
  const itemBonus = args.events.filter((e) => e.kind === "item").reduce(
    (sum, e) =>
      sum +
      e.points *
        args.lines.filter((l) => l.itemId === e.itemId).reduce((q, l) => q + l.quantity, 0),
    0,
  );
  const total = base + itemBonus;
  if (args.capPerDay <= 0) return { points: total, capped: false };
  const room = Math.max(0, args.capPerDay - args.earnedToday);
  return { points: Math.min(total, room), capped: total > room };
}
