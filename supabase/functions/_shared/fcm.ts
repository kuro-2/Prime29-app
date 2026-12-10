// Firebase Cloud Messaging HTTP v1 with a service-account JWT (WebCrypto).
import { env } from "./http.ts";

interface ServiceAccount {
  client_email: string;
  private_key: string;
  project_id: string;
}

let cached: { token: string; exp: number } | null = null;

export const fcmConfigured = () => env("FCM_SERVICE_ACCOUNT").includes("private_key");

function account(): ServiceAccount {
  return JSON.parse(env("FCM_SERVICE_ACCOUNT"));
}

const b64url = (data: Uint8Array | string) => {
  const bytes = typeof data === "string" ? new TextEncoder().encode(data) : data;
  return btoa(String.fromCharCode(...bytes)).replace(/\+/g, "-").replace(/\//g, "_").replace(
    /=+$/,
    "",
  );
};

async function accessToken(): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cached && cached.exp > now + 60) return cached.token;
  const sa = account();
  const header = b64url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claims = b64url(JSON.stringify({
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  }));
  const pem = sa.private_key.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    "pkcs8",
    der,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = new Uint8Array(
    await crypto.subtle.sign(
      "RSASSA-PKCS1-v1_5",
      key,
      new TextEncoder().encode(`${header}.${claims}`),
    ),
  );
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${header}.${claims}.${b64url(sig)}`,
    }),
  });
  if (!res.ok) throw new Error(`fcm auth ${res.status}`);
  const json = await res.json();
  cached = { token: json.access_token, exp: now + (json.expires_in ?? 3600) };
  return cached.token;
}

export interface PushMessage {
  title: string;
  body: string;
  data?: Record<string, string>;
  /** Merchant new-order alerts use a long sound / time-sensitive level. */
  urgent?: boolean;
}

/** Sends to one device; returns 'invalid' when the token should be dropped. */
export async function sendPush(token: string, msg: PushMessage): Promise<"sent" | "invalid"> {
  const sa = account();
  const res = await fetch(`https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`, {
    method: "POST",
    headers: { Authorization: `Bearer ${await accessToken()}`, "Content-Type": "application/json" },
    body: JSON.stringify({
      message: {
        token,
        notification: { title: msg.title, body: msg.body },
        data: msg.data ?? {},
        android: {
          priority: "high",
          notification: { channel_id: msg.urgent ? "new_orders" : "order_updates" },
        },
        apns: {
          headers: { "apns-priority": "10" },
          payload: {
            aps: {
              sound: msg.urgent ? "new_order.caf" : "default",
              "interruption-level": msg.urgent ? "time-sensitive" : "active",
            },
          },
        },
      },
    }),
  });
  if (res.ok) return "sent";
  const text = await res.text();
  if (res.status === 404 || text.includes("UNREGISTERED") || text.includes("INVALID_ARGUMENT")) {
    return "invalid";
  }
  throw new Error(`fcm ${res.status}: ${text.slice(0, 200)}`);
}
