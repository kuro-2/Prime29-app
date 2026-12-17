# DECISIONS.md

Choices made where the docs were ambiguous or the machine differed from the docs.

## Phase S — Setup (2026-12-10)
- **Project folder:** files arrived nested in `D:\Prime29-app\Prime29-app`; moved up to `D:\Prime29-app` to match CLAUDE.md §7.
- **Supabase CLI:** already installed via npm (v2.101.0), so it was not reinstalled with Scoop. Scoop is used only for the Stripe CLI.
- **PATH:** the machine PATH lacked `C:\Windows\System32` (breaks Scoop/Flutter). Added it to the *user* PATH (no admin needed).
- **Line endings:** `.gitattributes` forces LF for source files so iOS/Codemagic (macOS) builds and Dart formatting are consistent; Windows scripts keep CRLF.
- **Git identity:** repo-local `kuro-2` with the GitHub no-reply email.

## Phase P0 — Monorepo & tooling (2026-12-10)
- **Toolchain:** Flutter 3.50.2 / Dart 3.14.2. New Flutter apps use the `material_ui` package (Material split out of the SDK) and Dart 3.14's `const new(...)` constructor syntax (enforced by `very_good_analysis`).
- **Flavors (dev/staging/prod):** implemented as env files (`env/dev.json`, `env/staging.json`, `env/prod.json`, passed with `--dart-define-from-file`) and read into `AppConfig` in `prime29_core`. Native per-env bundle IDs/schemes are deferred: iOS schemes cannot be created or verified on Windows. Add them when a prod Supabase project exists and Codemagic is connected.
- **Customer app on iOS:** iPhone only (`TARGETED_DEVICE_FAMILY = 1`), portrait. Merchant app is universal (iPad priority) with all orientations.
- **Entitlements:** customer = Push, Sign in with Apple, Apple Pay (`merchant.com.prime29`), Associated Domains (`applinks:app.prime29.com`). Merchant = Push, Sign in with Apple. These capabilities must be enabled on the App IDs in the Apple Developer portal before the first TestFlight build.
- **Merchant background audio** (`UIBackgroundModes: audio`) is not declared yet; add it in P6 together with the new-order chime, to avoid App Review rejection for an unused mode.
- **Android release signing:** `android/key.properties` (git-ignored) locally, or Codemagic's `CM_KEYSTORE_*` env vars in CI; falls back to debug keys when neither exists.
- **CI:** GitHub Actions runs format/analyze/test on every push and PR. Codemagic (`codemagic.yaml`) builds iOS → TestFlight and Android → Play internal on every push to `main`; CI writes `env/ci.json` from the `prime29_env` variable group.
- **Generated code** (`*.g.dart`) is committed so a fresh checkout analyzes cleanly; CI regenerates it anyway.

## P1 — Design system

- **Icons:** `phosphor_flutter` 2.1.0 (latest) does not compile on Flutter 3.50 because `IconData` is now a `final` class. We bundle `Phosphor.ttf` and `Phosphor-Fill.ttf` (MIT) inside `prime29_ui` and expose plain `const IconData` values in `Prime29Icons`. Feature code never touches the font directly.
- **Goldens:** alchemist CI goldens only (text drawn as blocks), so snapshots are identical on Windows and Linux CI. Each sheet covers light/dark × 100%/200% text. Goldens pump a fixed 3 frames because breathing and spinner animations never settle.
- **Maps in the design system:** `ZoneMapEditor` takes a `mapBuilder`; Google Maps lives in the merchant app, not in `prime29_ui`.
- **Widgetbook** (`packages/prime29_ui/widgetbook`, web, workspace member): Widgetbook 3.25 uses the legacy `package:flutter/material.dart`, which is a separate library from `material_ui` in Flutter 3.50, and its default `WidgetsApp` builder asserts. The catalog therefore supplies a material_ui `MaterialApp` as `appBuilder` and a generic `ThemeAddon<ThemeData>` for light/dark. Run it with `flutter run -d chrome` from that folder.

## P2 — Database & auth

