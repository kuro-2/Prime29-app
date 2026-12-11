// Copy for every notification (DESIGN.md → Voice: warm, short, specific).
// Pure: the caller loads the order context.

export interface OrderContext {
  shortCode: string;
  restaurantName: string;
  mode: "delivery" | "pickup" | "curbside";
  timezone: string;
  promisedAt: string | null;
  totalCents: number;
  items: { name: string; quantity: number; lineTotalCents: number }[];
  subtotalCents: number;
  discountCents: number;
  deliveryFeeCents: number;
  feesCents: number;
  taxCents: number;
  tipCents: number;
  address: string | null;
  customerName?: string | null;
}

export interface Rendered {
  push?: { title: string; body: string; urgent?: boolean };
  email?: { subject: string; html: string; text: string };
  sms?: string;
}

export const usd = (c: number) => `$${(c / 100).toFixed(2)}`;

export function time12(iso: string | null, tz: string): string {
  if (!iso) return "";
  return new Intl.DateTimeFormat("en-US", { timeZone: tz, hour: "numeric", minute: "2-digit" })
    .format(new Date(iso));
}

const esc = (s: string) =>
  s.replace(
    /[&<>"']/g,
    (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]!,
  );

function receipt(o: OrderContext, heading: string): { html: string; text: string } {
  const rows: [string, string][] = [
    ...o.items.map((i): [string, string] => [`${i.quantity}× ${i.name}`, usd(i.lineTotalCents)]),
    ["Subtotal", usd(o.subtotalCents)],
    ...(o.discountCents > 0 ? [["Discounts", `−${usd(o.discountCents)}`] as [string, string]] : []),
    ...(o.mode === "delivery"
      ? [["Delivery fee", usd(o.deliveryFeeCents)] as [string, string]]
      : []),
    ...(o.feesCents > 0 ? [["Fees", usd(o.feesCents)] as [string, string]] : []),
    ["Tax", usd(o.taxCents)],
    ...(o.tipCents > 0 ? [["Tip", usd(o.tipCents)] as [string, string]] : []),
    ["Total", usd(o.totalCents)],
  ];
  const html =
    `<!doctype html><html><body style="font-family:-apple-system,Segoe UI,Roboto,sans-serif;color:#1d1a16;background:#faf7f2;padding:24px">
<div style="max-width:480px;margin:auto;background:#fff;border-radius:14px;padding:24px">
<h1 style="font-size:22px;margin:0 0 4px">${esc(heading)}</h1>
<p style="margin:0 0 16px;color:#6b645b">${
      esc(o.restaurantName)
    } · Order <span style="font-family:monospace">#${esc(o.shortCode)}</span></p>
<table style="width:100%;border-collapse:collapse;font-size:15px">
${
      rows.map(([l, a], i) =>
        `<tr${
          i === rows.length - 1 ? ' style="font-weight:700;border-top:1px solid #e8e2d9"' : ""
        }><td style="padding:6px 0">${
          esc(l)
        }</td><td style="padding:6px 0;text-align:right">${a}</td></tr>`
      ).join("\n")
    }
</table>
${o.address ? `<p style="color:#6b645b;font-size:14px">Delivering to ${esc(o.address)}</p>` : ""}
<p style="color:#6b645b;font-size:12px;margin-top:24px">You're receiving this receipt because you placed an order with Prime29.</p>
</div></body></html>`;
  const text = `${heading}\n${o.restaurantName} · Order #${o.shortCode}\n\n${
    rows.map(([l, a]) => `${l}  ${a}`).join("\n")
  }\n`;
  return { html, text };
}

export function render(
  template: string,
  o: OrderContext,
  extra: Record<string, unknown> = {},
): Rendered {
  const at = time12(o.promisedAt, o.timezone);
  const r = o.restaurantName;
  switch (template) {
    case "order_placed":
      return { push: { title: "Order received", body: `We've sent your order to ${r}.` } };
    case "order_accepted":
      return {
        push: {
          title: "Order confirmed",
          body: o.mode === "delivery"
            ? `${r} is on it. Arriving around ${at}.`
            : `${r} is on it. Ready around ${at}.`,
        },
        sms: `Prime29: ${r} confirmed order #${o.shortCode}. ${
          o.mode === "delivery" ? "Arriving" : "Ready"
        } ~${at}.`,
      };
    case "order_preparing":
      return {
        push: {
          title: "Your food is being made",
          body: `${r} is preparing order #${o.shortCode}.`,
        },
      };
    case "order_ready":
      return {
        push: {
          title: "Ready for pickup!",
          body: o.mode === "curbside"
            ? `Order #${o.shortCode} is ready. Tap "I'm here" when you arrive.`
            : `Order #${o.shortCode} is ready at ${r}.`,
        },
        sms: `Prime29: order #${o.shortCode} is ready at ${r}.`,
      };
    case "order_out_for_delivery":
      return {
        push: { title: "On its way", body: `Your order from ${r} is out for delivery.` },
        sms: `Prime29: your ${r} order is on its way.`,
      };
    case "order_picked_up":
    case "order_delivered":
      return { push: { title: "Enjoy your meal", body: `How was ${r}? Tap to rate your order.` } };
    case "order_rejected":
    case "order_cancelled_by_store":
      return {
        push: {
          title: "Order cancelled",
          body: `${r} couldn't complete order #${o.shortCode}${
            extra.note ? ` (${extra.note})` : ""
          }. You'll get a full refund.`,
        },
        sms: `Prime29: ${r} cancelled order #${o.shortCode}. You'll be refunded in full.`,
      };
    case "order_cancelled":
      return {
        push: {
          title: "Order cancelled",
          body: `Order #${o.shortCode} is cancelled. Your refund is on its way.`,
        },
      };
    case "receipt": {
      const { html, text } = receipt(o, "Thanks for your order");
      return { email: { subject: `Your ${r} receipt · #${o.shortCode}`, html, text } };
    }
    case "refund": {
      const amount = usd(Number(extra.amount_cents ?? 0));
      const { html, text } = receipt(o, `We refunded ${amount}`);
      return {
        email: {
          subject: `Refund of ${amount} for order #${o.shortCode}`,
          html,
          text: `${text}\nRefunds usually show up in 5–10 business days.`,
        },
      };
    }
    case "merchant_new_order":
      return {
        push: {
          title: `New ${o.mode} order #${o.shortCode}`,
          body: `${o.items.reduce((a, i) => a + i.quantity, 0)} items · ${usd(o.totalCents)}`,
          urgent: true,
        },
      };
    case "merchant_customer_arrived":
      return {
        push: {
          title: `Customer here for #${o.shortCode}`,
          body: extra.spot
            ? `${o.customerName ?? "Guest"} is at spot ${extra.spot}.`
            : `${o.customerName ?? "Guest"} has arrived.`,
          urgent: true,
        },
      };
    case "merchant_order_auto_cancelled":
      return {
        push: {
          title: `Order #${o.shortCode} was auto-cancelled`,
          body: "It wasn't accepted in time. The guest was refunded.",
        },
      };
    case "merchant_pos_sync_failed": {
      const why = String(extra.error ?? "Toast didn't accept it.");
      const text =
        `Order #${o.shortCode} (${usd(o.totalCents)}) didn't reach Toast after several tries. ` +
        `It is still on your Prime29 order board. Open the merchant app to retry, or ring it in on ` +
        `the POS and mark it entered manually.\n\nLast error: ${why}`;
      return {
        push: {
          title: `Order #${o.shortCode} didn't reach Toast`,
          body: "Open the order to retry, or enter it on the POS.",
          urgent: true,
        },
        email: {
          subject: `Action needed: order #${o.shortCode} didn't reach Toast`,
          html: `<p>${esc(text).replace(/\n/g, "<br>")}</p>`,
          text,
        },
      };
    }
    case "merchant_pos_totals_mismatch":
      return {
        email: {
          subject: `Toast total differs for order #${o.shortCode}`,
          html: `<p>Prime29 charged ${usd(Number(extra.charged ?? 0))}; Toast shows ${
            usd(Number(extra.toast ?? 0))
          }. Check prices and fee mapping for ${esc(r)}.</p>`,
          text: `Prime29 charged ${usd(Number(extra.charged ?? 0))}; Toast shows ${
            usd(Number(extra.toast ?? 0))
          }. Check prices and fee mapping for ${r}.`,
        },
      };
    default:
      return {};
  }
}

const fmtPts = (n: unknown) => Number(n ?? 0).toLocaleString("en-US");

function mail(subject: string, text: string) {
  return { subject, text, html: `<p>${esc(text).replace(/\n/g, "<br>")}</p>` };
}

/** Notices that aren't about one order (loyalty, P8). */
export function renderAccount(template: string, p: Record<string, unknown>): Rendered {
  const r = String(p.restaurant_name ?? "your favorite spot");
  const program = String(p.program_name ?? "Rewards");
  switch (template) {
    case "loyalty_tier_up":
      return {
        push: {
          title: `You're ${p.tier} now 🎉`,
          body: `Welcome to ${p.tier} at ${r}. Your perks start today.`,
        },
      };
    case "loyalty_tier_grace": {
      const text = `Heads up: to keep ${p.tier} at ${r}, earn a few more points by ${p.until}. ` +
        `After that you'll move to the tier that matches your last 12 months.`;
      return {
        push: {
          title: `Keep your ${p.tier} status`,
          body: `Order by ${p.until} to stay ${p.tier} at ${r}.`,
        },
        email: mail(`Keep your ${p.tier} status at ${r}`, text),
      };
    }
    case "loyalty_tier_down":
      return {
        push: {
          title: `Your ${program} tier changed`,
          body: `You're now ${p.tier} at ${r}. Every order counts toward the next tier.`,
        },
      };
    case "loyalty_points_expiring": {
      const text = `${fmtPts(p.points)} points at ${r} expire in ${p.days} days. ` +
        `Any order keeps them alive, or use them on a reward.`;
      return {
        push: {
          title: `${fmtPts(p.points)} points expire in ${p.days} days`,
          body: `Order from ${r} to keep them.`,
        },
        email: mail(`Your ${r} points expire in ${p.days} days`, text),
      };
    }
    case "loyalty_birthday": {
      const text =
        `Happy birthday from ${r}! ${p.reward} is waiting in your rewards for the next 7 days.`;
      return {
        push: { title: "Happy birthday! 🎂", body: `${p.reward} from ${r} is yours this week.` },
        email: mail(`A birthday treat from ${r}`, text),
      };
    }
    case "loyalty_referral_reward":
      return {
        push: {
          title: `+${fmtPts(p.points)} points`,
          body: `Your friend placed their first order at ${r}. Thanks for sharing!`,
        },
      };
    case "support_reply": {
      const extras = [
        Number(p.refund_cents ?? 0) > 0
          ? `${usd(Number(p.refund_cents))} is on its way back to your card (5–10 business days).`
          : "",
        Number(p.points ?? 0) > 0 ? `We added ${fmtPts(p.points)} points to your account.` : "",
      ].filter(Boolean).join(" ");
      const order = p.short_code ? ` about order #${p.short_code}` : "";
      const text = `${r} replied${order}:\n\n${p.reply}${extras ? `\n\n${extras}` : ""}`;
      return {
        push: { title: `${r} replied`, body: String(p.reply ?? "").slice(0, 140) },
        email: mail(`${r} replied to your message`, text),
      };
    }
    case "staff_invite": {
      const role = String(p.role ?? "staff");
      const who = p.inviter ? `${p.inviter} invited you` : "You're invited";
      const site = Deno.env.get("PUBLIC_SITE_URL") || "https://app.prime29.com";
      const text =
        `${who} to join ${r} on Prime29 as ${role === "staff" ? "staff" : `a ${role}`}.\n\n` +
        `Sign in to the Prime29 Merchant app (or ${site}) with this email address ` +
        `to accept. The invite expires in 14 days.`;
      return { email: mail(`Join ${r} on Prime29`, text) };
    }
    default:
      return {};
  }
}
