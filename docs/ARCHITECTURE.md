# ARCHITECTURE — Prime29

## 1. System overview

```
┌──────────────────┐      ┌──────────────────┐
│  Customer app    │      │  Merchant app     │
│  Flutter iOS/And │      │  Flutter tablet/web│
└───────┬──────────┘      └────────┬─────────┘
        │  supabase_flutter (Auth, PostgREST, Realtime, Storage)
        │  + HTTPS calls to Edge Functions
        ▼                           ▼
┌──────────────────────────────────────────────────────────┐
│ Supabase                                                  │
│  • Postgres (+ RLS, pg_trgm, PostGIS, pg_cron, pg_net)    │
│  • Auth (Apple, Google, Phone OTP, Email)                 │
│  • Realtime (orders, order_events, menu changes)          │
│  • Storage (menu images, avatars, review photos)          │
│  • Edge Functions (TypeScript): quote, place order,       │
│    webhooks, loyalty, notifications, delivery dispatch    │
└───────┬───────────────┬───────────────┬──────────────────┘
        │               │               │
   ┌────▼────┐    ┌─────▼─────┐   ┌─────▼──────────────┐
   │ Stripe  │    │ FCM /     │   │ DoorDash Drive /    │   ┌───────────┐
   │         │    │           │   │                     │   │ Toast POS │ ◄─ orders out, menus/stock/status in
   │         │    │           │   │                     │   └───────────┘
   │ Connect │    │ Twilio /  │   │ Uber Direct         │
   │ + Tax   │    │ Resend    │   │ (delivery dispatch) │
   └─────────┘    └───────────┘   └────────────────────┘
                 Google Maps Platform (Places, Geocoding, Distance)
```

**Principle:** Reads go straight to Postgres via RLS-protected PostgREST. **Writes that involve money, loyalty, order state or third parties go through Edge Functions** (or `security definer` SQL functions called by them).

---

## 2. Packages

### `prime29_core`
- `Money` (int cents, add/sub/multiply, `format()`), `Percent`
- Domain models (freezed): `Restaurant`, `Location`, `Menu`, `Category`, `MenuItem`, `ModifierGroup`, `Modifier`, `CartLine`, `Cart`, `Quote`, `Order`, `OrderEvent`, `OrderStatus`, `FulfillmentMode`, `Address`, `LoyaltyProgram`, `LoyaltyAccount`, `Reward`, `LedgerEntry`, `Tier`, `Promotion`, `OpeningHours`, `DeliveryZone`
- Pure logic: cart line price estimate, modifier validation (min/max/required), opening-hours resolver (timezone-aware via `timezone` package), slot generator for scheduled orders, order status transitions map
- `AppFailure` sealed class; `Result<T>`

### `prime29_data`
- `SupabaseClient` provider, auth repository
- Repositories: `RestaurantRepository`, `MenuRepository`, `CartRepository` (local Hive/Isar or `shared_preferences` + server sync), `OrderRepository` (+ realtime streams), `LoyaltyRepository`, `PromotionRepository`, `AddressRepository`, `MerchantOrderRepository`, `MenuAdminRepository`, `ReportsRepository`
- `EdgeFunctions` client with typed request/response DTOs and idempotency keys
- `PaymentsService` wrapping `flutter_stripe` PaymentSheet / Apple Pay / Google Pay

### `prime29_ui`
Design system (see DESIGN.md): tokens, `ThemeData` light/dark, typography, motion, haptics, components, icons, illustrations, Widgetbook catalogue.

---

## 3. Database schema (Postgres)

Use `uuid` PKs (`gen_random_uuid()`), `timestamptz` everywhere, `created_at/updated_at` with trigger. Money as `integer` cents. Enums as Postgres enums.

### Identity
```sql
profiles (id uuid pk references auth.users, full_name, phone, email, birthday date,
          avatar_url, marketing_push bool, marketing_email bool, marketing_sms bool,
          sms_transactional bool, locale, created_at, updated_at)
addresses (id, user_id, label, line1, line2, city, state char(2), zip, lat, lng,
           location geography(point), instructions, dropoff_type, is_default)
devices (id, user_id, fcm_token, platform, app ('customer'|'merchant'), last_seen_at)
```