- **No client writes to orders, ledger or outbox.** Customers and merchants only read these through RLS. Every state change goes through Edge Functions (service role) or narrow `security definer` functions.
- **Staff-level actions are functions, not row policies.** A row policy grants every updatable column, so `set_location_busy`, `set_item_sold_out` and `set_modifier_sold_out` check `can_access_location`/`is_member` and touch one field each. Price and settings edits need a manager.
- **Column grants** stop clients editing server-owned columns: `restaurants.commission_bps` / `stripe_account_id`, `locations.rating_*`, rating stars (merchants may only write `reply`), and `restaurant_members.pin_hash` (not even selectable).
- **Code promotions are not readable** by customers. Only auto-applied, code-less offers are public, and codes are validated server-side in `quote_order` (P4).
- **Ledger is append-only** via a trigger that rejects UPDATE/DELETE for every role. `loyalty_balances` is a `security_invoker` view.
- **Local stack ports** are moved to 5542x because another project's Supabase stack on this machine uses the defaults.
- **Seed users** (`*@prime29.test`, password in `supabase/seed.sql`) exist only for local/dev testing. Item photos are storage paths in `restaurant-media`; real photography is still to be uploaded.
- **Hosted seeding** is not run automatically (SETUP rule: ask first). Migrations are pushed with `supabase db push`.
- **Local stack workaround:** Supabase CLI 3.6 pins `postgrest:v17.1`, which no registry has yet. Locally, `postgrest/postgrest:v16.8` is tagged under that name. Tests run with `supabase start -x postgrest,studio,logflare,vector,imgproxy,supavisor,edge-runtime,postgres-meta --ignore-health-check`, then `supabase test db`. `[inbucket]` in config.toml was renamed `[local_smtp]` for CLI 3.x.

## P3 — Customer browse & cart

- **No Maps key → demo addresses.** Without `GOOGLE_MAPS_API_KEY` the address sheet offers three demo addresses (Hoboken, Brooklyn, Austin) and "Use my location" snaps to the nearest one, so every screen runs on seed data.
- **Client totals are estimates only.** The cart shows item estimates and "Fees & estimated tax — At checkout"; the real numbers come from `quote_order`.
- **Google sign-in client IDs** are dart-defines (`GOOGLE_IOS_CLIENT_ID`, `GOOGLE_WEB_CLIENT_ID`); the button hides when they are missing.
- **Home header** is a pinned `SliverPersistentHeader` that collapses to a compact row, so it never overflows at large text sizes.

## P4 — Pricing, checkout & payments

- **Quote token.** `quote_order` signs `{hash(input), user, total}` with HMAC-SHA256 (`QUOTE_SIGNING_SECRET`, falling back to the service-role key) for 5 minutes. `place_order` re-prices; if the total moved or the token expired it returns 409 with the new quote and the app shows a "Your total changed" dialog.
- **One promo per order.** The entered code wins if valid, else the best automatic offer. A reward stacks with a promo only when `loyalty_programs.stack_with_promos`; otherwise the reward (an explicit choice) wins.
- **Tax.** Stripe Tax when `STRIPE_SECRET_KEY` is set; otherwise (and if Stripe Tax errors) a per-state estimate, stored as `orders.tax_source = 'estimate'` and labelled "Estimated tax". Orders are never blocked on the tax service.
- **Money flow.** Destination charge on the restaurant's Express account. `application_fee = commission on food after discounts + service fee + tax` (platform remits tax as marketplace facilitator) `+ delivery fee and tip` for third-party couriers (the platform pays them). In-house delivery and pickup tips go to the restaurant in full.
- **Dev payments.** With no Stripe key and `APP_ENV != prod`, `place_order` marks the order paid as a simulated payment (`orders.simulated_payment = true`) so the whole flow runs end to end. In prod it refuses with a friendly message.
- **Failed payments.** A declined card can be retried inside PaymentSheet, so only `payment_intent.canceled` fails the order and releases the reserved reward points.
- **Loyalty enrolment** happens on the first order at a restaurant. Earned points are `earn_pending` until the order completes (P5/P8).
- **Receipt email** is queued in `notifications_outbox` (`template = 'receipt'`) by `mark_order_paid`; the sender runs in P5.
- **Pay at store** is not offered in v1 checkout.
- **Android** uses `FlutterFragmentActivity` and MaterialComponents themes, as `flutter_stripe` requires.

