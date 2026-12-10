// stripe_webhook — payment and Connect events. Signature-verified; every
// branch is idempotent because Stripe retries deliveries.
import { env, json } from "../_shared/http.ts";
import { adminClient } from "../_shared/supabase.ts";
import { autoAcceptIfEnabled } from "../_shared/auto_accept.ts";
import { pushNowIfToast } from "../_shared/toast/worker.ts";
import { registerDeliveryHooks } from "../_shared/delivery/dispatch.ts";
import { cryptoProvider, type Stripe, stripe } from "../_shared/stripe.ts";

Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response("POST only", { status: 405 });
  const signature = req.headers.get("Stripe-Signature");
  const body = await req.text();
  let event: Stripe.Event;
  try {
    event = await stripe().webhooks.constructEventAsync(
      body,
      signature ?? "",
      env("STRIPE_WEBHOOK_SECRET"),
      undefined,
      cryptoProvider,
    );
  } catch (e) {
    console.warn("bad signature", (e as Error).message);
    return new Response("bad signature", { status: 400 });
  }
  try {
    await handle(event);
    return json({ received: true });
  } catch (e) {
    console.error("webhook failed", event.type, e);
    return new Response("retry", { status: 500 }); // Stripe will retry
  }
});

registerDeliveryHooks();

async function handle(event: Stripe.Event) {
  const db = adminClient();
  switch (event.type) {
    case "payment_intent.succeeded": {
      const pi = event.data.object as Stripe.PaymentIntent;
      const orderId = pi.metadata?.order_id;
      if (!orderId) return;
      const { data: placed, error } = await db.rpc("mark_order_paid", {
        p_order: orderId,
        p_payment_intent: pi.id,
      });
      if (error) throw error;
      if (placed === true) {
        await autoAcceptIfEnabled(db, orderId);
        await pushNowIfToast(db, orderId);
      }
      // Card fingerprint for referral abuse checks (one reward per card).
      if (typeof pi.latest_charge === "string") {
        try {
          const charge = await stripe().charges.retrieve(pi.latest_charge);
          const fp = charge.payment_method_details?.card?.fingerprint;
          if (fp) await db.from("orders").update({ card_fingerprint: fp }).eq("id", orderId);
        } catch (e) {
          console.warn("card fingerprint", orderId, (e as Error).message);
        }
      }
      // Record the sale with Stripe Tax for filing (best effort, idempotent by reference).
      const { data: order } = await db.from("orders").select("tax_calculation_id, short_code")
        .eq("id", orderId).maybeSingle();
      if (order?.tax_calculation_id) {
        try {
          await stripe().tax.transactions.createFromCalculation({
            calculation: order.tax_calculation_id,
            reference: `order_${order.short_code}_${orderId}`,
          });
        } catch (e) {
          console.warn("tax transaction", (e as Error).message);
        }
      }
      return;
    }
    case "payment_intent.payment_failed":
    case "payment_intent.canceled": {
      const pi = event.data.object as Stripe.PaymentIntent;
      const orderId = pi.metadata?.order_id;
      if (!orderId) return;
      // A failed attempt can be retried in PaymentSheet; only cancel ends it.
      if (event.type === "payment_intent.canceled") {
        const { error } = await db.rpc("mark_order_payment_failed", {
          p_order: orderId,
          p_reason: pi.cancellation_reason ?? "canceled",
        });
        if (error) throw error;
      }
      return;
    }
    case "charge.refunded": {
      const charge = event.data.object as Stripe.Charge;
      const piId = typeof charge.payment_intent === "string"
        ? charge.payment_intent
        : charge.payment_intent?.id;
      if (!piId) return;
      const refunded = charge.amount_refunded;
      const { error } = await db.from("orders").update({
        refunded_cents: refunded,
        payment_status: refunded >= charge.amount ? "refunded" : "partially_refunded",
      }).eq("payment_intent_id", piId);
      if (error) throw error;
      return;
    }
    case "account.updated": {
      const acct = event.data.object as Stripe.Account;
      const { error } = await db.from("restaurants").update({
        stripe_charges_enabled: acct.charges_enabled,
        stripe_payouts_enabled: acct.payouts_enabled,
        stripe_details_submitted: acct.details_submitted,
      }).eq("stripe_account_id", acct.id);
      if (error) throw error;
      return;
    }
  }
}
