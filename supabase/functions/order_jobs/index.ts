// order_jobs — background worker (call every minute from a scheduler):
// processes queued refunds and sends the notifications outbox via FCM,
// Resend and Twilio. Unconfigured channels are marked 'skipped'.
import { env, json } from "../_shared/http.ts";
import { adminClient } from "../_shared/supabase.ts";
import { processRefund } from "../_shared/refund.ts";
import { fcmConfigured, sendPush } from "../_shared/fcm.ts";
import { emailConfigured, sendEmail, sendSms, smsConfigured } from "../_shared/messaging.ts";
import { type OrderContext, render, renderAccount } from "../_shared/templates.ts";

Deno.serve(async (req) => {
  const secret = env("CRON_SECRET");
  const auth = req.headers.get("Authorization")?.replace(/^Bearer\s+/i, "");
  const authorized = (secret && req.headers.get("x-cron-secret") === secret) ||
    (auth && auth === env("SUPABASE_SERVICE_ROLE_KEY"));
  if (!authorized) return new Response("unauthorized", { status: 401 });

  const db = adminClient();
  const refunds = await runRefunds(db);
  const outbox = await runOutbox(db);
  return json({ refunds, outbox });
});

async function runRefunds(db: any) {
  const { data } = await db.from("refunds").select("id").eq("status", "pending").lt("attempts", 8)
    .order("created_at").limit(20);
  let ok = 0;
  for (const r of data ?? []) if ((await processRefund(db, r.id)).ok) ok++;
  return { tried: data?.length ?? 0, ok };
}

async function orderContext(db: any, orderId: string): Promise<OrderContext | null> {
  const { data: o } = await db.from("orders").select(
    "short_code, mode, promised_at, total_cents, subtotal_cents, discount_cents, delivery_fee_cents, " +
      "service_fee_cents, other_fees_cents, tax_cents, tip_cents, address_snapshot, customer_snapshot, " +
      "restaurants(name), locations(timezone), order_items(name_snapshot, quantity, line_total_cents)",
  ).eq("id", orderId).maybeSingle();
  if (!o) return null;
  return {
    shortCode: o.short_code,
    restaurantName: o.restaurants?.name ?? "The restaurant",
    mode: o.mode,
    timezone: o.locations?.timezone ?? "America/New_York",
    promisedAt: o.promised_at,
    totalCents: o.total_cents,
    items: (o.order_items ?? []).map((i: any) => ({
      name: i.name_snapshot,
      quantity: i.quantity,
      lineTotalCents: i.line_total_cents,
    })),
    subtotalCents: o.subtotal_cents,
    discountCents: o.discount_cents,
    deliveryFeeCents: o.delivery_fee_cents,
    feesCents: o.service_fee_cents + o.other_fees_cents,
    taxCents: o.tax_cents,
    tipCents: o.tip_cents,
    address: o.address_snapshot?.line1 ?? null,
    customerName: o.customer_snapshot?.name ?? null,
  };
}

async function runOutbox(db: any) {
  const { data: rows, error } = await db.rpc("claim_outbox", { p_limit: 50 });
  if (error) throw error;
  const counts = { sent: 0, skipped: 0, failed: 0, retry: 0 };
  const contexts = new Map<string, OrderContext | null>();
  for (const row of rows ?? []) {
    try {
      const orderId = row.payload?.order_id as string | undefined;
      if (orderId && !contexts.has(orderId)) contexts.set(orderId, await orderContext(db, orderId));
      const ctx = orderId ? contexts.get(orderId) : null;
      const msg = ctx
        ? render(row.template, ctx, row.payload)
        : renderAccount(row.template, row.payload ?? {});
      const status = await deliver(db, row, msg);
      await db.from("notifications_outbox").update({
        status,
        sent_at: status === "sent" ? new Date().toISOString() : null,
        last_error: null,
      }).eq("id", row.id);
      counts[status]++;
    } catch (e) {
      const final = row.attempts >= 5;
      await db.from("notifications_outbox").update({
        status: final ? "failed" : "queued",
        last_error: (e as Error).message.slice(0, 500),
      }).eq("id", row.id);
      counts[final ? "failed" : "retry"]++;
    }
  }
  return counts;
}

async function deliver(
  db: any,
  row: any,
  msg: ReturnType<typeof render>,
): Promise<"sent" | "skipped"> {
  if (!row.user_id) return "skipped";
  if (row.channel === "push") {
    if (!msg.push) return "skipped";
    let delivered = false;
    if (fcmConfigured()) {
      const app = row.template.startsWith("merchant_") ? "merchant" : "customer";
      const { data: devices } = await db.from("devices").select("id, fcm_token")
        .eq("user_id", row.user_id).eq("app", app);
      for (const d of devices ?? []) {
        const r = await sendPush(d.fcm_token, {
          ...msg.push,
          data: { template: row.template, order_id: String(row.payload?.order_id ?? "") },
        });
        if (r === "invalid") await db.from("devices").delete().eq("id", d.id);
        else delivered = true;
      }
    }
    // Order-update SMS only with explicit transactional opt-in (TCPA).
    if (msg.sms && smsConfigured()) {
      const { data: p } = await db.from("profiles").select("phone, sms_transactional").eq(
        "id",
        row.user_id,
      )
        .maybeSingle();
      if (p?.sms_transactional && p.phone) {
        await sendSms(p.phone, `${msg.sms} Reply STOP to opt out.`);
        delivered = true;
      }
    }
    return delivered ? "sent" : "skipped";
  }
  if (row.channel === "email") {
    if (!msg.email || !emailConfigured()) return "skipped";
    // Staff invites go to an address that may not have an account yet.
    let to: string | undefined;
    if (row.user_id) {
      const { data: p } = await db.from("profiles").select("email").eq("id", row.user_id)
        .maybeSingle();
      to = p?.email;
    } else if (row.template === "staff_invite") {
      to = typeof row.payload?.to === "string" ? row.payload.to : undefined;
    }
    if (!to) return "skipped";
    await sendEmail(to, msg.email.subject, msg.email.html, msg.email.text);
    return "sent";
  }
  return "skipped";
}
