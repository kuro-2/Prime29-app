// customer_order_action — cancel before the store accepts, and curbside /
// pickup "I'm here".
import { z } from "zod";
import { handler, HttpError, json, parseBody } from "../_shared/http.ts";
import { adminClient, must, requireUser } from "../_shared/supabase.ts";
import { processOrderRefunds } from "../_shared/refund.ts";

const schema = z.discriminatedUnion("action", [
  z.object({
    action: z.literal("cancel"),
    order_id: z.string().uuid(),
    reason: z.string().max(300).optional(),
  }),
  z.object({
    action: z.literal("arrived"),
    order_id: z.string().uuid(),
    spot: z.string().trim().max(20).optional(),
  }),
]);

Deno.serve(handler(async (req) => {
  const body = await parseBody(req, schema);
  const user = await requireUser(req);
  const db = adminClient();
  const order = must(
    await db.from("orders").select("id, user_id, status").eq("id", body.order_id).maybeSingle(),
    "order",
  ) as any;
  if (!order || order.user_id !== user.id) {
    throw new HttpError(404, "not_found", "We couldn't find that order.");
  }

  if (body.action === "cancel") {
    if (order.status !== "placed") {
      throw new HttpError(
        409,
        "too_late",
        "The restaurant has already started your order. Use Help if something's wrong.",
      );
    }
    const res = await db.rpc("transition_order", {
      p_order: order.id,
      p_to: "cancelled",
      p_actor: user.id,
      p_role: "customer",
      p_note: body.reason ?? "Cancelled by customer",
    });
    if (res.error?.code === "22023") {
      throw new HttpError(409, "too_late", "The restaurant has already started your order.");
    }
    must(res, "cancel");
    await processOrderRefunds(db, order.id);
    return json({ status: "cancelled" });
  }

  const ok = must(
    await db.rpc("mark_arrived", { p_order: order.id, p_user: user.id, p_spot: body.spot ?? null }),
    "arrived",
  );
  if (!ok) throw new HttpError(409, "not_now", "This order can't be checked in right now.");
  return json({ arrived: true });
}));
