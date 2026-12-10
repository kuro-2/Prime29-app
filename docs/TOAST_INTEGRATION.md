# TOAST_INTEGRATION.md — Toast POS integration (franchise stores)

> **Goal:** Every franchise store that uses Toast POS is linked to its Toast restaurant. Every order placed in the Prime29 app is **automatically created in Toast**, so it prints/fires in the kitchen, shows on the Toast POS and KDS, and lands in Toast sales reports with correct items, modifiers, discounts, fees, tax, tip, customer, and delivery/pickup details.
> Build the whole integration **now**, tested against mocks and the Toast sandbox. When the owner receives Toast API credentials, going live must only need: (1) set secrets, (2) link each store, (3) flip the switch. No code changes.

Official docs (read before building; the API is the source of truth if anything here differs): https://doc.toasttab.com (Developer guide + API reference: Authentication, Orders, Menus V3, Configuration, Stock, Restaurants, Partners, Webhooks).

---

## 1. Facts about the Toast API that shape this design

- **Auth:** OAuth2 client credentials. `POST {TOAST_API_HOST}/authentication/v1/authentication/login` with `{ clientId, clientSecret, userAccessType: "TOAST_MACHINE_CLIENT" }` → bearer token (lifetime in response). Every request sends `Authorization: Bearer …` and `Toast-Restaurant-External-ID: <restaurant GUID>`.
- **Access level matters:** *Standard API access* (self-serve in Toast Web) can only **read**. **Creating orders (`POST /orders/v2/orders`) and writing stock require Partner or Custom integration access**, which Toast grants on request. The owner must request **Custom integration** access (a franchise group building its own ordering app) or Partner access, with the scopes: orders (read + write/channel), menus, config, stock, restaurants, and webhooks.
- **Orders** reference Toast GUIDs: dining option, menu item, menu group (`itemGroup`), modifier item, and modifier option group. Therefore **Toast is the menu source of truth** for linked stores, and every menu entity in our DB stores its Toast GUID.
- `POST /orders/v2/prices` validates an order and returns Toast's prices and tax **without** creating it. Use this for quotes so app totals equal POS totals.
- Payments on API-created orders can only be `CREDIT` or `OTHER`. We charge the card with **Stripe** and record it in Toast as an **`OTHER` payment** using an alternative payment type the store creates in Toast (named "Prime29 App"), with `amount` + `tipAmount`.
- Scheduled orders use `promisedDate`.
- Cancelling uses `POST /orders/v2/orders/{guid}/void` (allowed for OTHER-payment orders created by the same client).
- Menus: use **Menus API v3** (v2 is being retired). Store visibility must include "Online ordering partners" / our integration.
- **Webhooks:** `menus_updated`, stock (`in_stock`/`out_of_stock`/`low_quantity`), `order_updated` / `channel_order_updated`, and `partner_added` / `partner_removed`. Each subscription has its own secret; verify signatures as described in "Webhook basics". Toast recommends **fallback polling** for every webhook (for example, menus `/metadata` every 30 min).
- API-created orders get less validation than POS orders (no time/inventory availability checks), so **our server must enforce availability and hours itself** (it already does).
- Orders API ignores tax-exempt settings on OTHER payment types: orders are taxed normally.

---

## 2. Configuration & secrets

Supabase Edge Function secrets (never in the repo):
```
TOAST_ENABLED=false                    # global kill switch
TOAST_API_HOST=                         # sandbox or production host given by Toast
TOAST_CLIENT_ID=
TOAST_CLIENT_SECRET=
TOAST_WEBHOOK_SECRET_MENUS=
TOAST_WEBHOOK_SECRET_STOCK=
TOAST_WEBHOOK_SECRET_ORDERS=
TOAST_WEBHOOK_SECRET_PARTNER=
```
List the same keys with empty values in `.env.example`. With `TOAST_ENABLED=false` or missing credentials, everything works without Toast. Toast-linked stores fall back to the normal Prime29 flow, and the merchant sees a banner: "Toast sync is off".

---

## 3. Database additions (migration `xxxx_toast_integration.sql`)

