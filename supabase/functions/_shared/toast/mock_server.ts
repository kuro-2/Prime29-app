// In-process fake Toast API for tests and local dev (TOAST_API_HOST=mock).
// Behaves like Toast where it matters to us: unique externalIds (a retry
// can't duplicate a ticket), only OTHER payments voidable, injectable
// 429/500 failures, a small pizza menu, stock and config entities.
import { TOAST_PATHS } from "./paths.ts";

export const MOCK = {
  restaurantGuid: "11111111-2222-4333-8444-555555555555",
  diningDelivery: "d0000000-0000-4000-8000-000000000001",
  diningTakeout: "d0000000-0000-4000-8000-000000000002",
  diningCurbside: "d0000000-0000-4000-8000-000000000003",
  altPayment: "a0000000-0000-4000-8000-000000000001",
  discountPromo: "c0000000-0000-4000-8000-000000000001",
  discountReward: "c0000000-0000-4000-8000-000000000002",
  chargeDelivery: "e0000000-0000-4000-8000-000000000001",
  chargeService: "e0000000-0000-4000-8000-000000000002",
  revenueCenter: "f0000000-0000-4000-8000-000000000001",
};

const json = (body: unknown, status = 200, headers: Record<string, string> = {}) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json", ...headers },
  });

function demoMenu() {
  return {
    lastUpdated: "2030-01-01T00:00:00.000Z",
    menus: [{
      guid: "10000000-0000-4000-8000-000000000001",
      name: "Main menu",
      menuGroups: [{
        guid: "20000000-0000-4000-8000-000000000001",
        name: "Pizza",
        menuItems: [
          {
            guid: "30000000-0000-4000-8000-000000000001",
            name: "Margherita",
            description: "Tomato, mozzarella, basil",
            price: 14.99,
            calories: 900,
            multiLocationId: "ML-MARG",
            modifierGroupReferences: [1],
          },
          {
            guid: "30000000-0000-4000-8000-000000000002",
            name: "Pepperoni",
            price: 16.99,
            multiLocationId: "ML-PEP",
            modifierGroupReferences: [1],
          },
        ],
        menuGroups: [],
      }, {
        guid: "20000000-0000-4000-8000-000000000002",
        name: "Drinks",
        menuItems: [{ guid: "30000000-0000-4000-8000-000000000003", name: "Soda", price: 2.5 }],
        menuGroups: [],
      }],
    }],
    modifierGroupReferences: {
      "1": {
        referenceId: 1,
        guid: "40000000-0000-4000-8000-000000000001",
        name: "Size",
        minSelections: 1,
        maxSelections: 1,
        modifierOptionReferences: [10, 11],
      },
    },
    modifierOptionReferences: {
      "10": {
        referenceId: 10,
        guid: "50000000-0000-4000-8000-000000000001",
        name: '12"',
        price: 0,
      },
      "11": {
        referenceId: 11,
        guid: "50000000-0000-4000-8000-000000000002",
        name: '16"',
        price: 4,
      },
    },
  };
}