## P5 — Order lifecycle & tracking

- **State machine lives in SQL** (`transition_order`, `order_transition_allowed`) so every caller (merchant/customer functions, auto-cancel, refunds) gets the same rules and side effects in one transaction: `order_events` row, loyalty confirm/void/capture/release, a queued refund for cancelled paid orders, and a customer push.
- **Who can do what:** staff accept/reject/advance orders; cancelling after acceptance and partial refunds need a manager (checked in `merchant_order_action` via `member_role_for`). Guests can cancel only while the order is `placed`.
- **Refunds are a queue** (`refunds.status = pending`). They're processed immediately after a reject/cancel and retried by `order_jobs` (up to 8 attempts). Stripe refunds reverse the transfer and application fee. Simulated dev payments refund instantly.
- **Auto-cancel** runs every minute in pg_cron (pure SQL). The clock starts at the `placed` event; scheduled orders get the window from `scheduled_for − prep`.
- **Notifications outbox:** `order_jobs` claims messages with a 2-minute lease (`claim_outbox`, `skip locked`) and sends push (FCM HTTP v1), email (Resend) and SMS (Twilio, only with `profiles.sms_transactional` opt-in). Unconfigured channels are marked `skipped` instead of failing. Merchant pushes are time-sensitive with a custom sound.
- **Scheduling `order_jobs`:** pg_cron + pg_net call the function every minute, but only once two Vault secrets exist. Set them once per project:
  `select vault.create_secret('https://<ref>.supabase.co', 'project_url'); select vault.create_secret('<random>', 'cron_secret');` and `supabase secrets set CRON_SECRET=<same random>`.
- **Push permission** is requested right after the first order is placed (not at launch). Firebase is configured from dart-defines (`FIREBASE_API_KEY`, `FIREBASE_PROJECT_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_ANDROID_APP_ID`, `FIREBASE_IOS_APP_ID`), so no `google-services.json` is committed. Without them push is a no-op.
- **Tracker** = initial fetch + Realtime stream of the `orders` row (RLS applies), keyed only by the order id in the route, so it survives restarts and opens from a push tap. A 30-second ticker keeps "in N min" fresh.
- **Map area:** without a Maps key the tracker shows the store/destination card with Directions (Apple Maps on iOS, Google Maps elsewhere) and the courier's live tracking link when a delivery provider gives one.
- **Reorder** re-adds lines from the order snapshot (which now stores modifier and group ids). Prices are re-quoted at checkout.
- **Ratings and support tickets** are inserted directly under RLS (the policies were tested in P2). The location rating aggregate updates by trigger.

## P6 — Merchant: onboarding, live orders, menu