```sql
-- which POS each location uses
alter table locations add column pos_provider text not null default 'none'  -- 'none' | 'toast'
  check (pos_provider in ('none','toast'));

create table toast_location_links (
  location_id uuid primary key references locations(id) on delete cascade,
  restaurant_guid uuid not null unique,          -- Toast-Restaurant-External-ID
  management_group_guid uuid,
  status text not null default 'draft',           -- draft | mapping | testing | live | paused | error
  dining_option_delivery uuid,                    -- Toast diningOption GUIDs
  dining_option_takeout uuid,
  dining_option_curbside uuid,
  revenue_center_guid uuid,
  alt_payment_type_guid uuid,                     -- "Prime29 App" OTHER payment type
  discount_promo_guid uuid,                       -- open $ discount for app promos
  discount_reward_guid uuid,                      -- open $ discount for loyalty rewards
  service_charge_delivery_guid uuid,              -- delivery fee
  service_charge_service_guid uuid,               -- service fee
  service_charge_other_guid uuid,                 -- small-order / packaging
  menu_last_synced_at timestamptz,
  menu_last_modified text,                        -- from menus /metadata
  last_error text,
  updated_at timestamptz default now()
);

-- Toast GUIDs on menu entities (null for non-Toast restaurants)
alter table menus            add column toast_guid uuid;
alter table categories       add column toast_guid uuid;   -- Toast menu group (itemGroup)
alter table items            add column toast_guid uuid, add column toast_menu_group_guid uuid;
alter table modifier_groups  add column toast_guid uuid;   -- Toast modifier option group
alter table modifiers        add column toast_guid uuid;   -- Toast modifier item
-- unique (restaurant_id, toast_guid) indexes on each

-- reliable outbound queue (outbox pattern)
create table pos_sync_jobs (
  id uuid primary key default gen_random_uuid(),
  location_id uuid not null references locations(id),
  order_id uuid references orders(id),
  kind text not null,          -- create_order | void_order | update_delivery | sync_menu | sync_stock
  payload jsonb not null,
  status text not null default 'pending',   -- pending | running | succeeded | failed | dead
  attempts int not null default 0,
  next_attempt_at timestamptz default now(),
  last_error text,
  external_id text,            -- Toast order GUID on success
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

alter table orders add column toast_order_guid uuid, add column toast_check_guid uuid,
                   add column pos_sync_status text default 'not_applicable';
                   -- not_applicable | pending | synced | failed | voided

create table toast_webhook_events (     -- idempotency + audit
  event_guid uuid primary key, category text, type text, restaurant_guid uuid,
  payload jsonb, received_at timestamptz default now(), processed_at timestamptz, error text);
```
RLS: these tables are writable only by Edge Functions (service role). Owners and managers can read their own location's link status, jobs, and errors.

---

## 4. Edge Functions (folder `supabase/functions/_shared/toast/` + entry points)

`_shared/toast/`:
- `client.ts`: token fetch and cache (in memory and in `toast_tokens` with expiry, refresh 5 min early), typed `get/post`, automatic `Toast-Restaurant-External-ID`, retry with exponential backoff on 429/5xx (respect `Retry-After`), request/response logging with secrets redacted.
- `types.ts`: zod schemas for the Toast objects we use (Order, Check, Selection, Modifier, Payment, AppliedDiscount, AppliedServiceCharge, DeliveryInfo, Customer, Menus v3 response, DiningOption, AlternatePaymentType, Discount, ServiceCharge, RevenueCenter, Stock).
- `mapper.ts`: **pure functions** (unit-tested) that build a Toast Order from a Prime29 order (§5).
- `mock_server.ts`: fake Toast API for tests and local dev (used when `TOAST_API_HOST=mock`).

Entry points:

