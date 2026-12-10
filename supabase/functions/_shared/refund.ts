// Processes queued refunds (refunds.status = 'pending'): Stripe refund on the
// destination charge (reversing the transfer and app fee proportionally), or
// an instant "refund" for simulated dev payments.
import type { SupabaseClient } from "@supabase/supabase-js";
import { stripe, stripeConfigured } from "./stripe.ts";

export interface RefundOutcome {
  id: string;
  ok: boolean;
  error?: string;
}

export async function processRefund(db: SupabaseClient, refundId: string): Promise<RefundOutcome> {
  const { data: rf, error } = await db.from("refunds")
    .select(
      "id, amount_cents, reason, status, attempts, orders(id, payment_intent_id, simulated_payment)",
    )
    .eq("id", refundId).maybeSingle();
  if (error || !rf) return { id: refundId, ok: false, error: error?.message ?? "not found" };
  if (rf.status === "succeeded") return { id: refundId, ok: true };
  const order = (rf as any).orders;
  try {
    let stripeRefundId = `sim_${rf.id}`;
    if (!order.simulated_payment) {
      if (!stripeConfigured() || !order.payment_intent_id) throw new Error("Stripe not configured");
      const refund = await stripe().refunds.create({
        payment_intent: order.payment_intent_id,
        amount: rf.amount_cents,
        reverse_transfer: true,
        refund_application_fee: true,
        reason: "requested_by_customer",
        metadata: { order_id: order.id, refund_id: rf.id, note: String(rf.reason).slice(0, 200) },
      }, { idempotencyKey: `refund_${rf.id}` });
      stripeRefundId = refund.id;
    }
    const { error: e2 } = await db.rpc("complete_refund", {
      p_refund: rf.id,
      p_stripe_refund: stripeRefundId,
    });
    if (e2) throw new Error(e2.message);
    return { id: rf.id, ok: true };
  } catch (e) {
    const message = (e as Error).message;
    await db.from("refunds").update({
      attempts: (rf.attempts ?? 0) + 1,
      last_error: message.slice(0, 500),
      status: (rf.attempts ?? 0) + 1 >= 8 ? "failed" : "pending",
    }).eq("id", rf.id);
    console.error("refund failed", rf.id, message);
    return { id: rf.id, ok: false, error: message };
  }
}

/** Refunds queued for an order (e.g. right after a store rejects it). */
export async function processOrderRefunds(db: SupabaseClient, orderId: string) {
  const { data } = await db.from("refunds").select("id").eq("order_id", orderId).eq(
    "status",
    "pending",
  );
  return await Promise.all((data ?? []).map((r: any) => processRefund(db, r.id)));
}
