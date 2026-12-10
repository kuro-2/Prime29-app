// quote_order — the price authority for a cart (ARCHITECTURE.md §5–6).
// Returns the quote plus a signed 5-minute quote_token when nothing blocks it.
import { handler, json, parseBody } from "../_shared/http.ts";
import { adminClient, optionalUser } from "../_shared/supabase.ts";
import { buildQuote, quoteInputSchema } from "../_shared/quote.ts";
import { hashJson, signToken } from "../_shared/token.ts";

export const QUOTE_TTL_SECONDS = 300;

Deno.serve(handler(async (req) => {
  const input = await parseBody(req, quoteInputSchema);
  const user = await optionalUser(req);
  const { quote } = await buildQuote(adminClient(), input, user?.id ?? null);
  const token = quote.blockers.length === 0
    ? await signToken(
      { h: await hashJson(input), uid: user?.id ?? null, total: quote.total_cents },
      QUOTE_TTL_SECONDS,
    )
    : null;
  return json({
    quote,
    quote_token: token,
    expires_at: token ? new Date(Date.now() + QUOTE_TTL_SECONDS * 1000).toISOString() : null,
  });
}));