| Function | Trigger | Does |
|---|---|---|
| `toast_connect` | Merchant/admin "Connect Toast" screen | Validate restaurant GUID (Restaurants API), fetch config (dining options, alt payment types, discounts, service charges, revenue centers) and return them for the mapping UI; save mapping; run a **dry-run** `/orders/v2/prices` with a test cart; set status `testing` → `live` |
| `toast_menu_sync` | On connect, on `menus_updated` webhook, cron every 30 min (metadata check), manual "Sync now" | Pull Menus v3 → upsert menus/categories/items/modifier groups/modifiers by `toast_guid`; deactivate removed entities (never hard-delete, since old orders reference them); keep Prime29-only enrichments (photos, badges, dietary tags, descriptions if overridden) |
| `toast_stock_sync` | Stock webhook + cron fallback (5 min) | Set `sold_out_until` on items/modifiers from Toast stock status |
| `toast_order_push` | `pos_sync_jobs` worker (pg_cron every 30 s + immediate invoke on insert) | Create order in Toast (§5), store `toast_order_guid`, set `pos_sync_status=synced` |
| `toast_order_void` | Order cancelled/rejected in Prime29 | Void the Toast order |
| `toast_webhook` | Single public HTTPS endpoint for all Toast categories | Verify signature per category, dedupe by event GUID, route: menus → menu sync, stock → stock sync, order_updated → status sync (§6), partner_added/removed → link status |
| `toast_reconcile` | Nightly cron | Compare Prime29 orders vs Toast orders for the business day; report mismatches to the owner |

---

## 5. Order flow for a Toast-linked store