export function createMockToast() {
  const state = {
    orders: new Map<string, any>(),
    byExternalId: new Map<string, string>(),
    menu: demoMenu() as any,
    stock: [] as { guid: string; status: string; quantity: number | null }[],
    /** Status codes to return for the next non-login calls (e.g. [429, 500]). */
    failNext: [] as number[],
    calls: [] as { method: string; path: string; body?: any }[],
    reset() {
      this.orders.clear();
      this.byExternalId.clear();
      this.menu = demoMenu();
      this.stock = [];
      this.failNext = [];
      this.calls = [];
    },
  };

  const config: Record<string, unknown[]> = {
    [TOAST_PATHS.diningOptions]: [
      { guid: MOCK.diningDelivery, name: "Delivery", behavior: "DELIVERY" },
      { guid: MOCK.diningTakeout, name: "Takeout", behavior: "TAKE_OUT" },
      { guid: MOCK.diningCurbside, name: "Curbside", behavior: "CURBSIDE" },
    ],
    [TOAST_PATHS.alternatePaymentTypes]: [{ guid: MOCK.altPayment, name: "Prime29 App" }],
    [TOAST_PATHS.discounts]: [
      { guid: MOCK.discountPromo, name: "Prime29 Promo", amountType: "OPEN_FIXED" },
      { guid: MOCK.discountReward, name: "Prime29 Reward", amountType: "OPEN_FIXED" },
    ],
    [TOAST_PATHS.serviceCharges]: [
      { guid: MOCK.chargeDelivery, name: "Delivery fee", chargeType: "OPEN" },
      { guid: MOCK.chargeService, name: "Service fee", chargeType: "OPEN" },
    ],
    [TOAST_PATHS.revenueCenters]: [{ guid: MOCK.revenueCenter, name: "Online" }],
  };

  function priced(order: any) {
    const check = order.checks?.[0] ?? {};
    const items = (check.selections ?? []).reduce((s: number, sel: any) => {
      const item = findItem(sel.item?.guid);
      const mods = (sel.modifiers ?? []).reduce(
        (m: number, mod: any) => m + (findOption(mod.item?.guid)?.price ?? 0),
        0,
      );
      return s + ((item?.price ?? 0) + mods) * (sel.quantity ?? 1);
    }, 0);
    const discounts = (check.appliedDiscounts ?? []).reduce(
      (s: number, d: any) => s + (d.discountAmount ?? 0),
      0,
    );
    const charges = (check.appliedServiceCharges ?? []).reduce(
      (s: number, c: any) => s + (c.chargeAmount ?? 0),
      0,
    );
    const amount = Math.round((items - discounts + charges) * 100) / 100;
    const taxAmount = Math.round((items - discounts) * 0.06625 * 100) / 100;
    return {
      amount,
      taxAmount,
      totalAmount: Math.round((amount + taxAmount) * 100) / 100,
    };
  }

  function findItem(guid: string | undefined) {
    for (const m of state.menu.menus) {
      const stack = [...m.menuGroups];
      while (stack.length) {
        const g = stack.pop();
        const hit = g.menuItems.find((i: any) => i.guid === guid);
        if (hit) return hit;
        stack.push(...(g.menuGroups ?? []));
      }
    }
    return undefined;
  }
  const findOption = (guid: string | undefined) =>
    Object.values(state.menu.modifierOptionReferences).find((o: any) => o.guid === guid) as any;

  async function handle(req: Request): Promise<Response> {
    const url = new URL(req.url);
    const path = url.pathname;
    const body = req.method === "GET"
      ? undefined
      : await req.text().then((t) => (t ? JSON.parse(t) : undefined));
    if (path === TOAST_PATHS.login) {
      if (body?.clientId !== "mock-client" && !body?.clientId) {
        return json({ status: "ERROR" }, 401);
      }
      return json({
        "@class": ".SuccessfulResponse",
        token: {
          tokenType: "Bearer",
          accessToken: `mock-${crypto.randomUUID()}`,
          expiresIn: 86400,
        },
        status: "SUCCESS",
      });
    }
    state.calls.push({ method: req.method, path, body });
    if (!req.headers.get("authorization")?.startsWith("Bearer ")) {
      return json({ message: "unauthorized" }, 401);
    }
    const fail = state.failNext.shift();
    if (fail) {
      return json({ message: `mock ${fail}` }, fail, fail === 429 ? { "Retry-After": "1" } : {});
    }
    const restaurant = req.headers.get("Toast-Restaurant-External-ID");
    if (!restaurant && !path.startsWith("/restaurants")) {
      return json({ message: "Toast-Restaurant-External-ID required" }, 403);
    }

    if (
      path === TOAST_PATHS.restaurant(MOCK.restaurantGuid) ||
      path.startsWith("/restaurants/v1/restaurants/")
    ) {
      const guid = path.split("/").pop();
      if (guid !== MOCK.restaurantGuid) return json({ message: "not found" }, 404);
      return json({ guid, general: { name: "Mock Pizza (Toast)" } });
    }
    if (config[path]) return json(config[path]);
    if (path === TOAST_PATHS.menus) return json(state.menu);
    if (path === TOAST_PATHS.menusMetadata) return json({ lastUpdated: state.menu.lastUpdated });
    if (path === TOAST_PATHS.inventory) {
      return json(state.stock.filter((s) => s.status !== "IN_STOCK"));
    }
    if (path === TOAST_PATHS.prices && req.method === "POST") {
      const p = priced(body);
      return json({ ...body, guid: null, checks: [{ ...body.checks?.[0], ...p }] });
    }
    if (path === TOAST_PATHS.orders && req.method === "POST") {
      if (body.externalId && state.byExternalId.has(body.externalId)) {
        return json({ message: `Duplicate externalId ${body.externalId}`, code: 10050 }, 400);
      }
      for (const sel of body.checks?.[0]?.selections ?? []) {
        if (!findItem(sel.item?.guid)) {
          return json({ message: `Unknown menu item ${sel.item?.guid}` }, 400);
        }
      }
      const guid = crypto.randomUUID();
      const order = {
        ...body,
        guid,
        approvalStatus: "APPROVED",
        voided: false,
        createdDate: new Date().toISOString(),
        checks: [{
          ...body.checks[0],
          guid: crypto.randomUUID(),
          ...priced(body),
          paymentStatus: "CLOSED",
          selections: body.checks[0].selections.map((s: any) => ({
            ...s,
            guid: crypto.randomUUID(),
            fulfillmentStatus: "NEW",
          })),
        }],
      };
      state.orders.set(guid, order);
      if (body.externalId) state.byExternalId.set(body.externalId, guid);
      return json(order);
    }
    if (path === TOAST_PATHS.ordersBulk) {
      return json([...state.orders.values()]);
    }
    const voidMatch = path.match(/^\/orders\/v2\/orders\/([^/]+)\/void$/);
    if (voidMatch && req.method === "POST") {
      const o = state.orders.get(voidMatch[1]);
      if (!o) return json({ message: "not found" }, 404);
      if (o.checks[0].payments?.some((p: any) => p.type !== "OTHER")) {
        return json({ message: "Only OTHER payments may be voided" }, 400);
      }
      o.voided = true;
      return json(o);
    }
    const orderMatch = path.match(/^\/orders\/v2\/orders\/([^/]+)$/);
    if (orderMatch) {
      const o = state.orders.get(orderMatch[1]);
      return o ? json(o) : json({ message: "not found" }, 404);
    }
    return json({ message: `mock: no route ${req.method} ${path}` }, 404);
  }

  return {
    state,
    fetch:
      ((input: Request | URL | string, init?: RequestInit) =>
        handle(input instanceof Request ? input : new Request(input, init))) as typeof fetch,
  };
}

/** Shared instance for TOAST_API_HOST=mock (state lives per function instance). */
export const mockToast = createMockToast();
