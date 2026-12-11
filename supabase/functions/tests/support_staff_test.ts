import { assert, assertEquals } from "@std/assert";
import { renderAccount } from "../_shared/templates.ts";
import { isPlatformAdmin } from "../_shared/supabase.ts";

Deno.test("support reply mentions refund and points", () => {
  const m = renderAccount("support_reply", {
    restaurant_name: "Report Pies",
    reply: "So sorry about the knots.",
    refund_cents: 400,
    points: 50,
    short_code: "K7Q2",
  });
  assertEquals(m.push?.title, "Report Pies replied");
  assert(m.email?.text.includes("#K7Q2"));
  assert(m.email?.text.includes("$4.00 is on its way back"));
  assert(m.email?.text.includes("50 points"));
});

Deno.test("support reply without extras stays short", () => {
  const m = renderAccount("support_reply", { restaurant_name: "R", reply: "Thanks!" });
  assertEquals(m.email?.text, "R replied:\n\nThanks!");
});

Deno.test("staff invite is email-only and names the role", () => {
  const m = renderAccount("staff_invite", {
    restaurant_name: "Report Pies",
    role: "manager",
    inviter: "Olive",
  });
  assertEquals(m.push, undefined);
  assert(
    m.email?.text.startsWith("Olive invited you to join Report Pies on Prime29 as a manager."),
  );
});

Deno.test("platform admin comes from app_metadata only", () => {
  // deno-lint-ignore no-explicit-any
  const u = (app: unknown, user: unknown) => ({ app_metadata: app, user_metadata: user }) as any;
  assert(isPlatformAdmin(u({ platform_admin: true }, {})));
  assert(!isPlatformAdmin(u({}, { platform_admin: true })));
  assert(!isPlatformAdmin(u({ platform_admin: "true" }, {})));
});
