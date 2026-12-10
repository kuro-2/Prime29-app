// place_order — re-validates a signed quote, creates the order atomically
// (pending_payment), reserves reward points and opens a Stripe PaymentIntent
// on the restaurant's connected account (destination charge + app fee).
import { z } from "zod";
import { env, handler, HttpError, isProd, json, parseBody } from "../_shared/http.ts";
import { adminClient, must, requireUser } from "../_shared/supabase.ts";
import { buildQuote, quoteInputSchema } from "../_shared/quote.ts";
import { hashJson, signToken, verifyToken } from "../_shared/token.ts";
import { stripe, stripeConfigured } from "../_shared/stripe.ts";
import { autoAcceptIfEnabled } from "../_shared/auto_accept.ts";
import { pushNowIfToast } from "../_shared/toast/worker.ts";
import { registerDeliveryHooks } from "../_shared/delivery/dispatch.ts";

registerDeliveryHooks();

const schema = z.object({
  quote: quoteInputSchema,
  quote_token: z.string().min(10).max(4000),
  idempotency_key: z.string().min(8).max(100),
  customer: z.object({
    name: z.string().trim().min(1).max(100),
    phone: z.string().regex(/^\+1\d{10}$/).nullish(),
  }),
  instructions: z.string().max(500).nullish(),
  curbside: z.object({
    vehicle: z.string().max(60),
    color: z.string().max(30).nullish(),
    plate: z.string().max(15).nullish(),
  }).nullish(),
});

interface TokenPayload {
  h: string;
  uid: string | null;
  total: number;
}

Deno.serve(handler(async (req) => {
  const body = await parseBody(req, schema);
  const user = await requireUser(req);
  const db = adminClient();

  // Same idempotency key → same order (safe retries after network errors).
  const prior = must(
    await db.from("orders").select(
      "id, short_code, user_id, status, payment_intent_id, total_cents",
    )
      .eq("idempotency_key", body.idempotency_key).maybeSingle(),
    "prior",
  ) as any;
  if (prior) {
    if (prior.user_id !== user.id) {
      throw new HttpError(409, "conflict", "Something went wrong. Please try again.");
    }
    return json(await paymentReply(prior, user.id));
  }

  const verified = await verifyToken<TokenPayload>(body.quote_token);
  if (!verified.ok && verified.reason === "invalid") {
    throw new HttpError(400, "bad_token", "Something went wrong. Please review your order again.");
  }
  if (
    verified.ok &&
    (verified.payload.h !== await hashJson(body.quote) || verified.payload.uid !== user.id)
  ) {
    throw new HttpError(400, "bad_token", "Something went wrong. Please review your order again.");
  }

  const { quote, internals } = await buildQuote(db, body.quote, user.id);
  if (quote.blockers.length > 0) {
    throw new HttpError(422, "blocked", quote.blockers[0].message, { quote });
  }
  // Expired token or a changed price: show the guest the new numbers first.
  if (!verified.ok || verified.payload.total !== quote.total_cents) {
    const token = await signToken({
      h: await hashJson(body.quote),
      uid: user.id,
      total: quote.total_cents,
    });
    throw new HttpError(409, "price_changed", "Prices were updated. Please review your total.", {
      previous_total_cents: verified.ok ? verified.payload.total : null,
      quote,
      quote_token: token,
    });
  }
  if (body.quote.mode === "curbside" && !body.curbside) {
    throw new HttpError(400, "curbside", "Tell us about your car so we can bring your order out.");
  }

  // Enroll in the restaurant's rewards on first order.
  let accountId = internals.loyaltyAccountId;
  if (!accountId && internals.loyaltyProgramId) {
    const acct = must(
      await db.from("loyalty_accounts").upsert(
        { program_id: internals.loyaltyProgramId, user_id: user.id },
        { onConflict: "program_id,user_id" },
      ).select("id").single(),
      "enroll",
    ) as any;
    accountId = acct.id;
  }

  const t = internals.totals;
  const placed = must(
    await db.rpc("place_order_tx", {
      p: {
        order: {
          user_id: user.id,
          restaurant_id: internals.restaurantId,
          location_id: quote.location_id,
          mode: quote.mode,
          scheduled_for: quote.scheduled_for,
          promised_at: quote.promised_at,
          address_snapshot: quote.mode === "delivery" ? body.quote.address : null,
          customer_snapshot: {
            name: body.customer.name,
            phone: body.customer.phone ?? null,
            email: user.email ?? null,
          },
          curbside_details: body.curbside ?? null,
          instructions: body.instructions ?? null,
          subtotal_cents: t.subtotalCents,
          discount_cents: t.discountCents,
          delivery_fee_cents: t.deliveryFeeCents,
          service_fee_cents: t.serviceFeeCents,
          other_fees_cents: t.otherFeesCents,
          tax_cents: t.taxCents,
          tip_cents: t.tipCents,
          total_cents: t.totalCents,
          promotion_id: internals.promotionId,
          reward_id: quote.reward?.id ?? null,
          reward_points: internals.rewardPoints,
          loyalty_account_id: accountId,
          delivery_zone_id: internals.zoneId,
          delivery_provider: internals.provider,
          application_fee_cents: internals.applicationFeeCents,
          tax_calculation_id: internals.taxCalculationId,
          tax_source: quote.tax_source,
          points_earned: quote.points_to_earn,
          idempotency_key: body.idempotency_key,
        },
        items: internals.priced.map((l) => ({
          item_id: l.itemId,
          name_snapshot: l.name,
          unit_price_cents: l.unitPriceCents,
          quantity: l.quantity,
          line_total_cents: l.lineTotalCents,
          notes: l.notes,
          modifiers: l.modifiers.map((m) => ({
            modifier_id: m.modifierId,
            group_id: m.groupId,
            group: m.group,
            name: m.name,
            price_cents: m.priceCents,
            placement: m.placement,
          })),
        })),
      },
    }),
    "place_order_tx",
  ) as any;

  if (quote.pricing_source === "toast") {
    must(
      await db.from("orders").update({ pricing_source: "toast" }).eq("id", placed.order_id),
      "pricing",
    );
  }
  const order = {
    id: placed.order_id,
    short_code: placed.short_code,
    user_id: user.id,
    status: "pending_payment",
  };

  // Payment.
  if (!stripeConfigured()) {
    if (isProd()) {
      throw new HttpError(
        503,
        "payments_off",
        "Payments aren't available right now. Please try again soon.",
      );
    }
    must(
      await db.rpc("mark_order_paid", {
        p_order: order.id,
        p_payment_intent: null,
        p_simulated: true,
      }),
      "sim",
    );
    await autoAcceptIfEnabled(db, order.id);
    await pushNowIfToast(db, order.id);
    return json({ order_id: order.id, short_code: order.short_code, payment: { simulated: true } });
  }
  if ((!internals.stripeAccountId || !internals.chargesEnabled) && isProd()) {
    throw new HttpError(
      503,
      "restaurant_payments",
      "This restaurant can't take card payments yet.",
    );
  }

  const customerId = await stripeCustomer(user.id, user.email ?? undefined, body.customer.name);
  const destination = internals.stripeAccountId && internals.chargesEnabled
    ? internals.stripeAccountId
    : null;
  const pi = await stripe().paymentIntents.create({
    amount: t.totalCents,
    currency: "usd",
    customer: customerId,
    automatic_payment_methods: { enabled: true },
    description: `${quote.restaurant.name} order #${order.short_code}`,
    metadata: {
      order_id: order.id,
      short_code: order.short_code,
      restaurant_id: internals.restaurantId,
    },
    ...(destination
      ? { application_fee_amount: internals.applicationFeeCents, transfer_data: { destination } }
      : {}),
  }, { idempotencyKey: `pi_${body.idempotency_key}` });
  must(await db.from("orders").update({ payment_intent_id: pi.id }).eq("id", order.id), "pi");

  return json({
    order_id: order.id,
    short_code: order.short_code,
    payment: await sheetParams(pi.client_secret!, customerId),
  });
}));

