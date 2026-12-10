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
