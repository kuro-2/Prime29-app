// stripe_connect_onboarding — owners link their restaurant to Stripe Express
// (payouts), or open the Express dashboard once onboarded.
import { z } from "zod";
import { env, handler, HttpError, json, parseBody } from "../_shared/http.ts";
import { adminClient, must, requireUser } from "../_shared/supabase.ts";
import { stripe, stripeConfigured } from "../_shared/stripe.ts";

const schema = z.object({
  restaurant_id: z.string().uuid(),
  action: z.enum(["onboard", "dashboard", "refresh_status", "payouts"]).default("onboard"),
});

Deno.serve(handler(async (req) => {
  const body = await parseBody(req, schema);
  const user = await requireUser(req);
  const db = adminClient();
  const owner = must(
    await db.from("restaurant_members").select("role").eq("restaurant_id", body.restaurant_id)
      .eq("user_id", user.id).eq("active", true).eq("role", "owner").maybeSingle(),
    "member",
  );
  if (!owner) throw new HttpError(403, "forbidden", "Only the owner can set up payouts.");
  if (!stripeConfigured()) {
    throw new HttpError(
      503,
      "payments_off",
      "Payments aren't set up yet. Add the Stripe keys first.",
    );
  }
  const r = must(
    await db.from("restaurants").select("id, name, stripe_account_id").eq("id", body.restaurant_id)
      .single(),
    "restaurant",
  ) as any;

  if (body.action === "payouts") {
    if (!r.stripe_account_id) return json({ payouts: [] });
    const list = await stripe().payouts.list({ limit: 20 }, { stripeAccount: r.stripe_account_id });
    return json({
      payouts: list.data.map((p: any) => ({
        id: p.id,
        amount_cents: p.amount,
        status: p.status,
        arrival_date: new Date(p.arrival_date * 1000).toISOString(),
        created: new Date(p.created * 1000).toISOString(),
      })),
    });
  }

  let accountId: string = r.stripe_account_id;
  if (!accountId) {
    const acct = await stripe().accounts.create({
      type: "express",
      country: "US",
      email: user.email ?? undefined,
      capabilities: { card_payments: { requested: true }, transfers: { requested: true } },
      business_profile: { name: r.name, mcc: "5812" }, // eating places & restaurants
      metadata: { restaurant_id: r.id },
    }, { idempotencyKey: `acct_${r.id}` });
    accountId = acct.id;
    must(
      await db.from("restaurants").update({ stripe_account_id: accountId }).eq("id", r.id),
      "save",
    );
  }

  if (body.action === "refresh_status" || body.action === "dashboard") {
    const acct = await stripe().accounts.retrieve(accountId);
    must(
      await db.from("restaurants").update({
        stripe_charges_enabled: acct.charges_enabled,
        stripe_payouts_enabled: acct.payouts_enabled,
        stripe_details_submitted: acct.details_submitted,
      }).eq("id", r.id),
      "status",
    );
    if (body.action === "refresh_status") {
      return json({ charges_enabled: acct.charges_enabled, payouts_enabled: acct.payouts_enabled });
    }
    if (acct.details_submitted) {
      const link = await stripe().accounts.createLoginLink(accountId);
      return json({ url: link.url });
    }
  }

  const site = env("PUBLIC_SITE_URL") || "https://app.prime29.com";
  const link = await stripe().accountLinks.create({
    account: accountId,
    type: "account_onboarding",
    refresh_url: `${site}/settings/payments?refresh=1`,
    return_url: `${site}/settings/payments?done=1`,
  });
  return json({ url: link.url });
}));
