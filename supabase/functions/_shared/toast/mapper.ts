// Pure builders between Prime29 rows and Toast objects (unit-tested).
// Toast money is decimal dollars; ours is integer cents.
import type { MenusV3, ToastOrderRead } from "./types.ts";

export const dollars = (cents: number) => Math.round(cents) / 100;
export const cents = (d: number | null | undefined) => Math.round((d ?? 0) * 100);

export interface ToastLink {
  dining_option_delivery: string | null;
  dining_option_takeout: string | null;
  dining_option_curbside: string | null;
  revenue_center_guid: string | null;
  alt_payment_type_guid: string | null;
  discount_promo_guid: string | null;
  discount_reward_guid: string | null;
  service_charge_delivery_guid: string | null;
  service_charge_service_guid: string | null;
  service_charge_other_guid: string | null;
}

/** Toast GUIDs for our ids (from toast_entity_map, for this location). */
export interface GuidLookup {
  item(id: string): { guid: string; groupGuid: string | null } | undefined;
  modifier(id: string): string | undefined;
  modifierGroup(id: string): string | undefined;
}

export interface OrderForToast {
  id: string;
  short_code: string;
  mode: "delivery" | "pickup" | "curbside";
  scheduled_for: string | null;
  instructions: string | null;
  customer_snapshot: { name?: string; phone?: string; email?: string } | null;
  address_snapshot: Record<string, any> | null;
  curbside_details: Record<string, any> | null;
  subtotal_cents: number;
  delivery_fee_cents: number;
  service_fee_cents: number;
  other_fees_cents: number;
  tax_cents: number;
  tip_cents: number;
  total_cents: number;
  promo_discount_cents: number;
  reward_discount_cents: number;
  promo_code?: string | null;
  items: {
    item_id: string;
    name_snapshot: string;
    quantity: number;
    notes: string | null;
    modifiers: {
      modifier_id?: string;
      group_id?: string;
      name: string;
      placement?: string | null;
    }[];
  }[];
}

export class MappingError extends Error {}

function splitName(full: string | undefined) {
  const parts = (full ?? "Guest").trim().split(/\s+/);
  return { firstName: parts[0] || "Guest", lastName: parts.slice(1).join(" ") || "." };
}

const placementText = (p: string | null | undefined) =>
  p === "left" ? "left half" : p === "right" ? "right half" : null;

