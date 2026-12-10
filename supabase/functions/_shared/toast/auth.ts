import type { SupabaseClient } from "@supabase/supabase-js";
import { env, HttpError } from "../http.ts";
import { must, requireUser } from "../supabase.ts";

/** pg_cron (x-cron-secret) or a service-role caller. */
export function isCron(req: Request) {
  const secret = env("CRON_SECRET");
  const auth = req.headers.get("Authorization")?.replace(/^Bearer\s+/i, "");
  return !!((secret && req.headers.get("x-cron-secret") === secret) ||
    (auth && auth === env("SUPABASE_SERVICE_ROLE_KEY")));
}

const RANK = { staff: 0, manager: 1, owner: 2 } as const;

/** A team member with at least [min] at the location, or a platform admin. */
export async function requireLocationRole(
  req: Request,
  db: SupabaseClient,
  locationId: string,
  min: keyof typeof RANK,
) {
  const user = await requireUser(req);
  if (user.app_metadata?.platform_admin === true) return user;
  const role = must(
    await db.rpc("member_role_for", { p_user: user.id, p_location: locationId }),
    "role",
  ) as keyof typeof RANK | null;
  if (!role || RANK[role] < RANK[min]) {
    throw new HttpError(403, "forbidden", "Only an owner can change the Toast connection.");
  }
  return user;
}

export async function liveLocations(db: SupabaseClient, statuses = ["live"]) {
  const { data, error } = await db.from("toast_location_links").select("location_id")
    .in("status", statuses);
  if (error) throw error;
  return (data ?? []).map((r: any) => r.location_id as string);
}

/** What's still missing before a store may go live. */
export function goLiveProblems(link: Record<string, unknown>, modes: string[], hasMenu: boolean) {
  const p: string[] = [];
  if (!link.alt_payment_type_guid) p.push('Map the "Prime29 App" payment type.');
  if (modes.includes("delivery") && !link.dining_option_delivery) {
    p.push("Map a delivery dining option.");
  }
  if (modes.includes("pickup") && !link.dining_option_takeout) {
    p.push("Map a takeout dining option.");
  }
  if (!link.discount_promo_guid || !link.discount_reward_guid) {
    p.push("Map the promo and reward discounts.");
  }
  if (modes.includes("delivery") && !link.service_charge_delivery_guid) {
    p.push("Map the delivery fee charge.");
  }
  if (!link.service_charge_service_guid) p.push("Map the service fee charge.");
  if (!hasMenu) p.push("Import the Toast menu first.");
  return p;
}
