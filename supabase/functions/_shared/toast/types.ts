// zod schemas for the Toast objects we read. Lenient (passthrough) so new
// Toast fields never break parsing; only what we use is required.
import { z } from "zod";

export const ref = z.object({ guid: z.string() }).passthrough();

export const loginResponse = z.object({
  token: z.object({ accessToken: z.string(), expiresIn: z.number() }).passthrough(),
}).passthrough();

export const selection = z.object({
  guid: z.string().optional(),
  voided: z.boolean().nullish(),
  fulfillmentStatus: z.string().nullish(),
}).passthrough();

export const check = z.object({
  guid: z.string().optional(),
  amount: z.number().nullish(),
  taxAmount: z.number().nullish(),
  totalAmount: z.number().nullish(),
  voided: z.boolean().nullish(),
  paymentStatus: z.string().nullish(),
  selections: z.array(selection).default([]),
}).passthrough();

export const order = z.object({
  guid: z.string().optional(),
  externalId: z.string().nullish(),
  approvalStatus: z.string().nullish(),
  voided: z.boolean().nullish(),
  closedDate: z.string().nullish(),
  paidDate: z.string().nullish(),
  deliveryInfo: z.object({ deliveryState: z.string().nullish() }).passthrough().nullish(),
  checks: z.array(check).default([]),
}).passthrough();
export type ToastOrderRead = z.infer<typeof order>;

export const configEntity = z.object({
  guid: z.string(),
  name: z.string().nullish(),
}).passthrough();
export const configList = z.array(configEntity);

export const stockEntry = z.object({
  guid: z.string(),
  status: z.enum(["IN_STOCK", "OUT_OF_STOCK", "QUANTITY"]),
  quantity: z.number().nullish(),
}).passthrough();
export const stockList = z.array(stockEntry);

const menuItem = z.object({
  guid: z.string(),
  name: z.string(),
  description: z.string().nullish(),
  price: z.number().nullish(),
  calories: z.number().nullish(),
  multiLocationId: z.union([z.string(), z.number()]).nullish(),
  modifierGroupReferences: z.array(z.number()).default([]),
}).passthrough();

type MenuGroup = {
  guid: string;
  name: string;
  menuItems: z.infer<typeof menuItem>[];
  menuGroups: MenuGroup[];
};
export const menuGroup: z.ZodType<MenuGroup> = z.lazy(() =>
  z.object({
    guid: z.string(),
    name: z.string(),
    menuItems: z.array(menuItem).default([]),
    menuGroups: z.array(menuGroup).default([]),
  }).passthrough()
) as any;

export const menusV3 = z.object({
  lastUpdated: z.string().nullish(),
  menus: z.array(
    z.object({
      guid: z.string(),
      name: z.string(),
      menuGroups: z.array(menuGroup).default([]),
    }).passthrough(),
  ).default([]),
  modifierGroupReferences: z.record(
    z.string(),
    z.object({
      guid: z.string(),
      name: z.string(),
      minSelections: z.number().nullish(),
      maxSelections: z.number().nullish(),
      modifierOptionReferences: z.array(z.number()).default([]),
    }).passthrough(),
  ).default({}),
  modifierOptionReferences: z.record(
    z.string(),
    z.object({
      guid: z.string(),
      name: z.string(),
      price: z.number().nullish(),
      multiLocationId: z.union([z.string(), z.number()]).nullish(),
    }).passthrough(),
  ).default({}),
}).passthrough();
export type MenusV3 = z.infer<typeof menusV3>;

/** Webhook envelope. */
export const webhookEvent = z.object({
  timestamp: z.string().nullish(),
  eventCategory: z.string(),
  eventType: z.string(),
  guid: z.string(),
  details: z.record(z.string(), z.unknown()).default({}),
}).passthrough();