/** The Toast order for POST /orders (also used for /prices). */
export function buildToastOrder(o: OrderForToast, link: ToastLink, guids: GuidLookup) {
  const dining = o.mode === "delivery"
    ? link.dining_option_delivery
    : o.mode === "curbside"
    ? link.dining_option_curbside ?? link.dining_option_takeout
    : link.dining_option_takeout;
  if (!dining) throw new MappingError(`No Toast dining option mapped for ${o.mode}.`);

  const selections = o.items.map((line, i) => {
    const item = guids.item(line.item_id);
    if (!item) {
      throw new MappingError(
        `"${line.name_snapshot}" isn't linked to a Toast item. Sync the menu.`,
      );
    }
    const requests: string[] = [];
    const modifiers: Record<string, unknown>[] = [];
    for (const m of line.modifiers) {
      const mGuid = m.modifier_id ? guids.modifier(m.modifier_id) : undefined;
      const gGuid = m.group_id ? guids.modifierGroup(m.group_id) : undefined;
      if (!mGuid || !gGuid) {
        // Unmapped option: still reaches the kitchen as text.
        requests.push(m.name);
        continue;
      }
      modifiers.push({
        entityType: "MenuItemSelection",
        item: { guid: mGuid, entityType: "MenuItem" },
        optionGroup: { guid: gGuid, entityType: "MenuOptionGroup" },
        quantity: line.quantity,
      });
      const half = placementText(m.placement);
      if (half) requests.push(`${m.name}: ${half}`);
    }
    if (line.notes?.trim()) requests.push(line.notes.trim());
    if (requests.length) {
      modifiers.push({
        selectionType: "SPECIAL_REQUEST",
        displayName: requests.join("; ").slice(0, 1000),
        quantity: line.quantity,
      });
    }
    return {
      entityType: "MenuItemSelection",
      externalId: `prime29-${o.id}-${i}`,
      item: { guid: item.guid, entityType: "MenuItem" },
      ...(item.groupGuid ? { itemGroup: { guid: item.groupGuid, entityType: "MenuGroup" } } : {}),
      quantity: line.quantity,
      modifiers,
    };
  });

  const discounts: Record<string, unknown>[] = [];
  if (o.promo_discount_cents > 0) {
    if (!link.discount_promo_guid) {
      throw new MappingError("No Toast discount mapped for promotions.");
    }
    discounts.push({
      discount: { guid: link.discount_promo_guid, entityType: "Discount" },
      discountAmount: dollars(o.promo_discount_cents),
      name: o.promo_code ? `Prime29 promo ${o.promo_code}` : "Prime29 promo",
    });
  }
  if (o.reward_discount_cents > 0) {
    if (!link.discount_reward_guid) throw new MappingError("No Toast discount mapped for rewards.");
    discounts.push({
      discount: { guid: link.discount_reward_guid, entityType: "Discount" },
      discountAmount: dollars(o.reward_discount_cents),
      name: "Prime29 reward",
    });
  }

  const charges: Record<string, unknown>[] = [];
  const charge = (amount: number, guid: string | null, what: string) => {
    if (amount <= 0) return;
    if (!guid) throw new MappingError(`No Toast service charge mapped for the ${what}.`);
    charges.push({
      serviceCharge: { guid, entityType: "ServiceCharge" },
      chargeAmount: dollars(amount),
    });
  };
  charge(o.delivery_fee_cents, link.service_charge_delivery_guid, "delivery fee");
  charge(o.service_fee_cents, link.service_charge_service_guid, "service fee");
  charge(
    o.other_fees_cents,
    link.service_charge_other_guid ?? link.service_charge_service_guid,
    "other fees",
  );

  if (!link.alt_payment_type_guid) throw new MappingError('No "Prime29 App" payment type mapped.');
  const c = o.customer_snapshot ?? {};
  const name = splitName(c.name);
  // Order-level notes reach the kitchen as a special request on the first
  // item (Toast has no confirmed order-note field; tabName carries the code).
  const notes: string[] = [];
  if (o.mode === "curbside" && o.curbside_details) {
    const v = o.curbside_details;
    notes.push(
      `Curbside: ${[v.color, v.make, v.model].filter(Boolean).join(" ")}${
        v.spot ? `, spot ${v.spot}` : ""
      }`,
    );
  }
  if (o.instructions?.trim()) notes.push(o.instructions.trim());

  const a = o.address_snapshot ?? {};
  const deliveryInfo = o.mode === "delivery"
    ? {
      address1: a.line1,
      ...(a.line2 ? { address2: a.line2 } : {}),
      city: a.city,
      state: a.state,
      zipCode: a.zip,
      ...(typeof a.lat === "number" ? { latitude: a.lat, longitude: a.lng } : {}),
      notes: [a.dropoff_type, a.instructions].filter(Boolean).join(". ").slice(0, 500) || undefined,
    }
    : undefined;
  if (
    deliveryInfo &&
    (!deliveryInfo.address1 || !deliveryInfo.city || !deliveryInfo.state || !deliveryInfo.zipCode)
  ) {
    throw new MappingError("Delivery address is incomplete.");
  }

  if (notes.length && selections.length) {
    selections[0].modifiers.push({
      selectionType: "SPECIAL_REQUEST",
      displayName: `ORDER NOTE: ${notes.join(" · ")}`.slice(0, 1000),
      quantity: selections[0].quantity,
    });
  }

  return {
    entityType: "Order",
    externalId: `prime29-${o.id}`,
    diningOption: { guid: dining, entityType: "DiningOption" },
    ...(link.revenue_center_guid
      ? { revenueCenter: { guid: link.revenue_center_guid, entityType: "RevenueCenter" } }
      : {}),
    ...(o.scheduled_for ? { promisedDate: new Date(o.scheduled_for).toISOString() } : {}),
    ...(deliveryInfo ? { deliveryInfo } : {}),
    checks: [{
      entityType: "Check",
      externalId: `prime29-${o.id}-check`,
      tabName: `Prime29 – ${name.firstName} ${name.lastName === "." ? "" : name.lastName[0] + "."}`
        .trim() +
        ` #${o.short_code}`,
      customer: {
        firstName: name.firstName,
        lastName: name.lastName,
        ...(c.phone ? { phone: c.phone.replace(/^\+1/, "").replace(/\D/g, "") } : {}),
        ...(c.email ? { email: c.email } : {}),
      },
      selections,
      ...(discounts.length ? { appliedDiscounts: discounts } : {}),
      ...(charges.length ? { appliedServiceCharges: charges } : {}),
      payments: [{
        type: "OTHER",
        otherPayment: { guid: link.alt_payment_type_guid, entityType: "AlternatePaymentType" },
        amount: dollars(o.total_cents - o.tip_cents),
        tipAmount: dollars(o.tip_cents),
      }],
    }],
  };
}

/** Toast check total (+ our tip) vs what we charged; > 1¢ is a mismatch. */
export function totalsMatch(toast: ToastOrderRead, chargedCents: number, tipCents: number) {
  const total = toast.checks.reduce((s, c) => s + cents(c.totalAmount), 0);
  const toastCents = total + tipCents;
  return { ok: Math.abs(toastCents - chargedCents) <= 1, toastCents };
}