### Restaurants
```sql
restaurants (id, name, slug unique, cuisine text[], price_level smallint, logo_url,
             cover_url, brand_color, description, status ('draft'|'pending'|'live'|'suspended'),
             stripe_account_id, commission_bps int, created_at)
locations (id, restaurant_id, name, phone, line1, line2, city, state, zip, lat, lng,
           location geography(point), timezone, is_open_override ('auto'|'paused'|'closed'),
           paused_until, busy_extra_minutes, default_prep_minutes, accepts_delivery,
           accepts_pickup, accepts_curbside, scheduling_days_ahead, lead_time_minutes,
           max_orders_per_slot, auto_accept bool, auto_cancel_minutes, pay_at_store bool,
           pickup_tipping bool, rating_avg numeric, rating_count int)
opening_hours (id, location_id, weekday smallint, opens time, closes time)   -- multiple rows/day
special_hours (id, location_id, date, opens time null, closes time null, closed bool, note)
delivery_zones (id, location_id, name, area geography(polygon), fee_cents, min_order_cents,
                extra_minutes, provider ('in_house'|'doordash'|'uber'), active)
fees (id, location_id, type ('service'|'small_order'|'packaging'), mode, pct_bps, flat_cents,
      cap_cents, threshold_cents)
restaurant_members (id, restaurant_id, user_id, role ('owner'|'manager'|'staff'),
                    location_ids uuid[] null /* null = all */, pin_hash, active)
```

### Menu
```sql
menus (id, restaurant_id, name, position, active)
menu_schedules (id, menu_id, weekday, starts time, ends time)
categories (id, menu_id, name, description, position)
items (id, restaurant_id, category_id, name, description, image_path, base_price_cents,
       tax_code, calories int, calories_max int, allergens text[], dietary text[],
       badges text[], modes fulfillment_mode[], position, active, allow_notes bool)
item_location_overrides (item_id, location_id, price_cents, hidden, sold_out_until timestamptz)
modifier_groups (id, restaurant_id, name, selection ('single'|'multi'), min_select, max_select,
                 required, allow_placement bool, free_quantity int)
item_modifier_groups (item_id, group_id, position)
modifiers (id, group_id, name, price_cents, calories, is_default, position, active,
           sold_out_until)
upsells (id, restaurant_id, source_category_id null, item_id, position)
```

### Orders
```sql
carts (id, user_id, location_id, mode, scheduled_for, address_id, payload jsonb, updated_at)
orders (id, short_code text unique, user_id, restaurant_id, location_id, mode,
        status order_status, scheduled_for, promised_at, accepted_at, ready_at, completed_at,
        address_snapshot jsonb, customer_snapshot jsonb, curbside_details jsonb,
        instructions, subtotal_cents, discount_cents, delivery_fee_cents, service_fee_cents,
        other_fees_cents, tax_cents, tip_cents, total_cents, reward_redemption_id,
        promotion_id, payment_intent_id, payment_status, refunded_cents,
        delivery_provider, delivery_external_id, delivery_tracking_url, driver_snapshot jsonb,
        points_earned int, idempotency_key unique, created_at)
order_items (id, order_id, item_id, name_snapshot, unit_price_cents, quantity,
             line_total_cents, notes, modifiers jsonb /* [{group, name, price, placement}] */)
order_events (id, order_id, from_status, to_status, actor_user_id, actor_role, note, created_at)
refunds (id, order_id, amount_cents, reason, stripe_refund_id, created_by, created_at)
ratings (id, order_id unique, user_id, location_id, food_stars, delivery_thumb, comment,
         photo_path, reply, created_at)
support_tickets (id, order_id, user_id, type, message, status, resolution, created_at)
```

