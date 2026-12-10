// toast_stock_sync — Toast stock → sold-out items/options (cron every
// 5 min as the webhook fallback, or a manager).
import { z } from "zod";
import { handler, HttpError, json } from "../_shared/http.ts";
import { adminClient } from "../_shared/supabase.ts";
import { toastClient, toastEnabled } from "../_shared/toast/client.ts";
import { syncStock } from "../_shared/toast/worker.ts";
import { isCron, liveLocations, requireLocationRole } from "../_shared/toast/auth.ts";

const schema = z.object({ location_id: z.string().uuid().optional() }).default({});

Deno.serve(handler(async (req) => {
  const db = adminClient();
  const body = schema.parse(await req.json().catch(() => ({})));
  if (!toastEnabled()) return json({ enabled: false });
  if (!isCron(req)) {
    if (!body.location_id) throw new HttpError(400, "bad_request", "location_id is required.");
    await requireLocationRole(req, db, body.location_id, "manager");
  }
  const client = toastClient(db);
  const results: Record<string, unknown> = {};
  for (const id of body.location_id ? [body.location_id] : await liveLocations(db)) {
    try {
      results[id] = await syncStock(db, client, id);
    } catch (e) {
      results[id] = { error: (e as Error).message };
    }
  }
  return json(results);
}));