- **Layout:** at ≥ 720 px the app uses SideNav (collapsed under 1100 px) and the board shows New / Preparing / Ready columns. At ≥ 1100 px (iPad landscape, desktop web) the order detail opens as a right-hand panel. Phones get a bottom nav and one lane at a time, with the detail as a pushed page. P6 has three destinations (Orders, Menu, More); P7–P10 add Promotions, Rewards, Customers, Reviews, Reports and Settings.
- **Board data:** the first load (with items) is merged with Realtime `orders` rows (RLS-scoped, last 200 for the location). Items are fetched once per new order. Lanes, countdowns and the Later tray are pure functions (`Board`). Scheduled orders move from Later to New at `scheduled_for − default prep`, driven by a 20-second ticker.
- **Chime:** a synthesized two-tone WAV (`assets/sounds/new_order.wav`, original) loops while any New order or curbside arrival is unacknowledged. Opening the order acknowledges it. Sound on/off, volume and keep-awake are per-device settings (More). Browsers block audio until the first tap, so the banner is the fallback there.
- **Staff PIN:** bcrypt in `restaurant_members.pin_hash` (never selectable); `check_pin` and `set_my_pin` are RPCs. The server always enforces the **signed-in account's** role. A PIN switch can only *narrow* what the UI offers (effective role = lower of account and PIN). A shared kitchen tablet should therefore be signed in with a staff or manager account.
- **Onboarding:** `create_restaurant` (slug from the name, creator becomes owner, draft status) → location → hours → service modes and prep → radius delivery zone (`upsert_radius_zone`, PostGIS buffer in miles) → Stripe Express → menu → go-live checklist. **Submit for review** sets `pending`; a platform admin (`app_metadata.platform_admin`) approves with `set_restaurant_status`. Without a Maps key, the address step accepts typed coordinates. The loyalty template step is added in P8.
- **Menu:** all edits go straight to the tables under RLS (managers). Staff can only 86 items and options, via the existing SQL functions. "Until tomorrow" = 4 AM next day. "Indefinitely" is stored as 2999-12-31, and the data layer maps Postgres `infinity` (used by the seed) to the same value, because Dart can't parse `infinity`. **This fixed a customer-app crash on menus with an indefinitely-sold-out item.**
- **Real time:** the customer restaurant page subscribes to its restaurant's `items`, its location's `item_location_overrides` and its `locations` row, and refreshes on any change (menu edits, 86, pause/busy). The merchant editors refresh on any menu change.
- **Photos:** center-cropped to 4:3 and resized to ≤ 1200 px JPEG in an isolate before upload to `restaurant-media/<restaurant>/items/`. There's no manual crop UI in v1.
- **CSV:** columns `menu, category, item, description, price, calories, allergens, dietary, badges, active` (lists separated with `|`). Rows are upserted by menu/category/item name. Bad rows are skipped and reported with line numbers.
- **Adjust** = partial refund (`merchant_order_action` `refund` with amount and reason "Removed …"), manager-only, like Cancel after acceptance. Printing is v1.1 (PRD), so there's no Print button yet.

## P7 — Store settings, delivery & promotions

- **Settings live under More → Store** (managers and owners): Hours (regular + holidays/special days), Ordering (modes, prep, scheduling, auto-cancel, auto-accept, throttling, pickup tips), Fees, Delivery zones, Promotions. Pages are pushed routes (iOS swipe-back).
- **Hours editor:** the merchant app uses `prime29_ui`'s `HoursEditor` through a thin adapter (`WeeklyHours`) that maps its Monday-first grid to stored `opening_hours` (0 = Sunday).
- **Throttling:** `slot_is_full(location, at)` counts live and paid orders in the same 15-minute slot (scheduled time, else placement time). `quote_order` blocks with code `busy` ("very busy right now, schedule for later").
- **Auto-accept** (was stored but never acted on): ASAP orders are accepted with default prep plus busy minutes as soon as payment clears (Stripe webhook, or the dev simulated-payment path). Then the usual after-transition hooks run. Scheduled orders stay for staff.
- **Delivery zones:** draw a polygon (tap to add corners, drag to move) or set a radius. `upsert_polygon_zone` validates the shape (≥ 3 points, not self-crossing) and `location_zones` returns outlines. With a Maps key the editor uses Google Maps. Without one it shows a plotted grid in miles around the store, so zones can be drawn and tested with no keys. Existing zones open in polygon mode, because radius zones are stored as polygons.
- **Maps keys stay out of git:** Android reads `MAPS_API_KEY` from git-ignored `android/local.properties` or the `MAPS_API_KEY`/`GOOGLE_MAPS_API_KEY` env var. iOS reads Info.plist `GMSApiKey = $(MAPS_API_KEY)`; Codemagic passes it from `GOOGLE_MAPS_API_KEY`. Web injects the Maps JS at runtime from the `GOOGLE_MAPS_API_KEY` dart-define (`mapsReadyProvider`).
- **Delivery providers** sit behind `_shared/delivery` (`DeliveryProvider` interface):
  - **DoorDash Drive v2** is implemented: DD-JWT-V1 signing, create/cancel, webhook auth via the portal's Authorization header, status mapping.
  - **Uber Direct** is listed as "coming soon".
  - Dispatch happens on **accept** (DoorDash times pickup from `pickup_time`). Cancel or reject cancels the courier.
  - Without DoorDash keys in dev, third-party zones use a **simulated courier**. Drive it by POSTing to `delivery_webhook` with `x-simulated-delivery: $DELIVERY_WEBHOOK_SECRET`. It is never used when `APP_ENV=prod`, where a missing key means the order falls back to in-house.
  - Courier updates go through `apply_delivery_update`: `picked_up` → out for delivery, `delivered` → delivered. The driver snapshot is merged, not replaced.
  - A failed request shows "Courier request failed — Request again" on the board (`delivery_dispatch`) and writes an audit row.
