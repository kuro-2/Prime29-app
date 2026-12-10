// Delivery provider interface (PRD §5.5): in-house, DoorDash Drive, Uber
// Direct. The app only talks to providers from Edge Functions.

export type DeliveryStatus =
  | "created"
  | "assigned"
  | "arriving_pickup"
  | "picked_up"
  | "arriving_dropoff"
  | "delivered"
  | "cancelled"
  | "failed";

export interface Driver {
  name?: string;
  phone?: string;
  lat?: number;
  lng?: number;
  vehicle?: string;
}

export interface DispatchRequest {
  /** Our order id, used as the provider's external delivery id. */
  orderId: string;
  shortCode: string;
  pickup: { name: string; phone: string; address: string; lat: number; lng: number };
  dropoff: {
    name: string;
    phone: string;
    address: string;
    lat: number;
    lng: number;
    instructions?: string;
  };
  orderValueCents: number;
  tipCents: number;
  /** When the food should be ready (ISO). */
  pickupAt?: string;
}

export interface DispatchResult {
  externalId: string;
  status: DeliveryStatus;
  trackingUrl?: string;
  feeCents?: number;
  driver?: Driver;
}

/** A provider webhook, normalised. */
export interface DeliveryEvent {
  externalId: string;
  status: DeliveryStatus;
  trackingUrl?: string;
  driver?: Driver;
  feeCents?: number;
}

export interface DeliveryProvider {
  readonly name: "doordash" | "uber" | "simulated";
  create(req: DispatchRequest): Promise<DispatchResult>;
  cancel(externalId: string): Promise<void>;
  /** Parses (and authenticates) a webhook; null = not ours / ignorable. */
  parseWebhook(req: Request, raw: string): Promise<DeliveryEvent | null>;
}
