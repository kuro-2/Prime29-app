// toast_order_push — the pos_sync_jobs worker (pg_cron every 30 s, and
// invoked right after payment). Also polls active orders for kitchen
// status when a store's kitchen runs on Toast. Managers may run it
// ("Retry now") for their location.
import { z } from "zod";
import { handler, HttpError, json } from "../_shared/http.ts";
import { adminClient } from "../_shared/supabase.ts";
import { toastClient, toastEnabled } from "../_shared/toast/client.ts";
import { pollActiveOrders, runPosJobs } from "../_shared/toast/worker.ts";
import { isCron, requireLocationRole } from "../_shared/toast/auth.ts";

const schema = z.object({ location_id: z.string().uuid().optional() }).default({});

Deno.serve(handler(async (req) => {
  const db = adminClient();
  if (!isCron(req)) {
    const body = schema.parse(await req.json().catch(() => ({})));
    if (!body.location_id) throw new HttpError(400, "bad_request", "location_id is required.");
    await requireLocationRole(req, db, body.location_id, "manager");
  }
  if (!toastEnabled()) return json({ enabled: false });
  const client = toastClient(db);
  const jobs = await runPosJobs(db, client);
  const polled = await pollActiveOrders(db, client);
  return json({ enabled: true, jobs, polled });
}));
