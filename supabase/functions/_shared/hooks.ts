// Side effects that follow a status change but live outside SQL
// (delivery dispatch, POS sync). Phases P7 / P7.5 register theirs here.
import type { SupabaseClient } from "@supabase/supabase-js";

type Hook = (db: SupabaseClient, orderId: string, to: string) => Promise<void>;
const hooks: Hook[] = [];

export function onTransition(hook: Hook) {
  hooks.push(hook);
}

export async function afterTransition(db: SupabaseClient, orderId: string, to: string) {
  for (const hook of hooks) {
    try {
      await hook(db, orderId, to);
    } catch (e) {
      // A hook failure must never undo or hide the status change.
      console.error("transition hook failed", orderId, to, (e as Error).message);
    }
  }
}
