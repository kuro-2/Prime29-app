// Builds an authoritative quote: loads menu/zone/fees/promos/loyalty from the
// database, validates the cart and runs the pure pricing engine.
import { z } from "zod";
import type { SupabaseClient } from "@supabase/supabase-js";
import { HttpError } from "./http.ts";
import {
  applicationFee,
  chooseDiscounts,
  computeFees,
  computeTip,
  type FeeRow,
  type GroupRow,
  type ItemRow,
  type LineIssue,
  loyaltyEarn,
  type Mode,
  type PricedLine,
  priceLines,
  type PromoRow,
  type RewardRow,
  subtotalOf,
  total,
  type Totals,
} from "./pricing.ts";
import { calculateTax } from "./tax.ts";
import { toastPrices } from "./toast/pricing.ts";
import { must } from "./supabase.ts";

const uuid = z.string().uuid();

export const addressSchema = z.object({
  line1: z.string().trim().min(1).max(200),
  line2: z.string().trim().max(100).nullish(),
  city: z.string().trim().min(1).max(100),
  state: z.string().regex(/^[A-Z]{2}$/),
  zip: z.string().regex(/^\d{5}(-\d{4})?$/),
  lat: z.number().min(-90).max(90),
  lng: z.number().min(-180).max(180),
  instructions: z.string().max(500).nullish(),
  dropoff: z.enum(["leave_at_door", "hand_to_me", "meet_outside"]).nullish(),
});

export const quoteInputSchema = z.object({
  location_id: uuid,
  mode: z.enum(["delivery", "pickup", "curbside"]),
  address: addressSchema.nullish(),
  scheduled_for: z.string().datetime({ offset: true }).nullish(),
  lines: z.array(z.object({
    item_id: uuid,
    quantity: z.number().int().min(1).max(99),
    notes: z.string().max(300).nullish(),
    modifiers: z.array(z.object({
      modifier_id: uuid,
      placement: z.enum(["whole", "left", "right"]).optional(),
    })).max(40).default([]),
  })).min(1).max(50),
  promo_code: z.string().trim().max(40).nullish(),
  reward_id: uuid.nullish(),
  tip: z.object({
    percent_bps: z.number().int().min(0).max(10000).nullish(),
    custom_cents: z.number().int().min(0).max(100000).nullish(),
  }).nullish(),
});
export type QuoteInput = z.infer<typeof quoteInputSchema>;

export interface Blocker {
  code: string;
  message: string;
  line?: number;
}

export interface Quote {
  restaurant: { id: string; name: string };
  location_id: string;
  mode: Mode;
  lines: {
    item_id: string;
    name: string;
    quantity: number;
    unit_price_cents: number;
    line_total_cents: number;
    notes: string | null;
    modifiers: { group: string; name: string; price_cents: number; placement: string }[];
  }[];
  blockers: Blocker[];
  notices: string[];
  subtotal_cents: number;
  discount_cents: number;
  promo_discount_cents: number;
  reward_discount_cents: number;
  delivery_fee_cents: number;
  service_fee_cents: number;
  small_order_fee_cents: number;
  other_fees_cents: number;
  tax_cents: number;
  tip_cents: number;
  total_cents: number;
  tip_base_cents: number;
  tipping_allowed: boolean;
  min_order_cents: number;
  points_to_earn: number;
  promotion: { id: string; name: string } | null;
  reward: { id: string; name: string; points: number } | null;
  eta: { min: number; max: number };
  promised_at: string;
  scheduled_for: string | null;
  tax_source: "stripe" | "estimate" | "toast";
  pricing_source: "internal" | "toast";
}

