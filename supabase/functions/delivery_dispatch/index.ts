// delivery_dispatch — staff ask for a courier again (after a failed or
// cancelled request). Any team member at the location may retry.
import { z } from "zod";
import { handler, HttpError, json, parseBody } from "../_shared/http.ts";
import { adminClient, must, requireUser } from "../_shared/supabase.ts";
import { dispatchOrder } from "../_shared/delivery/dispatch.ts";

const schema = z.object({ order_id: z.string().uuid() });

Deno.serve(handler(async (req) => {
  const body = await parseBody(req, schema);
  const user = await requireUser(req);
  const db = adminClient();
  const order = must(
    await db.from("orders").select("id, location_id, status").eq("id", body.order_id).maybeSingle(),
    "order",
  ) as any;
  if (!order) throw new HttpError(404, "not_found", "We couldn't find that order.");
  const role = must(
    await db.rpc("member_role_for", { p_user: user.id, p_location: order.location_id }),
    "role",
  );
  if (!role) throw new HttpError(403, "forbidden", "You don't have access to this order.");
  if (!["accepted", "preparing", "ready"].includes(order.status)) {
    throw new HttpError(409, "bad_state", "A courier can only be requested for an active order.");
  }
  const out = await dispatchOrder(db, order.id);
  if (!out.dispatched && out.reason === "failed") {
    throw new HttpError(502, "dispatch_failed", "The courier service didn't respond. Try again.");
  }
  if (!out.dispatched && out.reason === "in_house") {
    throw new HttpError(422, "in_house", "This zone uses your own drivers.");
  }
  return json(out);
}));
