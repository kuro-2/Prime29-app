// Email (Resend) and SMS (Twilio). Both are no-ops until configured.
import { env } from "./http.ts";

export const emailConfigured = () => env("RESEND_API_KEY").startsWith("re_");
export const smsConfigured = () =>
  env("TWILIO_ACCOUNT_SID").startsWith("AC") && !!env("TWILIO_AUTH_TOKEN");

export async function sendEmail(to: string, subject: string, html: string, text: string) {
  const res = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: {
      Authorization: `Bearer ${env("RESEND_API_KEY")}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      from: env("EMAIL_FROM") || "Prime29 <orders@prime29.com>",
      to: [to],
      subject,
      html,
      text,
    }),
  });
  if (!res.ok) throw new Error(`resend ${res.status}: ${(await res.text()).slice(0, 200)}`);
}

export async function sendSms(to: string, body: string) {
  const sid = env("TWILIO_ACCOUNT_SID");
  const res = await fetch(`https://api.twilio.com/2010-04-01/Accounts/${sid}/Messages.json`, {
    method: "POST",
    headers: {
      Authorization: `Basic ${btoa(`${sid}:${env("TWILIO_AUTH_TOKEN")}`)}`,
      "Content-Type": "application/x-www-form-urlencoded",
    },
    body: new URLSearchParams({ To: to, From: env("TWILIO_FROM_NUMBER"), Body: body }),
  });
  if (!res.ok) throw new Error(`twilio ${res.status}`);
}
