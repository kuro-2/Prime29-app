// delete_account — "Delete my account" (App Store 5.1.1(v), CCPA).
// Orders stay for the restaurant's records with personal details removed;
// everything else tied to the user is deleted with the auth user.
import { z } from "zod";
import { env, handler, HttpError, json, parseBody } from "../_shared/http.ts";
import { adminClient, must, requireUser } from "../_shared/supabase.ts";
import { stripe } from "../_shared/stripe.ts";

const schema = z.object({ confirm: z.literal("DELETE") });

export const blockerMessages: Record<string, string> = {
  active_order: "You have an order in progress. You can delete your account once it's done.",
  sole_owner:
    "You're the only owner of a restaurant. Make someone else an owner first, or contact us.",
};

Deno.serve(handler(async (req) => {
  await parseBody(req, schema);
  const user = await requireUser(req);
  const db = adminClient();

  const blockers = must(
    await db.rpc("account_deletion_blockers", { p_user: user.id }),
    "blockers",
  ) as string[];
  if (blockers.length > 0) {
    throw new HttpError(
      409,
      blockers[0],
      blockerMessages[blockers[0]] ?? "We can't delete this yet.",
    );
  }

  const profile = must(
    await db.from("profiles").select("stripe_customer_id").eq("id", user.id).maybeSingle(),
    "profile",
  ) as { stripe_customer_id?: string | null } | null;

  must(await db.rpc("anonymize_user_orders", { p_user: user.id }), "anonymize");

  // Saved cards live in Stripe: remove the customer too.
  if (profile?.stripe_customer_id && env("STRIPE_SECRET_KEY")) {
    try {
      await stripe().customers.del(profile.stripe_customer_id);
    } catch (e) {
      console.error("stripe customer delete failed", (e as Error).message);
    }
  }

  const { error } = await db.auth.admin.deleteUser(user.id);
  if (error) {
    throw new HttpError(500, "delete_failed", "We couldn't delete your account. Please try again.");
  }
  return json({ status: "deleted" });
}));
