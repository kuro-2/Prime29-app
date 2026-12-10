// toast_menu_sync — import a store's Toast menu (Menus v3), then stock.
// Cron (every 30 min, only when Toast's metadata says it changed), the
// menus_updated webhook, or "Sync now" by a manager.
import { z } from "zod";
import { handler, HttpError, json } from "../_shared/http.ts";
import { adminClient } from "../_shared/supabase.ts";
import { toastClient, toastEnabled } from "../_shared/toast/client.ts";
import { syncMenu, syncStock } from "../_shared/toast/worker.ts";
import { isCron, liveLocations, requireLocationRole } from "../_shared/toast/auth.ts";

const schema = z.object({
  location_id: z.string().uuid().optional(),
  if_changed: z.boolean().optional(),
}).default({});

Deno.serve(handler(async (req) => {
  const db = adminClient();
  const body = schema.parse(await req.json().catch(() => ({})));
  if (!toastEnabled()) throw new HttpError(409, "toast_off", "Toast sync is off.");
  const client = toastClient(db);
  if (!isCron(req)) {
    if (!body.location_id) throw new HttpError(400, "bad_request", "location_id is required.");
    await requireLocationRole(req, db, body.location_id, "manager");
    const result = await syncMenu(db, client, body.location_id);
    const stock = await syncStock(db, client, body.location_id);
    return json({ ...result, sold_out: stock });
  }
  const results: Record<string, unknown> = {};
  for (const id of body.location_id ? [body.location_id] : await liveLocations(db)) {
    try {
      results[id] = await syncMenu(db, client, id, { ifChanged: body.if_changed });
    } catch (e) {
      results[id] = { error: (e as Error).message };
      await db.from("toast_location_links").update({
        last_error: (e as Error).message.slice(0, 500),
      })
        .eq("location_id", id);
    }
  }
  return json(results);
}));
