import Stripe from "stripe";
import { env } from "./http.ts";

let client: Stripe | null = null;

/** True when a Stripe secret key is configured (Edge Function secret). */
export const stripeConfigured = () => env("STRIPE_SECRET_KEY").startsWith("sk_");

export function stripe(): Stripe {
  client ??= new Stripe(env("STRIPE_SECRET_KEY"), {
    httpClient: Stripe.createFetchHttpClient(),
  });
  return client;
}

export const cryptoProvider = Stripe.createSubtleCryptoProvider();
export type { Stripe };
