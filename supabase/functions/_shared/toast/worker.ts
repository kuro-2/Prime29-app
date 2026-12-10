// The pos_sync_jobs worker and the sync routines shared by the toast_*
// entry points. DB writes go through SQL functions (finish_pos_job,
// toast_apply_menu, toast_apply_stock, apply_pos_status).
import type { SupabaseClient } from "@supabase/supabase-js";
import { ToastClient, ToastError } from "./client.ts";
import { TOAST_PATHS } from "./paths.ts";
import {
  buildToastOrder,
  type GuidLookup,
  MappingError,
  normalizeMenus,
  type OrderForToast,
  type ToastLink,
  toastStatus,
  totalsMatch,
} from "./mapper.ts";
import { menusV3, order as orderSchema, stockList } from "./types.ts";

export async function loadLink(db: SupabaseClient, locationId: string) {
  const { data, error } = await db.from("toast_location_links").select("*")
    .eq("location_id", locationId).maybeSingle();
  if (error) throw error;
  return data as
    | (ToastLink & { restaurant_guid: string; status: string; location_id: string })
    | null;
}

export async function guidLookup(db: SupabaseClient, locationId: string): Promise<GuidLookup> {
  const { data, error } = await db.from("toast_entity_map")
    .select("entity, toast_guid, prime29_id, toast_group_guid")
    .eq("location_id", locationId)
    .in("entity", ["item", "modifier", "modifier_group"]);
  if (error) throw error;
  const items = new Map<string, { guid: string; groupGuid: string | null }>();
  const mods = new Map<string, string>();
  const groups = new Map<string, string>();
  for (const r of (data ?? []) as any[]) {
    if (r.entity === "item") {
      items.set(r.prime29_id, { guid: r.toast_guid, groupGuid: r.toast_group_guid });
    }
    if (r.entity === "modifier") mods.set(r.prime29_id, r.toast_guid);
    if (r.entity === "modifier_group") groups.set(r.prime29_id, r.toast_guid);
  }
  return {
    item: (id) => items.get(id),
    modifier: (id) => mods.get(id),
    modifierGroup: (id) => groups.get(id),
  };
}

export async function loadOrderForToast(
  db: SupabaseClient,
  orderId: string,
): Promise<OrderForToast> {
  const { data, error } = await db.from("orders")
    .select(
      "id, short_code, mode, scheduled_for, instructions, customer_snapshot, address_snapshot, " +
        "curbside_details, subtotal_cents, discount_cents, delivery_fee_cents, service_fee_cents, " +
        "other_fees_cents, tax_cents, tip_cents, total_cents, promotion_id, " +
        "order_items(item_id, name_snapshot, quantity, notes, modifiers, created_at), " +
        "promotion_redemptions(discount_cents), promotions(code)",
    )
    .eq("id", orderId).single();
  if (error) throw error;
  const o = data as any;
  const promo = (o.promotion_redemptions ?? []).reduce(
    (s: number, r: any) => s + r.discount_cents,
    0,
  );
  return {
    ...o,
    promo_discount_cents: promo,
    reward_discount_cents: Math.max(0, (o.discount_cents ?? 0) - promo),
    promo_code: o.promotions?.code ?? null,
    items: [...(o.order_items ?? [])].sort((a: any, b: any) =>
      a.created_at.localeCompare(b.created_at)
    ),
  };
}

/** Looks for an order we already created (duplicate prevention). */
async function findExisting(client: ToastClient, restaurantGuid: string, externalId: string) {
  const day = 86_400_000;
  const list = await client.get<any[]>(TOAST_PATHS.ordersBulk, restaurantGuid, {
    startDate: new Date(Date.now() - day).toISOString(),
    endDate: new Date(Date.now() + 60_000).toISOString(),
    pageSize: "100",
  });
  return (list ?? []).find((o) => o?.externalId === externalId) ?? null;
}

async function alertOwners(
  db: SupabaseClient,
  orderId: string,
  template: string,
  extra: Record<string, unknown>,
) {
  const { data: o } = await db.from("orders").select("restaurant_id").eq("id", orderId).single();
  const { data: owners } = await db.from("restaurant_members").select("user_id")
    .eq("restaurant_id", (o as any).restaurant_id).eq("role", "owner");
  if (!owners?.length) return;
  await db.from("notifications_outbox").insert(
    owners.map((m: any) => ({
      user_id: m.user_id,
      channel: "email",
      template,
      payload: { order_id: orderId, ...extra },
    })),
  );
}

