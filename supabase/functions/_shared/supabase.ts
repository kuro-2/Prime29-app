import { createClient, type SupabaseClient, type User } from "@supabase/supabase-js";
import { env, HttpError } from "./http.ts";

let admin: SupabaseClient | null = null;

/** Service-role client (bypasses RLS) — only for server-side checks/writes. */
export function adminClient(): SupabaseClient {
  admin ??= createClient(env("SUPABASE_URL"), env("SUPABASE_SERVICE_ROLE_KEY"), {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  return admin;
}

/** The signed-in user from the Authorization header, or null for guests. */
export async function optionalUser(req: Request): Promise<User | null> {
  const header = req.headers.get("Authorization") ?? "";
  const token = header.replace(/^Bearer\s+/i, "");
  if (!token || token.split(".").length !== 3) return null;
  const { data, error } = await adminClient().auth.getUser(token);
  if (error || !data.user || data.user.is_anonymous) return null;
  return data.user;
}

export async function requireUser(req: Request): Promise<User> {
  const user = await optionalUser(req);
  if (!user) throw new HttpError(401, "auth_required", "Please sign in to continue.");
  return user;
}

/** Platform staff: `app_metadata.platform_admin` is only settable with the service key. */
export function isPlatformAdmin(user: User): boolean {
  return (user.app_metadata as Record<string, unknown> | undefined)?.platform_admin === true;
}

/** Throws a 500 HttpError when a query failed. */
export function must<T>(
  res: { data: T | null; error: { message: string } | null },
  what: string,
): T {
  if (res.error) {
    console.error(what, res.error.message);
    throw new HttpError(500, "db", "Something went wrong on our side. Please try again.");
  }
  return res.data as T;
}
