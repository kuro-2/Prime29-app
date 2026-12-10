// Stores with "Accept orders automatically" (PRD §5.5): ASAP orders are
// accepted with the default prep time as soon as payment clears, then the
// usual after-transition hooks run (courier dispatch, POS). Scheduled
// orders stay for staff, who accept them closer to the time.
import type { SupabaseClient } from "@supabase/supabase-js";
import { afterTransition } from "./hooks.ts";

export async function autoAcceptIfEnabled(db: SupabaseClient, orderId: string) {
  const { data } = await db.from("orders")
    .select(
      "status, scheduled_for, locations(auto_accept, default_prep_minutes, busy_extra_minutes)",
    )
    .eq("id", orderId).maybeSingle();
  const o = data as Record<string, any> | null;
  if (!o || o.status !== "placed" || o.scheduled_for || !o.locations?.auto_accept) return false;
  const prep = (o.locations.default_prep_minutes ?? 20) + (o.locations.busy_extra_minutes ?? 0);
  const { error } = await db.rpc("transition_order", {
    p_order: orderId,
    p_to: "accepted",
    p_role: "system",
    p_note: "Accepted automatically",
    p_prep_minutes: prep,
  });
  if (error) {
    // Leave it on the board for staff; the chime still rings.
    console.error("auto-accept failed", orderId, error.message);
    return false;
  }
  await afterTransition(db, orderId, "accepted");
  return true;
}
