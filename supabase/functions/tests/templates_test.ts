import { assert, assertEquals, assertStringIncludes } from "@std/assert";
import { type OrderContext, render, time12 } from "../_shared/templates.ts";

const o: OrderContext = {
  shortCode: "AB12",
  restaurantName: "Tony's Pizza",
  mode: "delivery",
  timezone: "America/New_York",
  promisedAt: "2030-07-02T23:45:00Z",
  totalCents: 3412,
  items: [{ name: "Pepperoni <Large>", quantity: 2, lineTotalCents: 2998 }],
  subtotalCents: 2998,
  discountCents: 0,
  deliveryFeeCents: 199,
  feesCents: 0,
  taxCents: 215,
  tipCents: 0,
  address: "221 Washington St",
};

Deno.test("12-hour local times", () => {
  assertEquals(time12(o.promisedAt, o.timezone), "7:45 PM");
  assertEquals(time12(o.promisedAt, "America/Denver"), "5:45 PM");
});

Deno.test("accepted push uses arrival wording for delivery, ready for pickup", () => {
  assertEquals(
    render("order_accepted", o).push?.body,
    "Tony's Pizza is on it. Arriving around 7:45 PM.",
  );
  assertEquals(
    render("order_accepted", { ...o, mode: "pickup" }).push?.body,
    "Tony's Pizza is on it. Ready around 7:45 PM.",
  );
});

Deno.test("receipt escapes HTML and lists totals", () => {
  const e = render("receipt", o).email!;
  assertStringIncludes(e.html, "Pepperoni &lt;Large&gt;");
  assertStringIncludes(e.text, "Total  $34.12");
  assertEquals(e.subject, "Your Tony's Pizza receipt · #AB12");
});

Deno.test("merchant alerts are urgent; unknown templates render nothing", () => {
  assert(render("merchant_new_order", o).push?.urgent);
  assertEquals(render("merchant_new_order", o).push?.title, "New delivery order #AB12");
  assertEquals(render("nope", o), {});
});
