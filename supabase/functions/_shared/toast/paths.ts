// Every Toast API path in one place. Paths marked (unverified) follow the
// API reference naming but weren't confirmed in the developer guide; check
// them against doc.toasttab.com during the sandbox run (docs/TOAST_INTEGRATION.md §9).
export const TOAST_PATHS = {
  login: "/authentication/v1/authentication/login",
  orders: "/orders/v2/orders",
  order: (guid: string) => `/orders/v2/orders/${guid}`,
  voidOrder: (guid: string) => `/orders/v2/orders/${guid}/void`,
  prices: "/orders/v2/prices", // (unverified prefix)
  ordersBulk: "/orders/v2/ordersBulk",
  menus: "/menus/v3/menus",
  menusMetadata: "/menus/v3/metadata", // (unverified)
  inventory: "/stock/v1/inventory",
  restaurant: (guid: string) => `/restaurants/v1/restaurants/${guid}`,
  diningOptions: "/config/v2/diningOptions", // (unverified prefix)
  alternatePaymentTypes: "/config/v2/alternatePaymentTypes", // (unverified prefix)
  discounts: "/config/v2/discounts", // (unverified prefix)
  serviceCharges: "/config/v2/serviceCharges", // (unverified prefix)
  revenueCenters: "/config/v2/revenueCenters", // (unverified)
} as const;