async function stripeCustomer(
  userId: string,
  email: string | undefined,
  name: string,
): Promise<string> {
  const db = adminClient();
  const profile = must(
    await db.from("profiles").select("stripe_customer_id").eq("id", userId).maybeSingle(),
    "profile",
  ) as any;
  if (profile?.stripe_customer_id) return profile.stripe_customer_id;
  const c = await stripe().customers.create(
    { email, name, metadata: { user_id: userId } },
    { idempotencyKey: `cus_${userId}` },
  );
  must(await db.from("profiles").update({ stripe_customer_id: c.id }).eq("id", userId), "customer");
  return c.id;
}

async function sheetParams(clientSecret: string, customerId: string) {
  // CustomerSession lets PaymentSheet show and save the guest's cards.
  const session = await stripe().customerSessions.create({
    customer: customerId,
    components: {
      mobile_payment_element: {
        enabled: true,
        features: {
          payment_method_save: "enabled",
          payment_method_redisplay: "enabled",
          payment_method_remove: "enabled",
        },
      },
    } as any,
  });
  return {
    client_secret: clientSecret,
    customer_id: customerId,
    customer_session_client_secret: session.client_secret,
    merchant_display_name: env("STRIPE_MERCHANT_DISPLAY_NAME") || "Prime29",
  };
}

async function paymentReply(order: any, userId: string) {
  const base = { order_id: order.id, short_code: order.short_code };
  if (order.status !== "pending_payment") return { ...base, payment: { already_paid: true } };
  if (!order.payment_intent_id || !stripeConfigured()) {
    return { ...base, payment: { simulated: true } };
  }
  const pi = await stripe().paymentIntents.retrieve(order.payment_intent_id);
  const profile = must(
    await adminClient().from("profiles").select("stripe_customer_id").eq("id", userId)
      .maybeSingle(),
    "profile",
  ) as any;
  return { ...base, payment: await sheetParams(pi.client_secret!, profile.stripe_customer_id) };
}
