// Sales tax: Stripe Tax when configured, else a per-state estimate so dev and
// demo builds still show realistic totals (tax_source = 'estimate').
import { allocate, bps, type PricedLine } from "./pricing.ts";
import { stripe, stripeConfigured } from "./stripe.ts";

export interface TaxAddress {
  line1: string;
  city: string;
  state: string;
  zip: string;
}

export interface TaxInput {
  lines: PricedLine[];
  discountCents: number;
  /** Taxable fees (service, small order, packaging). */
  feesCents: number;
  deliveryFeeCents: number;
  address: TaxAddress;
}

export interface TaxResult {
  taxCents: number;
  source: "stripe" | "estimate";
  calculationId: string | null;
}

/** Approximate combined state + average local rates, basis points. */
const ESTIMATE_BPS: Record<string, number> = {
  NJ: 663,
  NY: 888,
  TX: 825,
  CA: 885,
  FL: 702,
  IL: 886,
  PA: 634,
  MA: 625,
  CO: 781,
  WA: 938,
  GA: 740,
  NC: 700,
  AZ: 838,
  OH: 724,
  MI: 600,
  VA: 577,
  TN: 955,
  NV: 824,
};
const DEFAULT_BPS = 700;
/** Food for immediate consumption is taxed; delivery charges are taxable in many states. */
const DELIVERY_TAXED = new Set(["NY", "TX", "WA", "CT", "OH", "MN", "NM", "SD", "TN", "WV"]);

export function estimateTax(input: TaxInput): TaxResult {
  const rate = ESTIMATE_BPS[input.address.state] ?? DEFAULT_BPS;
  const food = input.lines.reduce((a, l) => a + l.lineTotalCents, 0) - input.discountCents;
  const deliveryTaxed = DELIVERY_TAXED.has(input.address.state) ? input.deliveryFeeCents : 0;
  // Per-line rounding: food lines, fees and delivery rounded separately.
  const discounts = allocate(input.discountCents, input.lines.map((l) => l.lineTotalCents));
  const lineTax = input.lines.reduce(
    (a, l, i) => a + bps(Math.max(0, l.lineTotalCents - discounts[i]), rate),
    0,
  );
  const tax = (food > 0 ? lineTax : 0) + bps(input.feesCents, rate) + bps(deliveryTaxed, rate);
  return { taxCents: tax, source: "estimate", calculationId: null };
}

export async function calculateTax(input: TaxInput): Promise<TaxResult> {
  if (!stripeConfigured()) return estimateTax(input);
  const discounts = allocate(input.discountCents, input.lines.map((l) => l.lineTotalCents));
  const lineItems = input.lines.map((l, i) => ({
    amount: Math.max(0, l.lineTotalCents - discounts[i]),
    reference: `line_${i}_${l.itemId}`.slice(0, 200),
    tax_code: l.taxCode ?? "txcd_40060003", // prepared food
    tax_behavior: "exclusive" as const,
    quantity: l.quantity,
  }));
  if (input.feesCents > 0) {
    lineItems.push({
      amount: input.feesCents,
      reference: "fees",
      tax_code: "txcd_20030000", // general services
      tax_behavior: "exclusive",
      quantity: 1,
    });
  }
  try {
    const calc = await stripe().tax.calculations.create({
      currency: "usd",
      line_items: lineItems,
      customer_details: {
        address: {
          line1: input.address.line1,
          city: input.address.city,
          state: input.address.state,
          postal_code: input.address.zip,
          country: "US",
        },
        address_source: "shipping",
      },
      shipping_cost: input.deliveryFeeCents > 0
        ? { amount: input.deliveryFeeCents, tax_behavior: "exclusive" }
        : undefined,
    });
    return {
      taxCents: calc.tax_amount_exclusive,
      source: "stripe",
      calculationId: calc.id ?? null,
    };
  } catch (e) {
    // Never block an order on the tax service: fall back and flag it.
    console.error("stripe tax failed, using estimate", (e as Error).message);
    return estimateTax(input);
  }
}