- **Customer tracker:** when the courier reports a position and a Maps key is configured, a live map shows driver, store and destination (updates arrive with the order over Realtime). Otherwise it keeps the card with the provider's live tracking link.
- **Promotions:** CRUD under RLS for managers. Validation lives in `PromotionDraft` (unit-tested). Codes are upper-cased and unique per restaurant; a duplicate shows "Another offer already uses that code." Performance comes from `promotion_stats` (redemptions, discount cost, revenue of non-cancelled orders; all time).

## P7.5 — Toast POS

- **Off until switched on.** Everything runs only when `TOAST_ENABLED=true` and credentials are set (or `TOAST_API_HOST=mock` for the built-in fake Toast in `_shared/toast/mock_server.ts`). When it's off, the outbox still records jobs for Toast-linked stores, so nothing is lost if Toast is switched on later. Setting the secrets needs no code changes.
- **One place for API paths** (`_shared/toast/paths.ts`). A few prefixes came from the API reference naming but aren't confirmed in the guide: `/orders/v2/prices`, `/menus/v3/metadata`, `/config/v2/*`. These are checked during the sandbox run.
- **GUID mapping table instead of columns.** `toast_entity_map(location, entity, toast_guid → prime29_id)`, because a franchise shares one Prime29 menu across stores that each have their own Toast GUIDs. Items are matched across stores by Toast `multiLocationId`. The first linked store is the "primary": its menu shapes the shared menu, and other stores only add location price overrides.
- **Read-only menu.** The `guard_toast_menu` trigger refuses edits to Toast-owned fields (name, price, active, modifier prices and limits) from app users (SQLSTATE 22023, "Managed in Toast…"). Photos, badges and descriptions stay editable. Sync functions run as the owner and pass.
- **Outbox.** Payment adds a `create_order` job; cancelling adds a `void_order` job, or drops the create if it was never sent. Retries back off at 30 s, 1 m, 2 m, 5 m and 10 m. On the 6th failure the job is `dead`, the order is flagged `failed`, owners and managers get a push and an email, and an audit row is written. A 30 s cron runs the worker, and it also runs right after payment. Managers can **Retry** or **Mark entered in Toast**.
- **No duplicate tickets.** Order, check and selection `externalId`s are derived from our order id, and Toast rejects duplicates. A retry first looks the order up via `ordersBulk` (Toast has no lookup by externalId), and a "duplicate externalId" error is treated as success once the existing order is found.
- **Money.** Promos and rewards are sent as open discounts and fees as open service charges, in dollars. Payment is one `OTHER` payment ("Prime29 App") with the amount excluding tip, plus `tipAmount`. After creation the Toast check total plus tip is compared with what we charged; a gap over 1¢ emails owners (`merchant_pos_totals_mismatch`). Nightly `toast_reconcile` repeats this for the whole day.
- **Quotes.** For live or testing Toast stores, `quote_order` calls Toast `/prices` and uses Toast's tax (`tax_source='toast'`, `pricing_source='toast'`). Item prices already equal Toast's because the menu is synced from Toast. Any failure falls back to the internal quote; checkout is never blocked.
- **Notes.** Toast has no confirmed order-note field. Item notes, half-pizza placements and unmapped options become per-item `SPECIAL_REQUEST` modifiers. Order instructions and curbside car details become an "ORDER NOTE" special request on the first item. The tab name carries "Prime29 – First L. #CODE".
- **Status back from Toast** happens only when the location's kitchen runs on Toast (`kitchen_source='toast'`), via webhooks plus a 30 s polling fallback. Selections SENT → preparing, all READY → ready, delivery PICKED_UP or DELIVERED → out for delivery or delivered. A void is always applied. A closed or paid Toast check does **not** mean picked up, because our prepaid orders close immediately.
- **Webhooks.** A single `toast_webhook` endpoint receives everything. The signature is checked with that category's secret as an HMAC of the body plus a timestamp. Because the docs don't pin which timestamp, the body alone, body plus envelope timestamp, and body plus header timestamp are all accepted, each still requiring the secret. Events are deduped by GUID in `toast_webhook_events`.
- **Deferred to the sandbox run:** a live "send test order" button, which needs real credentials (the mock covers it in tests), and the franchise admin bulk view UI, which comes in P9. The `toast_admin_overview()` SQL already exists.