async function createOrder(db: SupabaseClient, client: ToastClient, job: any) {
  const link = await loadLink(db, job.location_id);
  if (!link) throw new MappingError("This store isn't linked to Toast.");
  const o = await loadOrderForToast(db, job.order_id);
  const body = buildToastOrder(o, link, await guidLookup(db, job.location_id));

  let created: any;
  try {
    // A retry may follow a create that succeeded but timed out.
    created = job.attempts > 1
      ? await findExisting(client, link.restaurant_guid, body.externalId)
      : null;
    created ??= await client.post(TOAST_PATHS.orders, link.restaurant_guid, body);
  } catch (e) {
    // Toast rejects a duplicate externalId: the order is already there.
    if (e instanceof ToastError && e.status === 400 && /externalId/i.test(e.body)) {
      created = await findExisting(client, link.restaurant_guid, body.externalId);
      if (!created) throw e;
    } else {
      throw e;
    }
  }
  const parsed = orderSchema.parse(created);
  const t = totalsMatch(parsed, o.total_cents, o.tip_cents);
  if (!t.ok) {
    await alertOwners(db, o.id, "merchant_pos_totals_mismatch", {
      charged: o.total_cents,
      toast: t.toastCents,
    });
    await db.from("audit_log").insert({
      action: "pos.totals_mismatch",
      entity: "order",
      entity_id: o.id,
      after: { charged_cents: o.total_cents, toast_cents: t.toastCents },
    });
  }
  return { externalId: parsed.guid ?? null, checkGuid: parsed.checks[0]?.guid ?? null };
}

async function voidOrder(db: SupabaseClient, client: ToastClient, job: any) {
  const link = await loadLink(db, job.location_id);
  const { data } = await db.from("orders").select("toast_order_guid").eq("id", job.order_id)
    .single();
  const guid = (data as any)?.toast_order_guid;
  if (!link || !guid) return { externalId: null, checkGuid: null };
  try {
    await client.post(TOAST_PATHS.voidOrder(guid), link.restaurant_guid, {
      selections: { voidAll: true },
      payments: { voidAll: true },
    });
  } catch (e) {
    // Already voided / gone in Toast: nothing left to do.
    if (!(e instanceof ToastError && (e.status === 404 || /already.*void/i.test(e.body)))) throw e;
  }
  return { externalId: guid, checkGuid: null };
}

export interface RunResult {
  claimed: number;
  succeeded: number;
  failed: number;
  dead: number;
}

/** Claims due jobs and pushes them to Toast. */
export async function runPosJobs(
  db: SupabaseClient,
  client: ToastClient,
  limit = 20,
): Promise<RunResult> {
  const { data: jobs, error } = await db.rpc("claim_pos_jobs", { p_limit: limit });
  if (error) throw error;
  const out: RunResult = { claimed: jobs?.length ?? 0, succeeded: 0, failed: 0, dead: 0 };
  for (const job of (jobs ?? []) as any[]) {
    let ok = false;
    let ids: { externalId: string | null; checkGuid: string | null } = {
      externalId: null,
      checkGuid: null,
    };
    let message: string | null = null;
    try {
      // Orders that ended before they could be sent don't need Toast.
      if (job.kind === "create_order") {
        const { data: o } = await db.from("orders").select("status").eq("id", job.order_id)
          .single();
        if (
          ["cancelled", "cancelled_by_store", "rejected", "refunded"].includes((o as any)?.status)
        ) {
          await db.from("pos_sync_jobs").update({ status: "cancelled" }).eq("id", job.id);
          continue;
        }
        ids = await createOrder(db, client, job);
      } else if (job.kind === "void_order") {
        ids = await voidOrder(db, client, job);
      }
      ok = true;
    } catch (e) {
      message = e instanceof MappingError ? `Mapping: ${e.message}` : (e as Error).message;
      // Mapping problems won't fix themselves by retrying soon, but a menu
      // sync or mapping fix might; they follow the same backoff.
    }
    const { data: state, error: finErr } = await db.rpc("finish_pos_job", {
      p_job: job.id,
      p_ok: ok,
      p_external_id: ids.externalId,
      p_check_guid: ids.checkGuid,
      p_error: message,
    });
    if (finErr) throw finErr;
    if (state === "succeeded") out.succeeded++;
    else if (state === "dead") out.dead++;
    else out.failed++;
  }
  return out;
}