// ------------------------------------------------------------------ menus

/** Menus v3 → the shape toast_apply_menu() takes. Nested groups flatten
 * into categories named "Parent · Child". */
export function normalizeMenus(m: MenusV3) {
  const groupRefs = m.modifierGroupReferences ?? {};
  const optionRefs = m.modifierOptionReferences ?? {};
  const usedGroups = new Set<string>();
  const menus = m.menus.map((menu) => {
    const groups: { guid: string; name: string; items: unknown[] }[] = [];
    const walk = (g: any, prefix: string) => {
      const name = prefix ? `${prefix} · ${g.name}` : g.name;
      const items = (g.menuItems ?? []).map((i: any) => {
        const modifierGroups = (i.modifierGroupReferences ?? [])
          .map((r: number) => groupRefs[String(r)]?.guid)
          .filter(Boolean) as string[];
        modifierGroups.forEach((x) => usedGroups.add(x));
        return {
          guid: i.guid,
          name: i.name,
          description: i.description ?? null,
          price_cents: cents(i.price),
          calories: i.calories ?? null,
          multi_location_id: i.multiLocationId == null ? null : String(i.multiLocationId),
          modifier_groups: modifierGroups,
        };
      });
      if (items.length) groups.push({ guid: g.guid, name, items });
      for (const child of g.menuGroups ?? []) walk(child, name);
    };
    for (const g of menu.menuGroups) walk(g, "");
    return { guid: menu.guid, name: menu.name, groups };
  });
  const modifier_groups = Object.values(groupRefs)
    .filter((g) => usedGroups.has(g.guid))
    .map((g) => ({
      guid: g.guid,
      name: g.name,
      min: g.minSelections ?? 0,
      max: g.maxSelections ?? null,
      options: g.modifierOptionReferences
        .map((r) => optionRefs[String(r)])
        .filter(Boolean)
        .map((o) => ({
          guid: o!.guid,
          name: o!.name,
          price_cents: cents(o!.price),
          multi_location_id: o!.multiLocationId == null ? null : String(o!.multiLocationId),
        })),
    }));
  return { menus, modifier_groups };
}

// ----------------------------------------------------------------- status

export type PosStatus = "preparing" | "ready" | "picked_up" | "delivered" | "voided";

/**
 * Toast order → the Prime29 status it implies (null = nothing new).
 * Our orders are prepaid with an OTHER payment, so Toast may close the
 * check at creation: closedDate/paidDate are NOT treated as "picked up".
 * Pickup completion stays with Prime29 (board or auto-complete).
 */
export function toastStatus(o: ToastOrderRead): PosStatus | null {
  if (o.voided) return "voided";
  const state = o.deliveryInfo?.deliveryState;
  if (state === "DELIVERED") return "delivered";
  if (state === "PICKED_UP" || state === "IN_PROGRESS") return "picked_up";
  const sels = o.checks.filter((c) => !c.voided).flatMap((c) => c.selections)
    .filter((s) => !s.voided);
  if (sels.length === 0) return null;
  const statuses = sels.map((s) => s.fulfillmentStatus ?? "NEW");
  if (statuses.every((s) => s === "READY")) return "ready";
  if (statuses.some((s) => s === "SENT" || s === "READY")) return "preparing";
  return null;
}

// -------------------------------------------------------------- webhooks

const b64 = (bytes: ArrayBuffer) => btoa(String.fromCharCode(...new Uint8Array(bytes)));

async function hmac(secret: string, data: string) {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  return b64(await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(data)));
}

function same(a: string, b: string) {
  if (a.length !== b.length) return false;
  let d = 0;
  for (let i = 0; i < a.length; i++) d |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return d === 0;
}

/**
 * Toast-Signature: base64 HMAC-SHA256 with the subscription secret over the
 * raw body + timestamp. The docs' sample doesn't pin which timestamp, so we
 * accept body+envelope timestamp, body+header timestamp, or the body alone;
 * every variant still requires the secret.
 */
export async function verifyToastSignature(
  raw: string,
  signature: string | null,
  secret: string,
  headerTimestamp?: string | null,
) {
  if (!signature || !secret) return false;
  let bodyTs: string | undefined;
  try {
    bodyTs = JSON.parse(raw)?.timestamp;
  } catch {
    return false;
  }
  const candidates = [
    raw,
    ...(bodyTs ? [raw + bodyTs] : []),
    ...(headerTimestamp ? [raw + headerTimestamp] : []),
  ];
  for (const c of candidates) {
    if (same(await hmac(secret, c), signature.trim())) return true;
  }
  return false;
}

export const signForTest = hmac;