### Toast go-live runbook (per store)
1. Set secrets: `TOAST_ENABLED=true`, `TOAST_API_HOST`, `TOAST_CLIENT_ID`, `TOAST_CLIENT_SECRET`, and the four `TOAST_WEBHOOK_SECRET_*`. Deploy the `toast_*` functions.
2. In Toast Web: enable the Prime29 integration for the restaurant. Create the "Prime29 App" alternate payment type, two open discounts (Promo, Reward) and open service charges (Delivery fee, Service fee).
3. Merchant app → More → Toast POS: paste the restaurant GUID → Link. Edit mapping → pick each entity → Save. Sync menu now.
4. Set **Testing**, place an app order, and check it prints with the right totals. Void it in Toast.
5. Set **Live**. Choose where the kitchen runs (Prime29 board or Toast KDS).
6. Watch the health panel for the first day. The nightly reconcile emails owners about any gaps.

## P8 — Loyalty

- **Balance can go negative after a refund.** When a refunded order's points were already spent, the proportional `earn_void` still posts. `loyalty_spendable` stops redemptions until the balance is positive again. We never take a reward back.
- **Birthday points expire** through `loyalty_ledger.expires_at` (gift lapses after 30 days); `loyalty_daily()` posts the `expire` row. A birthday is only honored once it has been on file 30+ days (`profiles.birthday_set_at`), once per year, Feb 29 → Feb 28 in non-leap years, using the America/New_York date.
- **Tiers use qualifying points in the last 12 months** (`loyalty_qualifying_points`). Upgrades are immediate; downgrades get a 30-day grace (`tier_grace_until`) with a notice. The merchant preview shows the base rate and the top tier's rate on a $25 order only — an approximation of the server rule.
- **Same-device referral check** uses `device_sightings` (append-only history of which user held which push token), because `devices` is unique on `(fcm_token, app)` and only keeps the latest owner.
- **Card fingerprint** (`orders.card_fingerprint`, from the Stripe charge in `stripe_webhook`) blocks referral payouts when the friend paid with the referrer's card.
- **Velocity flag:** 4+ reward reservations in 24 h pauses the account (`flagged_at`); quotes say "Rewards are paused…" and a manager clears it from Members.
- **Daily earn cap and bonus events** are applied in `quote_order` (`loyaltyEarn`), never on the client. The merchant screen mirrors only the base formula for its preview.
- **Onboarding** offers a template (Classic / Generous / Simple / Not now). Revisiting the step never resets an existing program; "Reset from a template" in More → Loyalty asks first and keeps rewards and balances.

## P9 — Customers, reviews, support, reports, staff, admin