// ---------------------------------------------------------------- menus

export async function syncMenu(
  db: SupabaseClient,
  client: ToastClient,
  locationId: string,
  opts: { ifChanged?: boolean } = {},
) {
  const link = await loadLink(db, locationId);
  if (!link) throw new MappingError("This store isn't linked to Toast.");
  if (opts.ifChanged) {
    const meta = await client.get<{ lastUpdated?: string }>(
      TOAST_PATHS.menusMetadata,
      link.restaurant_guid,
    );
    if (meta?.lastUpdated && meta.lastUpdated === (link as any).menu_last_modified) {
      return { skipped: true };
    }
  }
  const raw = menusV3.parse(await client.get(TOAST_PATHS.menus, link.restaurant_guid));
  const { data, error } = await db.rpc("toast_apply_menu", {
    p_location: locationId,
    p_menu: normalizeMenus(raw),
  });
  if (error) throw error;
  await db.from("toast_location_links").update({ menu_last_modified: raw.lastUpdated ?? null })
    .eq("location_id", locationId);
  return data as { added: number; updated: number; removed: number };
}

export async function syncStock(db: SupabaseClient, client: ToastClient, locationId: string) {
  const link = await loadLink(db, locationId);
  if (!link) return 0;
  const list = stockList.parse(await client.get(TOAST_PATHS.inventory, link.restaurant_guid) ?? []);
  const { data, error } = await db.rpc("toast_apply_stock", {
    p_location: locationId,
    p_entries: list,
    p_full: true,
  });
  if (error) throw error;
  return data as number;
}

// --------------------------------------------------------------- status

/** Applies a Toast order's state to ours (kitchen runs on Toast). */
export async function applyToastOrder(db: SupabaseClient, toastOrder: unknown) {
  const o = orderSchema.parse(toastOrder);
  if (!o.guid) return null;
  const { data } = await db.from("orders")
    .select("id, location_id, locations(kitchen_source)")
    .eq("toast_order_guid", o.guid).maybeSingle();
  const row = data as any;
  if (!row) return null;
  const to = toastStatus(o);
  if (!to) return null;
  // Voids always apply; kitchen progress only when the kitchen runs on Toast.
  if (to !== "voided" && row.locations?.kitchen_source !== "toast") return null;
  const { data: status, error } = await db.rpc("apply_pos_status", { p_order: row.id, p_to: to });
  if (error) throw error;
  return status as string;
}

/** Polling fallback: refresh active Toast orders (kitchen on Toast). */
export async function pollActiveOrders(db: SupabaseClient, client: ToastClient) {
  const { data } = await db.from("orders")
    .select(
      "id, toast_order_guid, locations!inner(kitchen_source, toast_location_links(restaurant_guid))",
    )
    .not("toast_order_guid", "is", null)
    .in("status", ["placed", "accepted", "preparing", "ready", "out_for_delivery"])
    .eq("locations.kitchen_source", "toast")
    .limit(100);
  let changed = 0;
  for (const r of (data ?? []) as any[]) {
    const links = r.locations?.toast_location_links;
    const guid = Array.isArray(links) ? links[0]?.restaurant_guid : links?.restaurant_guid;
    if (!guid) continue;
    try {
      const o = await client.get(TOAST_PATHS.order(r.toast_order_guid), guid);
      if (await applyToastOrder(db, o)) changed++;
    } catch (e) {
      console.warn("toast poll", r.id, (e as Error).message);
    }
  }
  return changed;
}

/** Right after payment: push this order's Toast job now instead of
 * waiting for the 30 s cron. Never throws — the outbox retries anyway. */
export async function pushNowIfToast(db: SupabaseClient, orderId: string) {
  const { toastEnabled, toastClient } = await import("./client.ts");
  if (!toastEnabled()) return;
  try {
    const { data } = await db.from("pos_sync_jobs").select("id").eq("order_id", orderId)
      .eq("status", "pending").limit(1);
    if (data?.length) await runPosJobs(db, toastClient(db), 5);
  } catch (e) {
    console.warn("toast push after payment", orderId, (e as Error).message);
  }
}
