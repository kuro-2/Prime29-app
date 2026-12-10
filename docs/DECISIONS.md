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