- **"Sales" in reports = food & drink after discounts** (`subtotal - discount`) on paid, non-cancelled orders. Tax, tips and fees are shown separately; cancelled orders count toward the cancellation rate only. Times use the location's timezone (or the first location's for "all locations").
- **Every report number comes from SQL** (`report_dashboard`, `report_orders`); the app only formats it. Deltas compare with the previous period of equal length.
- **"Issue credit" (PRD §5.8) is done as points or a refund.** There's no store-credit wallet in v1: a wallet is another money ledger to reconcile with Stripe and Toast. Revisit if operators ask.
- **Support refunds go through `merchant_order_action` (Stripe) first; then `resolve_ticket` records what was refunded since the ticket opened by reading the `refunds` table**, so the app can't overstate it. Merchants can't update tickets directly any more (RPC only).
- **Public review replies are v1.1** (PRD). The feed, filters and summary ship now; the `review_replies` flag is off.
- **Staff invites** are joined automatically on sign-in, but only for a *verified* email (`auth.users.email_confirmed_at`), so nobody can claim an invite by signing up with someone else's address. Managers can invite and set PINs for staff; only owners invite managers/owners or change roles. Owners can't demote themselves.
- **Price changes are audited by trigger** (items, modifiers, location overrides), including Toast syncs (actor shows as "System").
- **Platform admin** = `app_metadata.platform_admin = true` (only settable with the service key). `/admin` is a route in the merchant web app; every admin RPC re-checks the claim, and `merchant_order_action` lets admins refund any order.
- **Feature flags** live in `feature_flags` (readable by everyone, writable by admins). `min_app_version` drives force-update (P10).

## P10 — Privacy, force update, analytics

- **Account deletion keeps orders, anonymised.** Restaurants need past orders for tax and accounting, so `anonymize_user_orders` strips name, phone, street, curbside details and instructions (city/state/ZIP stay for sales-tax records) and unlinks the order. Everything else (profile, addresses, devices, loyalty, ratings, tickets) is deleted with the auth user, and the Stripe customer (saved cards) is deleted too.
- **Deletion is blocked** while an order is in progress, or when the user is a restaurant's only owner (they must hand over first).
- **Data export** is the `export_my_data()` RPC; the app shares it as a JSON file.
- **Force update** uses the `min_app_version` flag: `{"ios": <build>, "android": <build>, "ios_url"?: ..., "android_url"?: ...}`, compared with the platform build number. A missing payload or a failed lookup never blocks anyone; web is never blocked.
- **Analytics** goes straight to PostHog's capture API (no native SDK, no ATT prompt needed): only the Supabase user id or a random install id, never names, emails, phones or addresses. Without `POSTHOG_KEY` nothing is sent. Events: view_item, add_to_cart, begin_checkout, purchase, reward_redeemed.
- **Legal pages** are linked at prime29.com/legal/privacy and /terms; those pages must exist before launch.


## Redesign — "Pip" design system (Dec 2026)

