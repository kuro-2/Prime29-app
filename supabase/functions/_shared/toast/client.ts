// Toast API client: OAuth client-credentials token (cached in memory and in
// toast_tokens, refreshed 5 min early), restaurant header, retries with
// backoff on 429/5xx (honours Retry-After), secrets never logged.
// TOAST_API_HOST=mock routes every call to the in-process mock server.
import type { SupabaseClient } from "@supabase/supabase-js";
import { env } from "../http.ts";
import { TOAST_PATHS } from "./paths.ts";
import { loginResponse } from "./types.ts";
import { mockToast } from "./mock_server.ts";

export class ToastError extends Error {
  constructor(public status: number, public body: string, path: string) {
    super(`Toast ${status} on ${path}: ${body.slice(0, 300)}`);
  }
  get retryable() {
    return this.status === 429 || this.status >= 500 || this.status === 0;
  }
}

export interface ToastConfig {
  host: string;
  clientId: string;
  clientSecret: string;
  fetch?: typeof fetch;
  sleep?: (ms: number) => Promise<void>;
  maxRetries?: number;
}

/** Whether Toast is switched on and configured (else: Prime29-only flow). */
export function toastEnabled() {
  if (env("TOAST_ENABLED") !== "true") return false;
  if (env("TOAST_API_HOST") === "mock") return true;
  return !!(env("TOAST_API_HOST") && env("TOAST_CLIENT_ID") && env("TOAST_CLIENT_SECRET"));
}

export function configFromEnv(): ToastConfig {
  const host = env("TOAST_API_HOST");
  if (host === "mock") {
    return {
      host: "https://toast.mock",
      clientId: "mock-client",
      clientSecret: "mock-secret",
      fetch: mockToast.fetch,
    };
  }
  return {
    host: host.startsWith("http") ? host : `https://${host}`,
    clientId: env("TOAST_CLIENT_ID"),
    clientSecret: env("TOAST_CLIENT_SECRET"),
  };
}

const memory = new Map<string, { token: string; expiresAt: number }>();

const redact = (s: string) =>
  s.replace(/"(clientSecret|accessToken|token)"\s*:\s*"[^"]*"/g, '"$1":"[redacted]"');

export class ToastClient {
  private readonly f: typeof fetch;
  private readonly sleep: (ms: number) => Promise<void>;

  constructor(private readonly cfg: ToastConfig, private readonly db?: SupabaseClient) {
    this.f = cfg.fetch ?? fetch;
    this.sleep = cfg.sleep ?? ((ms) => new Promise((r) => setTimeout(r, ms)));
  }

  private async token(force = false): Promise<string> {
    const now = Date.now();
    const early = 5 * 60_000;
    const cached = memory.get(this.cfg.clientId);
    if (!force && cached && cached.expiresAt - early > now) return cached.token;
    if (!force && this.db) {
      const { data } = await this.db.from("toast_tokens").select("access_token, expires_at")
        .eq("client_id", this.cfg.clientId).maybeSingle();
      const row = data as { access_token: string; expires_at: string } | null;
      if (row && new Date(row.expires_at).getTime() - early > now) {
        memory.set(this.cfg.clientId, {
          token: row.access_token,
          expiresAt: new Date(row.expires_at).getTime(),
        });
        return row.access_token;
      }
    }
    const res = await this.f(`${this.cfg.host}${TOAST_PATHS.login}`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        clientId: this.cfg.clientId,
        clientSecret: this.cfg.clientSecret,
        userAccessType: "TOAST_MACHINE_CLIENT",
      }),
    });
    const text = await res.text();
    if (!res.ok) throw new ToastError(res.status, redact(text), TOAST_PATHS.login);
    const { token } = loginResponse.parse(JSON.parse(text));
    const expiresAt = now + token.expiresIn * 1000;
    memory.set(this.cfg.clientId, { token: token.accessToken, expiresAt });
    if (this.db) {
      await this.db.from("toast_tokens").upsert({
        client_id: this.cfg.clientId,
        access_token: token.accessToken,
        expires_at: new Date(expiresAt).toISOString(),
      });
    }
    return token.accessToken;
  }

  /** Token status for the health panel. */
  tokenExpiresAt(): number | null {
    return memory.get(this.cfg.clientId)?.expiresAt ?? null;
  }

  async request<T = any>(
    method: "GET" | "POST" | "PUT" | "PATCH",
    path: string,
    restaurantGuid: string | null,
    body?: unknown,
    query?: Record<string, string>,
  ): Promise<T> {
    const max = this.cfg.maxRetries ?? 3;
    const url = `${this.cfg.host}${path}${query ? `?${new URLSearchParams(query)}` : ""}`;
    let refreshed = false;
    for (let attempt = 0;; attempt++) {
      let res: Response;
      try {
        res = await this.f(url, {
          method,
          headers: {
            Authorization: `Bearer ${await this.token()}`,
            "Content-Type": "application/json",
            ...(restaurantGuid ? { "Toast-Restaurant-External-ID": restaurantGuid } : {}),
          },
          body: body === undefined ? undefined : JSON.stringify(body),
        });
      } catch (e) {
        if (attempt >= max) throw new ToastError(0, (e as Error).message, path);
        await this.sleep(500 * 2 ** attempt);
        continue;
      }
      const text = await res.text();
      if (res.ok) return (text ? JSON.parse(text) : null) as T;
      if (res.status === 401 && !refreshed) {
        refreshed = true;
        await this.token(true);
        continue;
      }
      const err = new ToastError(res.status, redact(text), path);
      if (!err.retryable || attempt >= max) {
        console.warn("toast request failed", method, path, res.status);
        throw err;
      }
      const after = Number(res.headers.get("Retry-After"));
      await this.sleep(
        Number.isFinite(after) && after > 0 ? Math.min(after, 30) * 1000 : 500 * 2 ** attempt,
      );
    }
  }

  get<T = any>(path: string, restaurantGuid: string | null, query?: Record<string, string>) {
    return this.request<T>("GET", path, restaurantGuid, undefined, query);
  }

  post<T = any>(path: string, restaurantGuid: string | null, body: unknown) {
    return this.request<T>("POST", path, restaurantGuid, body);
  }
}

export function toastClient(db?: SupabaseClient) {
  return new ToastClient(configFromEnv(), db);
}