/** Server-only extras place_order needs (never sent to the client). */
export interface QuoteInternals {
  priced: PricedLine[];
  totals: Totals;
  restaurantId: string;
  stripeAccountId: string | null;
  chargesEnabled: boolean;
  applicationFeeCents: number;
  zoneId: string | null;
  provider: "in_house" | "doordash" | "uber" | null;
  taxCalculationId: string | null;
  loyaltyProgramId: string | null;
  loyaltyAccountId: string | null;
  rewardPoints: number;
  promotionId: string | null;
  autoAccept: boolean;
  location: Record<string, any>;
}

const fmt = (c: number) => `$${(c / 100).toFixed(2)}`;

function localParts(at: Date, tz: string) {
  const parts = new Intl.DateTimeFormat("en-US", {
    timeZone: tz,
    weekday: "short",
    hour: "2-digit",
    minute: "2-digit",
    hourCycle: "h23",
  }).formatToParts(at);
  const get = (t: string) => parts.find((p) => p.type === t)?.value ?? "";
  const weekday = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"].indexOf(get("weekday"));
  return { weekday, time: `${get("hour")}:${get("minute")}` };
}

export async function buildQuote(
  db: SupabaseClient,
  input: QuoteInput,
  userId: string | null,
  now = new Date(),
): Promise<{ quote: Quote; internals: QuoteInternals }> {
  const blockers: Blocker[] = [];
  const mode = input.mode as Mode;

  // ---- location & restaurant
  const loc = must(
    await db.from("locations").select(
      "*, restaurants!inner(id, name, status, stripe_account_id, stripe_charges_enabled, commission_bps)",
    ).eq("id", input.location_id).maybeSingle(),
    "location",
  ) as Record<string, any> | null;
  if (!loc || loc.restaurants.status !== "live") {
    throw new HttpError(404, "not_found", "This restaurant isn't taking orders right now.");
  }
  const restaurant = loc.restaurants;

  const accepts = {
    delivery: loc.accepts_delivery,
    pickup: loc.accepts_pickup,
    curbside: loc.accepts_curbside,
  };
  if (!accepts[mode]) {
    blockers.push({ code: "mode", message: `${restaurant.name} doesn't offer ${mode} here.` });
  }

  // ---- time
  let at = now;
  let scheduledFor: string | null = null;
  if (input.scheduled_for) {
    const s = new Date(input.scheduled_for);
    const earliest = now.getTime() + loc.lead_time_minutes * 60_000;
    const latest = now.getTime() + (loc.scheduling_days_ahead + 1) * 86_400_000;
    if (s.getTime() < earliest - 60_000 || s.getTime() > latest) {
      blockers.push({ code: "time", message: "That time isn't available. Please pick another." });
    }
    at = s;
    scheduledFor = s.toISOString();
  }
  const status = must(
    await db.rpc("location_status", { lid: loc.id, at_time: at.toISOString() }),
    "status",
  ) as any;
  const st = Array.isArray(status) ? status[0] : status;
  if (!st?.is_open) {
    blockers.push({
      code: "closed",
      message: scheduledFor
        ? "The restaurant is closed at that time. Please pick another."
        : `${restaurant.name} is closed right now. You can schedule for later.`,
    });
  }
  // Throttling: max orders per 15-minute slot (PRD §5.5).
  if (loc.max_orders_per_slot) {
    const full = must(
      await db.rpc("slot_is_full", { p_location: loc.id, p_at: at.toISOString() }),
      "slot",
    );
    if (full === true) {
      blockers.push({
        code: "busy",
        message: scheduledFor
          ? "That time is fully booked. Please pick another."
          : `${restaurant.name} is very busy right now. You can schedule for later.`,
      });
    }
  }
  const activeMenus = new Set(
    (must(
      await db.rpc("active_menu_ids", { lid: loc.id, at_time: at.toISOString() }),
      "menus",
    ) as any[])
      .map((r) => (typeof r === "string" ? r : r.active_menu_ids ?? r.id)),
  );

  // ---- zone
  let zone: any = null;
  if (mode === "delivery") {
    if (!input.address) {
      blockers.push({ code: "address", message: "Add a delivery address." });
    } else {
      const z = must(
        await db.rpc("zone_for_point", {
          p_location: loc.id,
          p_lat: input.address.lat,
          p_lng: input.address.lng,
        }),
        "zone",
      ) as any[];
      zone = z?.[0] ?? null;
      if (!zone) {
        blockers.push({
          code: "zone",
          message: `${restaurant.name} doesn't deliver to this address. Try pickup?`,
        });
      }
    }
  }

  // ---- items
  const ids = [...new Set(input.lines.map((l) => l.item_id))];
  const rows = must(
    await db.from("items").select(
      "id, name, restaurant_id, category_id, base_price_cents, active, modes, tax_code, allow_notes, " +
        "categories(menu_id), item_location_overrides(location_id, price_cents, hidden, sold_out_until), " +
        "item_modifier_groups(position, modifier_groups(id, name, selection, min_select, max_select, required, " +
        "allow_placement, free_quantity, modifiers(id, name, price_cents, active, sold_out_until, position)))",
    ).in("id", ids).eq("restaurant_id", restaurant.id),
    "items",
  ) as any[];
  const items = new Map<string, ItemRow>();
  const outOfMenu = new Set<string>();
  for (const r of rows) {
    const ov = (r.item_location_overrides ?? []).find((o: any) => o.location_id === loc.id);
    if (r.categories?.menu_id && !activeMenus.has(r.categories.menu_id)) outOfMenu.add(r.id);
    const groups: GroupRow[] = (r.item_modifier_groups ?? [])
      .sort((a: any, b: any) => a.position - b.position)
      .map((img: any) => img.modifier_groups)
      .filter(Boolean)
      .map((g: any) => ({
        id: g.id,
        name: g.name,
        selection: g.selection,
        minSelect: g.min_select,
        maxSelect: g.max_select,
        required: g.required,
        allowPlacement: g.allow_placement,
        freeQuantity: g.free_quantity,
        modifiers: (g.modifiers ?? []).sort((a: any, b: any) => a.position - b.position).map((
          m: any,
        ) => ({
          id: m.id,
          name: m.name,
          priceCents: m.price_cents,
          active: m.active,
          soldOutUntil: m.sold_out_until,
        })),
      }));
    items.set(r.id, {
      id: r.id,
      name: r.name,
      categoryId: r.category_id,
      basePriceCents: r.base_price_cents,
      locationPriceCents: ov?.price_cents ?? null,
      active: r.active,
      hidden: ov?.hidden ?? false,
      soldOutUntil: ov?.sold_out_until ?? null,
      modes: r.modes,
      taxCode: r.tax_code,
      allowNotes: r.allow_notes,
      groups,
    });
  }
  const { lines: priced, issues } = priceLines(
    items,
    input.lines.map((l) => ({
      itemId: l.item_id,
      quantity: l.quantity,
      notes: l.notes,
      modifiers: l.modifiers.map((m) => ({ modifierId: m.modifier_id, placement: m.placement })),
    })),
    mode,
    at,
  );
  issues.forEach((i: LineIssue) =>
    blockers.push({ code: i.code, message: i.message, line: i.index })
  );
  input.lines.forEach((l, index) => {
    if (outOfMenu.has(l.item_id)) {
      blockers.push({
        code: "menu_hours",
        message: `${items.get(l.item_id)!.name} isn't served at this time.`,
        line: index,
      });
    }
  });
  const subtotal = subtotalOf(priced);

  // ---- loyalty
  const program = must(
    await db.from("loyalty_programs").select(
      "id, active, points_per_dollar, min_order_to_earn_cents, stack_with_promos, earn_cap_per_day",
    )
      .eq("restaurant_id", restaurant.id).eq("active", true).maybeSingle(),
    "program",
  ) as any;
  let account: any = null;
  let multiplier = 1;
  let spendable = 0;
  if (program && userId) {
    account = must(
      await db.from("loyalty_accounts").select(
        "id, tier_id, flagged_at, loyalty_tiers(multiplier, position)",
      )
        .eq("program_id", program.id).eq("user_id", userId).maybeSingle(),
      "account",
    );
    if (account) {
      multiplier = Number(account.loyalty_tiers?.multiplier ?? 1);
      const bal = must(
        await db.from("loyalty_balances").select("available, reserved").eq("account_id", account.id)
          .maybeSingle(),
        "balance",
      ) as any;
      spendable = (bal?.available ?? 0) - (bal?.reserved ?? 0);
    }
  }
  let reward: RewardRow | null = null;
  const notices: string[] = [];
  if (input.reward_id) {
    const r = must(
      await db.from("rewards").select("*, loyalty_tiers(position)").eq("id", input.reward_id).eq(
        "active",
        true,
      )
        .maybeSingle(),
      "reward",
    ) as any;
    if (!r || !program || r.program_id !== program.id) {
      notices.push("That reward isn't available here.");
    } else if (!userId) {
      notices.push("Sign in to use rewards.");
    } else if (account?.flagged_at) {
      notices.push("Rewards are paused on this account. Please contact the restaurant.");
    } else if (spendable < r.points_cost) {
      notices.push(`You need ${r.points_cost - spendable} more points for ${r.name}.`);
    } else if (
      r.tier_id && (account?.tier_id == null ||
        (account.loyalty_tiers?.position ?? -1) < (r.loyalty_tiers?.position ?? 0))
    ) {
      notices.push(`${r.name} unlocks at a higher tier.`);
    } else {
      reward = {
        id: r.id,
        name: r.name,
        pointsCost: r.points_cost,
        type: r.type,
        value: r.value,
        itemId: r.item_id,
        minSubtotalCents: r.min_subtotal_cents,
      };
    }
  }

  // ---- promotions
  const promoRows = must(
    await db.from("promotions").select("*").eq("restaurant_id", restaurant.id).eq("active", true),
    "promos",
  ) as any[];
  let isFirstOrder = false;
  if (userId) {
    const { count } = await db.from("orders").select("id", { count: "exact", head: true })
      .eq("user_id", userId).eq("restaurant_id", restaurant.id)
      .not("status", "in", "(pending_payment,payment_failed)");
    isFirstOrder = (count ?? 0) === 0;
  }
  const promos: PromoRow[] = [];
  for (const p of promoRows) {
    let uses = 0;
    let customerUses = 0;
    if (p.usage_limit != null) {
      const { count } = await db.from("promotion_redemptions").select("id", {
        count: "exact",
        head: true,
      })
        .eq("promotion_id", p.id);
      uses = count ?? 0;
    }
    if (p.per_customer_limit != null && userId) {
      const { count } = await db.from("promotion_redemptions").select("id", {
        count: "exact",
        head: true,
      })
        .eq("promotion_id", p.id).eq("user_id", userId);
      customerUses = count ?? 0;
    }
    promos.push({
      id: p.id,
      name: p.name,
      code: p.code,
      type: p.type,
      value: p.value,
      minSubtotalCents: p.min_subtotal_cents,
      itemIds: p.item_ids ?? [],
      categoryIds: p.category_ids ?? [],
      modes: p.modes,
      startsAt: p.starts_at,
      endsAt: p.ends_at,
      schedule: p.schedule,
      usageLimit: p.usage_limit,
      perCustomerLimit: p.per_customer_limit,
      firstOrderOnly: p.first_order_only,
      membersOnly: p.members_only,
      autoApply: p.auto_apply,
      active: p.active,
      uses,
      customerUses,
    });
  }
  const local = localParts(at, loc.timezone);
  const zoneFee = zone?.fee_cents ?? 0;
  const discounts = chooseDiscounts({
    lines: priced,
    ctx: {
      mode,
      localWeekday: local.weekday,
      localTime: local.time,
      now: at,
      isFirstOrder,
      isMember: account != null,
      deliveryFeeCents: zoneFee,
    },
    promos,
    code: input.promo_code,
    reward,
    stackRewardWithPromo: program?.stack_with_promos ?? false,
  });
  notices.push(...discounts.notices);
  const discount = discounts.promoDiscountCents + discounts.rewardDiscountCents;

  // ---- fees, minimums
  const deliveryFee = mode === "delivery" && !discounts.freeDelivery ? zoneFee : 0;
  const minOrder = mode === "delivery" ? zone?.min_order_cents ?? 0 : 0;
  if (minOrder > 0 && subtotal < minOrder) {
    blockers.push({
      code: "min_order",
      message: `Add ${fmt(minOrder - subtotal)} more to order delivery.`,
    });
  }
  const feeRows = must(
    await db.from("fees").select(
      "type, mode, pct_bps, flat_cents, cap_cents, threshold_cents, active",
    )
      .eq("location_id", loc.id).eq("active", true),
    "fees",
  ) as any[];
  const fees = computeFees(
    feeRows.map((f): FeeRow => ({
      type: f.type,
      mode: f.mode,
      pctBps: f.pct_bps,
      flatCents: f.flat_cents,
      capCents: f.cap_cents,
      thresholdCents: f.threshold_cents,
      active: f.active,
    })),
    subtotal,
    discount,
  );

  // ---- tax
  const taxAddress = mode === "delivery" && input.address
    ? input.address
    : { line1: loc.line1, city: loc.city, state: loc.state, zip: loc.zip };
  // Toast-linked stores: Toast's tax so the app total equals the POS total.
  const toast = loc.pos_provider === "toast"
    ? await toastPrices(db, {
      locationId: loc.id,
      mode,
      lines: priced,
      address: mode === "delivery" ? (input.address ?? null) : null,
      deliveryFeeCents: deliveryFee,
      serviceFeeCents: fees.serviceFeeCents,
      otherFeesCents: fees.smallOrderFeeCents + fees.packagingFeeCents,
      promoDiscountCents: discounts.promoDiscountCents,
      rewardDiscountCents: discounts.rewardDiscountCents,
    })
    : null;
  const tax = priced.length === 0
    ? { taxCents: 0, source: "estimate" as const, calculationId: null }
    : toast
    ? { taxCents: toast.taxCents, source: "toast" as const, calculationId: null }
    : await calculateTax({
      lines: priced,
      discountCents: discount,
      feesCents: fees.serviceFeeCents + fees.smallOrderFeeCents + fees.packagingFeeCents,
      deliveryFeeCents: deliveryFee,
      address: taxAddress,
    });

  // ---- tip & totals
  const tippingAllowed = mode === "delivery" || loc.pickup_tipping;
  const tip = tippingAllowed
    ? computeTip(
      input.tip ? { percentBps: input.tip.percent_bps, customCents: input.tip.custom_cents } : null,
      subtotal,
    )
    : 0;
  const totals = total({
    subtotalCents: subtotal,
    discountCents: discount,
    deliveryFeeCents: deliveryFee,
    serviceFeeCents: fees.serviceFeeCents,
    otherFeesCents: fees.smallOrderFeeCents + fees.packagingFeeCents,
    taxCents: tax.taxCents,
    tipCents: tip,
  });
  let points = 0;
  if (program && userId) {
    const events = must(
      await db.from("loyalty_bonus_events").select("kind, multiplier, item_id, points")
        .eq("program_id", program.id).eq("active", true)
        .lte("starts_at", at.toISOString()).gt("ends_at", at.toISOString()),
      "bonus events",
    ) as any[];
    let earnedToday = 0;
    if (account && program.earn_cap_per_day > 0) {
      const since = new Date(now.getTime() - 86_400_000).toISOString();
      const rows = must(
        await db.from("loyalty_ledger").select("points").eq("account_id", account.id)
          .eq("type", "earn_pending").gte("created_at", since),
        "earned today",
      ) as { points: number }[];
      earnedToday = rows.reduce((s, r) => s + r.points, 0);
    }
    const earn = loyaltyEarn({
      subtotalAfterDiscount: subtotal - discount,
      pointsPerDollar: Number(program.points_per_dollar),
      tierMultiplier: multiplier,
      minOrderToEarnCents: program.min_order_to_earn_cents,
      lines: priced.map((l) => ({ itemId: l.itemId, quantity: l.quantity })),
      events: events.map((e) => ({
        kind: e.kind,
        multiplier: Number(e.multiplier),
        itemId: e.item_id,
        points: e.points,
      })),
      capPerDay: program.earn_cap_per_day,
      earnedToday,
    });
    points = earn.points;
    if (earn.capped) notices.push("You've reached today's points limit here.");
  }

  // ---- ETA
  const prep = loc.default_prep_minutes + loc.busy_extra_minutes;
  const etaMin = prep + (mode === "delivery" ? 10 + (zone?.extra_minutes ?? 0) : 0);
  const etaMax = etaMin + 10;
  const promised = scheduledFor
    ? new Date(scheduledFor)
    : new Date(now.getTime() + etaMax * 60_000);
  const provider = mode === "delivery" ? (zone?.provider ?? "in_house") : null;

  const quote: Quote = {
    restaurant: { id: restaurant.id, name: restaurant.name },
    location_id: loc.id,
    mode,
    lines: priced.map((l) => ({
      item_id: l.itemId,
      name: l.name,
      quantity: l.quantity,
      unit_price_cents: l.unitPriceCents,
      line_total_cents: l.lineTotalCents,
      notes: l.notes,
      modifiers: l.modifiers.map((m) => ({
        group: m.group,
        name: m.name,
        price_cents: m.priceCents,
        placement: m.placement,
      })),
    })),
    blockers,
    notices,
    subtotal_cents: totals.subtotalCents,
    discount_cents: totals.discountCents,
    promo_discount_cents: discounts.promoDiscountCents,
    reward_discount_cents: discounts.rewardDiscountCents,
    delivery_fee_cents: totals.deliveryFeeCents,
    service_fee_cents: totals.serviceFeeCents,
    small_order_fee_cents: fees.smallOrderFeeCents,
    other_fees_cents: totals.otherFeesCents,
    tax_cents: totals.taxCents,
    tip_cents: totals.tipCents,
    total_cents: totals.totalCents,
    tip_base_cents: subtotal,
    tipping_allowed: tippingAllowed,
    min_order_cents: minOrder,
    points_to_earn: points,
    promotion: discounts.promo ? { id: discounts.promo.id, name: discounts.promo.name } : null,
    reward: reward && discounts.rewardApplied
      ? { id: reward.id, name: reward.name, points: reward.pointsCost }
      : null,
    eta: { min: etaMin, max: etaMax },
    promised_at: promised.toISOString(),
    scheduled_for: scheduledFor,
    tax_source: tax.source,
    pricing_source: toast ? "toast" : "internal",
  };
  return {
    quote,
    internals: {
      priced,
      totals,
      restaurantId: restaurant.id,
      stripeAccountId: restaurant.stripe_account_id,
      chargesEnabled: restaurant.stripe_charges_enabled,
      applicationFeeCents: applicationFee(
        totals,
        restaurant.commission_bps,
        provider != null && provider !== "in_house",
      ),
      zoneId: zone?.id ?? null,
      provider,
      taxCalculationId: tax.calculationId,
      loyaltyProgramId: program?.id ?? null,
      loyaltyAccountId: account?.id ?? null,
      rewardPoints: quote.reward ? reward!.pointsCost : 0,
      promotionId: discounts.promo?.id ?? null,
      autoAccept: loc.auto_accept,
      location: loc,
    },
  };
}