1. **Quote** (`quote_order`): if the location is `live` on Toast, build the Toast order with `mapper.ts` and call `POST /orders/v2/prices`. Use **Toast's item prices and tax** in the quote, so the app total equals the POS total. Our own fees, discounts and tip are still computed by Prime29 rules and sent as service charges/discounts. If Toast pricing fails, fall back to the internal quote and flag `pricing_source='internal'`.
2. **Pay** with Stripe as usual (`place_order`, webhook).
3. On `payment_intent.succeeded` → insert `pos_sync_jobs(kind='create_order')` → `toast_order_push` builds the payload:
   - `diningOption.guid` ← delivery / takeout / curbside mapping
   - `revenueCenter` (if mapped), `promisedDate` for scheduled orders (or ASAP)
   - `checks[0].selections[]`: `item.guid`, `itemGroup.guid`, `quantity`, `modifiers[]` (`item.guid`, `optionGroup.guid`, nested if Toast has nested modifiers), item notes as `specialRequest` where supported. Pizza half placement → the Toast modifier pre-modifier/portion if the store's Toast menu has portions; otherwise add it to the item's special request text.
   - `checks[0].customer`: first name, last name, phone, email
   - `deliveryInfo` (delivery orders): address1/2, city, state (`administrativeArea`), zip, lat/lng, notes (drop-off instructions)
   - Curbside: vehicle details in the order/check notes (and Toast curbside fields if available to the client)
   - `appliedDiscounts`: promo → `discount_promo_guid` with the amount; loyalty reward → `discount_reward_guid` with the amount; promo code text in the discount name/notes
   - `appliedServiceCharges`: delivery fee, service fee, other fees → mapped service charges with exact amounts
   - `payments`: `type: "OTHER"`, `otherPayment.guid` = `alt_payment_type_guid`, `amount` = check total excluding tip, `tipAmount` = tip, `amountTendered`
   - `tabName` / display name: "Prime29 – {First} {Last initial}" and our order short code (e.g. #A7K2) so staff can match it
   - An external reference to our order id, in whichever field the API exposes for it (check the Order reference), for idempotency and reconciliation
4. **Idempotency:** before retrying a failed create, look up whether the order already exists in Toast (by external reference, or by business-day orders from our client), so a retry never duplicates a kitchen ticket.
5. **Retries:** backoff 30 s, 1 m, 2 m, 5 m, 10 m (max 6). After the final failure → `pos_sync_status='failed'`, job `dead`, **loud alert in the merchant app** ("Order #A7K2 didn't reach Toast — Retry / Mark entered manually") + push to managers + email to owner. Never silently drop an order. The Prime29 order board still shows it, so the kitchen can fulfil it.
6. **Totals check:** after creation, compare Toast check `totalAmount` (+ tip) with our charged amount. If they differ by more than $0.01, log it to `toast_reconcile` and alert the owner.
7. **Cancel/reject/refund:** full cancel → `toast_order_void`. Partial adjustments (item removed) → update the Toast order if the API allows; otherwise note it on the order and include it in reconciliation.

---

## 6. Order status from Toast back to the app

When a store runs the kitchen on Toast (POS/KDS), staff may not touch the Prime29 merchant app. So the `order_updated` webhook (and polling fallback every 60 s for active orders) maps Toast changes to Prime29 statuses:
- Order fired / in kitchen → `preparing`
- Kitchen "fulfilled"/ready → `ready`
- Closed / paid-out & picked up → `picked_up` / `completed`
- Voided in Toast → `cancelled_by_store` (trigger refund flow and ask the manager to confirm the refund)

Use the actual Toast status fields from the webhook payload (`approvalStatus`, check/selection fulfillment status, `voided`, closed dates). Keep the mapping in one table-driven function with tests. Status changes from Toast write `order_events` with `actor_role='pos'`.

Per-store setting **"Kitchen runs on"**: `Toast` (status comes from Toast; Prime29 board read-mostly) or `Prime29 app` (merchant app drives status, Toast only receives the order).

---

## 7. Menu ownership rules for Toast stores

- Items, prices, modifier groups, modifiers, and availability come **from Toast**. In the Prime29 menu manager these fields are read-only, with a "Managed in Toast" label and a "Sync now" button.
- Prime29-only fields stay editable: photo, short description override, badges, dietary tags, calories/allergens (if not in Toast), display order within category, upsells.
- Toast menu visibility/schedule is respected. Only items visible to our integration are imported.
- Loyalty rewards that give a free item must reference an item that exists in the store's Toast menu.

---

## 8. Merchant & admin UI

- **Settings → Integrations → Toast** (Owner, or platform admin for franchise rollout):
  1. Enter or pick the Toast restaurant (via the Partners/Restaurants API list of connected restaurants)
  2. Auto-loaded dropdowns to map dining options (Delivery / Takeout / Curbside), revenue center, "Prime29 App" payment type, promo & reward discounts, and delivery/service fee service charges. Show a checklist of what the store must first create in Toast Web if missing.
  3. "Import menu from Toast" with a progress and result summary
  4. "Send test order": the prices dry-run, plus an optional real test order that is voided right after
  5. Go live toggle; Pause sync toggle
- **Health panel:** last menu sync, last order synced, failed jobs list with Retry, webhook last received, token status.
- **Franchise bulk view** (platform admin `/admin/toast`): all stores, link status, failures in the last 24 h, "Sync all menus".
- The order ticket shows a small **Toast ✓ / Toast ⚠** badge.

---

## 9. Testing (must pass before calling this done)

- Unit tests for `mapper.ts`: delivery, pickup, curbside, scheduled, nested modifiers, half-pizza, promo + reward + fees + tip, zero-tip, multiple quantities, rounding.
- Contract tests: validate built payloads against the Toast OpenAPI schemas (download the specs into `supabase/functions/_shared/toast/openapi/`).
- Mock-server integration tests: create, retry after 429/500, duplicate-prevention, void, webhook signature valid/invalid, replayed event, menu sync add/update/remove, stock out/in.
- Sandbox run (when credentials arrive): connect the sandbox restaurant, import the menu, run prices, place & void a real test order, receive webhooks.

---

## 10. Go-live runbook (what the owner does when Toast access arrives)

1. Toast grants **Custom (or Partner) integration** access with orders write, menus, config, stock, restaurants and webhooks.
2. Give Claude Code the client ID, client secret, API hostname, and webhook secrets. It runs `supabase secrets set …` (never committing them) and sets `TOAST_ENABLED=true`.
3. Ask Toast to point webhook subscriptions (menus, stock, orders, partner) to `https://pbnqaeatmpnbpsjtpxzi.supabase.co/functions/v1/toast_webhook`.
4. In each franchise store's Toast Web: create the "Prime29 App" other payment type, two open $ discounts (Prime29 Promo, Prime29 Reward), service charges (Delivery fee, Service fee), and set menu visibility for online ordering partners.
5. In Prime29 Integrations → Toast for each store: link → map → import menu → test order → **Go live**.
6. Watch the health panel for the first day; nightly reconciliation emails confirm totals match.
