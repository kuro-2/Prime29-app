import { assertEquals, assertNotEquals } from "@std/assert";
import { hashJson, signToken, verifyToken } from "../_shared/token.ts";

const secret = "test-secret";

Deno.test("token round-trips and expires after its TTL", async () => {
  const t0 = Date.UTC(2030, 0, 1);
  const token = await signToken({ h: "abc", total: 1234 }, 300, t0, secret);
  const ok = await verifyToken<{ h: string; total: number }>(token, t0 + 299_000, secret);
  assertEquals(ok.ok && ok.payload.total, 1234);
  assertEquals(await verifyToken(token, t0 + 301_000, secret), { ok: false, reason: "expired" });
});

Deno.test("tampered or foreign tokens are rejected", async () => {
  const token = await signToken({ total: 100 }, 300, Date.now(), secret);
  const [body, sig] = token.split(".");
  const forged = btoa(JSON.stringify({ total: 1, exp: 9999999999 })).replace(/=+$/, "");
  assertEquals((await verifyToken(`${forged}.${sig}`, Date.now(), secret)).ok, false);
  assertEquals((await verifyToken(token, Date.now(), "other")).ok, false);
  assertEquals((await verifyToken(body, Date.now(), secret)).ok, false);
});

Deno.test("hashJson ignores key order but not values", async () => {
  assertEquals(
    await hashJson({ a: 1, b: [1, { c: 2, d: 3 }] }),
    await hashJson({ b: [1, { d: 3, c: 2 }], a: 1 }),
  );
  assertNotEquals(await hashJson({ a: 1 }), await hashJson({ a: 2 }));
});
