// merchant_order_action — staff move orders through the state machine
// (enforced in SQL), reject/cancel with automatic refunds, partial refunds.
import { z } from "zod";
import { handler, HttpError, json, parseBody } from "../_shared/http.ts";
import { adminClient, isPlatformAdmin, must, requireUser } from "../_shared/supabase.ts";
import { processOrderRefunds } from "../_shared/refund.ts";
import { afterTransition } from "../_shared/hooks.ts";
import { registerDeliveryHooks } from "../_shared/delivery/dispatch.ts";

const schema = z.object({
  order_id: z.string().uuid(),
  action: z.enum([
    "accept",
    "reject",
    "start",
    "ready",
    "handed_off",
    "out_for_delivery",
    "delivered",
    "cancel",
    "refund",
  ]),
  prep_minutes: z.number().int().min(1).max(240).optional(),
  reason: z.string().trim().min(1).max(300).optional(),
  amount_cents: z.number().int().min(1).optional(),
});

const RANK = { staff: 0, manager: 1, owner: 2 } as const;
type Role = keyof typeof RANK;

const TARGET: Record<string, string> = {
  accept: "accepted",
  reject: "rejected",
  start: "preparing",
  ready: "ready",
  handed_off: "picked_up",
  out_for_delivery: "out_for_delivery",
  delivered: "delivered",
  cancel: "cancelled_by_store",
};

registerDeliveryHooks();

Deno.serve(handler(async (req) => {
  const body = await parseBody(req, schema);
  const user = await requireUser(req);
  const db = adminClient();

  const order = must(
    await db.from("orders").select(
      "id, status, location_id, restaurant_id, total_cents, refunded_cents, payment_status",
    )
      .eq("id", body.order_id).maybeSingle(),
    "order",
  ) as any;
  if (!order) throw new HttpError(404, "not_found", "We couldn't find that order.");
  // Platform admins (server-set app_metadata, never user_metadata) act as
  // owners for platform refunds and support escalations (PRD §9).
  const role = isPlatformAdmin(user) ? "owner" : must(
    await db.rpc("member_role_for", { p_user: user.id, p_location: order.location_id }),
    "role",
  ) as Role | null;
  if (!role) throw new HttpError(403, "forbidden", "You don't have access to this order.");

  const need: Role =
    body.action === "refund" || (body.action === "cancel" && order.status !== "placed")
      ? "manager"
      : "staff";
  if (RANK[role] < RANK[need]) {
    throw new HttpError(403, "forbidden", "Ask a manager to do this.");
  }
  if (
    (body.action === "reject" || body.action === "cancel" || body.action === "refund") &&
    !body.reason
  ) {
    throw new HttpError(400, "reason_required", "Add a reason so we can tell the guest.");
  }
  if (body.action === "accept" && !body.prep_minutes) {
    throw new HttpError(400, "prep_required", "Choose a prep time.");
  }

  if (body.action === "refund") {
    const refundable = order.total_cents - order.refunded_cents;
    const amount = body.amount_cents ?? refundable;
    if (
      !["succeeded", "partially_refunded"].includes(order.payment_status) || amount > refundable
    ) {
      throw new HttpError(
        400,
        "refund_amount",
        `You can refund up to $${(refundable / 100).toFixed(2)}.`,
      );
    }
    must(
      await db.from("refunds").insert({
        order_id: order.id,
        amount_cents: amount,
        reason: body.reason,
        created_by: user.id,
      }),
      "refund",
    );
    await audit(db, order, user.id, "order.refund", { amount_cents: amount, reason: body.reason });
    const results = await processOrderRefunds(db, order.id);
    return json({ refunded_cents: amount, ok: results.every((r) => r.ok) });
  }

  const to = TARGET[body.action];
  const res = await db.rpc("transition_order", {
    p_order: order.id,
    p_to: to,
    p_actor: user.id,
    p_role: role,
    p_note: body.reason ?? null,
    p_prep_minutes: body.prep_minutes ?? null,
  });
  if (res.error) {
    if (res.error.code === "22023") {
      throw new HttpError(
        409,
        "bad_transition",
        "This order has already moved on. Refresh to see the latest.",
      );
    }
    must(res, "transition");
  }
  if (body.action === "reject" || body.action === "cancel") {
    await audit(db, order, user.id, `order.${body.action}`, { reason: body.reason });
    await processOrderRefunds(db, order.id);
  }
  await afterTransition(db, order.id, to);
  return json({ status: to, ...(res.data as object) });
}));

async function audit(db: any, order: any, actor: string, action: string, after: unknown) {
  await db.from("audit_log").insert({
    restaurant_id: order.restaurant_id,
    actor_user_id: actor,
    action,
    entity: "order",
    entity_id: order.id,
    before: { status: order.status, refunded_cents: order.refunded_cents },
    after,
  });
}
