// Signed, short-lived quote tokens (HMAC-SHA256, base64url). The token
// carries the quote's inputs and totals so place_order can verify the guest
// saw the same price it will charge.
import { env } from "./http.ts";

const enc = new TextEncoder();
const b64url = (bytes: Uint8Array) =>
  btoa(String.fromCharCode(...bytes)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
const fromB64url = (s: string) =>
  Uint8Array.from(atob(s.replace(/-/g, "+").replace(/_/g, "/")), (c) => c.charCodeAt(0));

async function key(secret: string) {
  return await crypto.subtle.importKey(
    "raw",
    enc.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign", "verify"],
  );
}

function secret(): string {
  const s = env("QUOTE_SIGNING_SECRET") || env("SUPABASE_SERVICE_ROLE_KEY");
  if (!s) throw new Error("No signing secret configured");
  return s;
}

export async function signToken(
  payload: Record<string, unknown>,
  ttlSeconds = 300,
  nowMs = Date.now(),
  signingSecret = secret(),
) {
  const body = b64url(
    enc.encode(JSON.stringify({ ...payload, exp: Math.floor(nowMs / 1000) + ttlSeconds })),
  );
  const sig = new Uint8Array(
    await crypto.subtle.sign("HMAC", await key(signingSecret), enc.encode(body)),
  );
  return `${body}.${b64url(sig)}`;
}

export type TokenResult<T> = { ok: true; payload: T } | {
  ok: false;
  reason: "invalid" | "expired";
};

export async function verifyToken<T>(
  token: string,
  nowMs = Date.now(),
  signingSecret = secret(),
): Promise<TokenResult<T>> {
  const [body, sig] = token.split(".");
  if (!body || !sig) return { ok: false, reason: "invalid" };
  let valid = false;
  try {
    valid = await crypto.subtle.verify(
      "HMAC",
      await key(signingSecret),
      fromB64url(sig),
      enc.encode(body),
    );
  } catch {
    return { ok: false, reason: "invalid" };
  }
  if (!valid) return { ok: false, reason: "invalid" };
  const payload = JSON.parse(new TextDecoder().decode(fromB64url(body)));
  if (typeof payload.exp !== "number" || payload.exp * 1000 < nowMs) {
    return { ok: false, reason: "expired" };
  }
  return { ok: true, payload: payload as T };
}

/** Stable SHA-256 hex of a JSON value (key order independent). */
export async function hashJson(value: unknown): Promise<string> {
  const canon = (v: unknown): unknown =>
    Array.isArray(v)
      ? v.map(canon)
      : v && typeof v === "object"
      ? Object.fromEntries(Object.keys(v).sort().map((k) => [k, canon((v as any)[k])]))
      : v;
  const digest = await crypto.subtle.digest("SHA-256", enc.encode(JSON.stringify(canon(value))));
  return Array.from(new Uint8Array(digest)).map((b) => b.toString(16).padStart(2, "0")).join("");
}