### Promotions & loyalty
```sql
promotions (id, restaurant_id, name, code citext null, type, value, min_subtotal_cents,
            item_ids uuid[], category_ids uuid[], modes, starts_at, ends_at, schedule jsonb,
            usage_limit, per_customer_limit, first_order_only, members_only, auto_apply, active)
promotion_redemptions (id, promotion_id, order_id, user_id, discount_cents)

loyalty_programs (id, restaurant_id unique, name, active, points_per_dollar numeric,
                  min_order_to_earn_cents, expiry_policy ('inactivity'|'rolling'),
                  expiry_months, birthday_reward_id, referral_points_referrer,
                  referral_points_referee, referral_min_order_cents, max_rewards_per_order,
                  stack_with_promos bool, point_value_millicents int)
loyalty_tiers (id, program_id, name, threshold_points, multiplier numeric, benefits jsonb, position)
rewards (id, program_id, name, description, image_path, points_cost, type
         ('free_item'|'amount_off'|'percent_off'|'free_delivery'), item_id, value,
         min_subtotal_cents, tier_id null, active)
loyalty_accounts (id, program_id, user_id, tier_id, enrolled_at, last_activity_at,
                  referral_code unique, referred_by uuid null, unique(program_id,user_id))
loyalty_ledger (id, account_id, order_id null, type ledger_type, points int /* signed */,
                status ('pending'|'available'|'reserved'|'void'), expires_at, reason,
                created_by, created_at)
-- view: loyalty_balances (account_id, available, pending, reserved, earned_12m)
```

### Ops
```sql
audit_log (id, restaurant_id, actor_user_id, action, entity, entity_id, before jsonb, after jsonb, created_at)
notifications_outbox (id, user_id, channel, template, payload jsonb, status, attempts, sent_at)
```

### Indexes & extensions
- `postgis` for `location`/`area`; GIST indexes; `ST_Covers(zone.area, address.location)` for delivery eligibility, `ST_DWithin` for pickup radius sort.
- `pg_trgm` GIN on restaurant name, item name for search.
- `pg_cron`: auto-cancel unaccepted orders, release scheduled orders to "New", loyalty expiry, tier re-evaluation, outbox retries.

---

## 4. Row Level Security (summary)

| Table | Customer | Merchant member | Public (anon) |
|---|---|---|---|
| restaurants/locations/menus/items/modifiers/hours | read live | read/write own restaurant (role-gated) | read live |
| orders, order_items, order_events | read own | read for their locations; status updates **only via function** | — |
| addresses, devices, profiles | own | — (customer snapshot is on order) | — |
| loyalty_* | read own account/ledger; read program/rewards | manage program; read accounts of own program | read program/rewards |
| promotions | read active auto-apply / validate code via function | manage own | read active |
| ratings | insert/read own; read public | read & reply for own locations | read public |
| audit_log | — | owner/manager read | — |

Helper SQL functions: `is_member(restaurant_id, min_role)`, `can_access_location(location_id, min_role)`.

---

## 5. Edge Functions (TypeScript, zod-validated)

| Function | Purpose |
|---|---|
| `quote_order` | Input: cart, mode, location, address, time, promo code, reward id, tip. Validates availability, hours, zone, modifiers; computes subtotal, discounts, fees, Stripe Tax calculation, tip, total, points to earn. Returns `Quote` + `quote_token` (signed, 5-min TTL). |
| `place_order` | Input: `quote_token`, idempotency key, payment method. Re-validates, creates `orders` (`pending_payment`), reserves reward points, creates Stripe PaymentIntent on connected account (`transfer_data.destination`, `application_fee_amount`), returns client secret. |
| `stripe_webhook` | `payment_intent.succeeded` → status `placed`, ledger `earn_pending`, notify merchant, (auto-accept). `payment_failed` → release reservation. `charge.refunded` → reconcile. `account.updated` → restaurant payout status. |
| `merchant_order_action` | accept (prep minutes) / reject (reason) / ready / picked_up / complete / cancel / adjust items. Enforces state machine & role, writes `order_events`, triggers refunds, delivery dispatch, notifications, loyalty confirm/void. |
| `customer_order_action` | cancel (if allowed), "I'm here" curbside, rate order, open support ticket. |
| `delivery_dispatch` | Create quote/delivery with DoorDash Drive / Uber Direct when order accepted; store external id, tracking URL. |
| `delivery_webhook` | Driver assigned / pickup / dropoff → map to order status `out_for_delivery` / `delivered`, update driver snapshot. |
| `loyalty_redeem_preview` | Eligible rewards for a cart. |
| `loyalty_admin_adjust` | Manager+ manual adjust with reason → ledger + audit. |
| `loyalty_jobs` (cron) | Expiry, tier evaluation, birthday unlocks, expiry warnings. |
| `send_notifications` (cron/outbox) | FCM, Twilio, Resend with templates and retries. |
| `stripe_connect_onboarding` | Create Express account + account link. |
| `menu_import_csv` | Parse & upsert menu from CSV. |
| `reports_*` | Aggregations (or SQL views/RPCs for reports). |
| `toast_*` | Toast POS integration: connect, menu sync, stock sync, order push/void, webhook, reconcile. Full spec in `docs/TOAST_INTEGRATION.md`. |

