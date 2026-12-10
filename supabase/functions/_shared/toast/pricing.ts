// Quote pricing via Toast POST /prices for Toast-linked stores, so the app
// total equals the POS total. Any failure returns null → internal quote
// (pricing_source='internal'), never a blocked checkout.
import type { SupabaseClient } from "@supabase/supabase-js";
import type { PricedLine } from "../pricing.ts";
import { toastClient, toastEnabled } from "./client.ts";
import { buildToastOrder, cents } from "./mapper.ts";
import { TOAST_PATHS } from "./paths.ts";
import { order as orderSchema } from "./types.ts";
import { guidLookup, loadLink } from "./worker.ts";

export interface ToastPricing {
  taxCents: number;
  /** Toast's check amount before tax (items − discounts + charges). */
  amountCents: number;
}

export interface ToastPricingInput {
  locationId: string;
  mode: "delivery" | "pickup" | "curbside";
  lines: PricedLine[];
  address: Record<string, any> | null;
  deliveryFeeCents: number;
  serviceFeeCents: number;
  otherFeesCents: number;
  promoDiscountCents: number;
  rewardDiscountCents: number;
}

export async function toastPrices(
  db: SupabaseClient,
  input: ToastPricingInput,
): Promise<ToastPricing | null> {
  if (!toastEnabled() || input.lines.length === 0) return null;
  try {
    const link = await loadLink(db, input.locationId);
    if (!link || !["live", "testing"].includes(link.status)) return null;
    const body = buildToastOrder(
      {
        id: "00000000-0000-4000-8000-000000000000",
        short_code: "QUOTE",
        mode: input.mode,
        scheduled_for: null,
        instructions: null,
        customer_snapshot: null,
        address_snapshot: input.address,
        curbside_details: null,
        subtotal_cents: 0,
        delivery_fee_cents: input.deliveryFeeCents,
        service_fee_cents: input.serviceFeeCents,
        other_fees_cents: input.otherFeesCents,
        tax_cents: 0,
        tip_cents: 0,
        total_cents: 0,
        promo_discount_cents: input.promoDiscountCents,
        reward_discount_cents: input.rewardDiscountCents,
        items: input.lines.map((l) => ({
          item_id: l.itemId,
          name_snapshot: l.name,
          quantity: l.quantity,
          notes: l.notes,
          modifiers: l.modifiers.map((m) => ({
            modifier_id: m.modifierId,
            group_id: m.groupId,
            name: m.name,
            placement: m.placement,
          })),
        })),
      },
      link,
      await guidLookup(db, input.locationId),
    ) as any;
    // A price check carries no payment.
    delete body.checks[0].payments;
    const res = orderSchema.parse(
      await toastClient(db).post(TOAST_PATHS.prices, link.restaurant_guid, body),
    );
    const check = res.checks[0];
    if (!check || check.taxAmount == null) return null;
    return { taxCents: cents(check.taxAmount), amountCents: cents(check.amount) };
  } catch (e) {
    console.warn("toast prices fell back to internal", (e as Error).message);
    return null;
  }
}