- **Adopted the client's QSR "Pip" design system** (folder "QSR food ordering design system") for both apps; DESIGN.md has a new top section that supersedes the old colours/type/shapes. Brand name stays **Prime29** (the design's "Pip's" is the placeholder brand); Pip stays as the mascot.
- **Token aliasing instead of renaming:** design names (`magenta`, `blush`, `plum`, `accent`, `success`) were added to `Prime29Colors` and the long-standing names (`tomato`, `surfaceSunken`, `basil`…) map onto them, so every existing screen switched palette without touching feature code.
- **Fonts:** Fraunces/Geist replaced by Baloo 2 + Nunito Sans (OFL, bundled, downloaded from google/fonts with the user's approval).
- **Multi-restaurant kept.** The design is a single-store app; its home layout became our Home (offers, categories, restaurants) and its menu grid became the restaurant page. Pickup method "Counter / Curbside / Drive-thru" is not in the data model, so the bag's chooser is Pickup / Delivery.
- **Nav:** Menu, Bag, Orders, Rewards, Account. Search moved to the home search pill (the Search branch still exists for deep links); Bag and Account tabs push their screens.
- **Bag bar nudge** shows the restaurant's next offer threshold ("Add $x to unlock …") from the active offers; it's an estimate — the server still decides at checkout.
- **Kitchen tickets get one-tap actions** on the board (Accept uses the store's default prep time + busy minutes); rejecting, adjusting and custom prep times stay in the order detail panel.
- **Widget tests run with reduced motion** (helpers.usePhone), because Pip idles forever otherwise and pumpAndSettle would never settle.

## Redesign — Prime Concepts Detroit (Dec 2026, second)

- **The customer app is now the Prime Concepts Detroit (PCD) app** from the client's design project and PDF: Home reel, Reserve, Order, The Edit, The Cut, Wallet, Profile, Prima concierge. DESIGN.md's top section describes it; the Pip section is kept as history. Bundle IDs, Supabase project and repo name are unchanged.
- **Real where a backend exists:** ordering, checkout (Stripe), order tracking, ratings and help tickets, points (loyalty ledger), sign-in, profile, notification consent, data export and account deletion all use the existing Supabase/Edge Function paths. No new migrations (CLAUDE.md §5 asks for confirmation before schema changes).
- **Reservations don't reach the restaurants yet** (no OpenTable/Resy/SevenRooms integration). The booking screens, confirmation, calendar (.ics) and cancellation all work locally; wiring a reservations provider is a follow-up.
- **No charges outside checkout:** gift-card purchase, Scan Receipt to Pay, Add to Apple Wallet and gift-card balance are honest "coming soon" sheets ("You haven't been charged").
- **Prima, the concierge, answers on the device** from keyword rules over the venue catalog (`concierge_brain.dart`) and hands off to booking, ordering, events, gift cards or a phone call. Nothing is sent to an AI service.
- **Private-event inquiries and job applications open the guest's mail app** (events@ / careers@primeconceptsdetroit.com) with the form filled in; nothing is stored server-side.
- **Venue content** (names, addresses, hours, dress codes, events, Edit stories, specials, event spaces) is a static catalog in `pcd_content.dart` from the design. The Order tab still lists the restaurants in Supabase (seed: Tony's Pizza, Smash Shack, Casa Verde) until PCD menus are loaded.
- **Performance on phones:** one video controller (visible slide only, muted, paused off-screen and in the background), posters under reduce motion, images decoded at drawn width, no blur, no shadows in lists. The three clips are 2.2 MB together; all PCD images and video are 5.1 MB.
- **Web preview** uses hash URLs (`/#/reserve`). In phone-size emulation Flutter's mobile accessibility overlay takes mouse clicks; real touch works.

## Experience tables (migration 17)

- **Reservations, the Socials RSVP, The Cut membership and member profiles now live in Supabase** (`reservations`, `event_rsvps`, `memberships`, `member_profiles`, `membership_invites`), each with RLS and pgTAP tests (`supabase/tests/database/experience.test.sql`). The phone keeps a cached copy for instant display; signing in loads the account's copy. Review dismissals and concierge chats stay on the phone only.
- **Booking and RSVPs need an account.** A guest who isn't signed in is sent to sign-in first ("so your table is saved to your account").
- **Bookings can't be edited, only cancelled** (`cancel_reservation()`); "Modify" cancels and rebooks. Inserts must be booked, in the future (up to 180 days) and for yourself; the member table card needs an active membership.
- **Venue and event ids are the app's catalog ids** (text), since PCD venues aren't restaurant rows yet. The Cut. Socials (`socials-*`) is enforced as members-only by a check constraint plus the RSVP policy.
- **Memberships are only created by `redeem_membership_invite(code)`**: the code must exist, be unexpired, have uses left and (for real invites) match the guest's verified email. Members can read their membership but not write it. Every activation is audited.
- **Dev demo invite:** `CUT2026` (shared, no email) is in `seed.sql`; test builds show it on the Activate screen. Production invites must name the guest's email. Points shown on The Cut are the real loyalty balance; "every 2,500 points earns a $250 credit" is display copy until the loyalty program is configured that way.
- **Member preferences save automatically** 0.8 s after the last change (one write per burst of taps).
- **CCPA:** `export_my_data()` now includes an `experience` section; all five tables cascade on account deletion.