---

## 6. Pricing algorithm (server)

```
subtotal       = Σ (unit_price + Σ modifier prices) × qty      (location overrides applied)
discount       = best eligible promotion (or code) + reward value   (respect stacking rules, cap at subtotal)
delivery_fee   = zone.fee (0 if free-delivery promo/reward/tier benefit)
service_fee    = min(cap, max(flat, subtotal_after_discount × pct))
small_order    = subtotal < threshold ? fee : 0
tax            = Stripe Tax calculation on taxable lines + taxable fees (per state rules)
tip            = chosen % × subtotal (pre-discount) or custom
total          = subtotal − discount + fees + tax + tip
points_to_earn = floor((subtotal − discount) / 100 × points_per_dollar × tier_multiplier)
```
All rounding: half-up to the cent, per line.

---

## 7. Realtime

- Customer tracker subscribes to `order_events` and `orders` (filtered by `id`).
- Merchant board subscribes to `orders` filtered by `location_id` with status in active set. On reconnect, refetch full board (never trust only the stream).
- Menu: merchant edits broadcast on a `menu:{restaurant_id}` channel; customer restaurant screen refreshes item availability.
- Merchant app keeps a **foreground service / wakelock** and plays the new-order chime from a local asset; falls back to FCM high-priority push.

---

## 8. Client architecture

- **Riverpod** providers per feature: `AsyncNotifier` controllers, repositories injected via providers, `ref.watch` for streams.
- **go_router** with `ShellRoute` for bottom nav (customer) and side nav (merchant). Auth redirect guard. Deep links: `prime29://order/{id}`, `https://app.prime29.com/r/{slug}`.
- **Offline/resilience:** cart persisted locally; images cached; retry with backoff on network failures; clear offline banner.
- **Responsive merchant:** breakpoints — compact < 600, medium 600–1024, expanded > 1024. Board shows 1/2/4 columns accordingly.
- **Feature flags:** remote config table `app_config` (e.g. `curbside_enabled`, `min_app_version`). Force-update screen when below min version.

## 9. Environments & CI
- `dev` (local Supabase), `staging`, `prod` Supabase projects; Stripe test mode in dev/staging.
- GitHub Actions: analyze + test + golden tests on PR; `supabase db lint` + `supabase test db`; build iOS/Android with Fastlane on tags; deploy Edge Functions with `supabase functions deploy`.
- Flavors: `customer` dev/staging/prod; `merchant` dev/staging/prod (separate bundle ids & Firebase configs).

## 10. Security & compliance checklist
- RLS on every table + tests. No service-role key in apps.
- Stripe: PCI SAQ-A (PaymentSheet handles card data). Idempotency keys everywhere.
- Webhook signature verification (Stripe, DoorDash).
- Rate limit auth & promo-code validation.
- PII minimisation: merchants see customer first name + masked phone (Twilio proxy for calls in v1.1).
- Account deletion: soft-delete profile, anonymise orders after legal retention.
- Privacy policy & terms links in both apps; App Store privacy labels.
