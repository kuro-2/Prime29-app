# BUILD_PLAN — Phased plan with prompts for Claude Code

Work **one phase at a time**. Each phase ends with: `dart format . && flutter analyze && flutter test` green, `supabase test db` green, and a short demo note in `docs/DECISIONS.md`.

Paste the **Prompt** block into Claude Code to start each phase.

---

## S — Machine setup (do first)
**Deliverables:** everything in `docs/SETUP.md`: tools installed on Windows, Flutter + Android toolchain, VS Code extensions, `D:\Prime29-app` connected to `kuro-2/Prime29-app` and first push done, Supabase CLI logged in and linked to `pbnqaeatmpnbpsjtpxzi`, verification checklist passing.

> **Prompt:** Read CLAUDE.md and docs/SETUP.md. Set up my Windows machine and this project by following docs/SETUP.md step by step. Check what is already installed first. Stop and tell me exactly what to do whenever you need me (admin prompt, restart, browser login, Android Studio clicks). Never show or commit my secrets. Finish by running the §8 verification checklist and showing me the results.

---

## P0 — Monorepo & tooling
**Deliverables:** pub workspace with `apps/customer`, `apps/merchant`, `packages/prime29_ui|core|data`; flavors (dev/staging/prod); `very_good_analysis`; build_runner; env loading via `--dart-define-from-file`; Sentry init; GitHub Actions CI; **`codemagic.yaml`** building iOS (TestFlight) + Android (Play internal) for both apps; iOS & Android bundle IDs, permissions and entitlements scaffolded; `supabase init`.

> **Prompt:** Read CLAUDE.md and all files in docs/. Then do phase P0 from docs/BUILD_PLAN.md: set up the pub-workspace monorepo exactly as described in CLAUDE.md §3, with flavors, lints, codegen, env files (`env/example.json`), Sentry bootstrap, and a CI workflow. Both apps should launch to a placeholder screen. iOS is the priority platform: scaffold the iOS projects fully (bundle IDs, deployment target, entitlements, Info.plist strings) and add codemagic.yaml. Android must be fully configured too. Show me the plan first, then implement, then commit and push to origin main.

## P1 — Design system (`prime29_ui`)
**Deliverables:** tokens (colour light/dark, type, spacing, radius, elevation, motion, haptics) as `ThemeExtension`s; `Prime29Theme`; bundled fonts (Fraunces, Geist, Geist Mono); Phosphor icons; all components in DESIGN.md §7 (customer set first); motion helpers (`PressScale`, `RollingNumber`, `FlyToCart`, `ShakeOnError`, `FadeUpStagger`); contrast unit test; Widgetbook; golden tests.

> **Prompt:** Do phase P1. Implement `packages/prime29_ui` strictly from docs/DESIGN.md — every token, both themes, and every component in §7 (customer components first, merchant components after). Include the signature motions from §6.2 as reusable widgets, honour reduce-motion, and add a Widgetbook app plus golden tests (light/dark, 100%/200% text). No feature code yet.

## P2 — Database & auth
**Deliverables:** migrations for full schema in ARCHITECTURE.md §3, enums, triggers, PostGIS/pg_trgm/pg_cron, RLS policies + helper functions + pgTAP tests, Supabase Auth (Apple, Google, phone OTP, email), `seed.sql` with 3 restaurants (pizza, burgers, Mexican), 2 locations each, full menus with modifiers & photos, hours, zones, loyalty programs, rewards, promos, demo customer & merchant users.

> **Prompt:** Do phase P2. Write Supabase migrations for the complete schema in docs/ARCHITECTURE.md §3 with RLS per §4 and SQL tests for every policy. Add realistic seed data as described in BUILD_PLAN P2. Then add `prime29_core` freezed models and `prime29_data` repositories for reading restaurants, menus, and auth. Show me the migration plan before writing SQL.

## P3 — Customer: browse & cart
**Deliverables:** welcome/location, auth (guest-first), fulfillment header (Delivery/Pickup/time), Home, Search & filters, Restaurant page with scroll-synced tabs, Item sheet with modifier validation & pizza placement, floating cart bar, Cart with local persistence & server sync, opening-hours & delivery-zone eligibility.

> **Prompt:** Do phase P3 for apps/customer: screens 8.1–8.5 from docs/DESIGN.md and features 4.1–4.5 from docs/PRD.md, using only prime29_ui components and seed data. Include the add-to-cart motion, Hero item transition and category tab sync. Write unit tests for modifier validation and cart pricing estimates.

## P4 — Pricing, checkout & payments
**Deliverables:** Edge Functions `quote_order`, `place_order`, `stripe_webhook`, `stripe_connect_onboarding`; Stripe Tax; promotions & reward application in quote; checkout screen; PaymentSheet + Apple Pay + Google Pay; idempotency; price-change diff dialog; receipt email.

> **Prompt:** Do phase P4. Implement the server pricing algorithm in docs/ARCHITECTURE.md §6 inside `quote_order`, then `place_order` with Stripe Connect destination charges and application fees, the Stripe webhook, and the customer checkout screen (DESIGN.md 8.6). Money is integer cents everywhere. Add Deno tests for pricing edge cases (promos, rewards, min order, free delivery, tax, rounding). Use Stripe test mode.

## P5 — Order lifecycle & tracking
**Deliverables:** state machine (PRD §7) enforced in `merchant_order_action` / `customer_order_action`; `order_events`; Realtime tracker screen (8.7) with confirmation moment; push notifications (FCM) + outbox; auto-cancel cron; curbside "I'm here"; Orders history, receipt, reorder, rating, support tickets.

> **Prompt:** Do phase P5: the order state machine, order action Edge Functions, notifications outbox with FCM, and the customer tracker, orders history, reorder, rating and help flows. The tracker must update live via Realtime and survive app restarts.

## P6 — Merchant: onboarding, live orders, menu
**Deliverables:** merchant auth + roles + staff PIN; restaurant onboarding wizard incl. Stripe Express; responsive shell (SideNav/bottom nav); Orders board with chime, wakelock, accept/reject/ready/complete, adjust & refund, pause/busy mode, Later tray; Menu manager (tree, editor, modifier library, sold-out toggles, schedules, CSV import/export, image crop/upload).

> **Prompt:** Do phase P6 for apps/merchant following PRD §5.1–5.4 and DESIGN.md §9.1–9.2. The orders board must work on iPad landscape, Android tablet and Chrome; new orders must chime until acknowledged. Menu changes must reflect in the customer app in real time.

## P7 — Store settings, delivery & promotions
**Deliverables:** hours & special hours editor, fulfillment settings, throttling, fees, delivery zone map editor (polygon/radius), DoorDash Drive (and/or Uber Direct) integration via `delivery_dispatch` + webhook with driver tracking on the customer map; Promotions CRUD + performance.

> **Prompt:** Do phase P7: store settings (PRD §5.5), delivery zone editor, delivery provider integration behind an interface (start with DoorDash Drive sandbox), driver tracking in the customer tracker, and promotions (PRD §5.6).

## P7.5 — Toast POS integration
**Deliverables:** everything in `docs/TOAST_INTEGRATION.md`: migration, `_shared/toast` client/mapper/mock server, all `toast_*` functions, outbox worker, webhook endpoint, Toast-aware quoting, Toast status mapping, menu read-only rules, Integrations → Toast screens, health panel, admin bulk view, tests, and the go-live runbook. Must be fully working against the mock server with `TOAST_API_HOST=mock`.

> **Prompt:** Do phase P7.5: build the Toast POS integration exactly as specified in docs/TOAST_INTEGRATION.md. Read the official Toast docs at doc.toasttab.com for the exact request/response fields, and download the OpenAPI specs for contract tests. Make it fully testable with a mock Toast server now, so that when I give you real credentials the only steps are setting secrets and linking stores. Never commit Toast secrets.

## P8 — Loyalty
**Deliverables:** ledger functions (earn pending/confirm/void, reserve/capture/release, expire, adjust, bonus, birthday, referral); tier evaluation & expiry cron; customer Rewards tab (8.8) with loyalty cards, catalog, activity, referral share; redeem in cart/checkout; merchant Loyalty settings with live preview, templates, manual adjust, liability report; anti-fraud guards.

> **Prompt:** Do phase P8: the full loyalty system per PRD §6. All point changes are ledger rows written only by SQL functions/Edge Functions. Build the customer Rewards tab and merchant Loyalty settings with the live preview. Add tests covering refunds, partial refunds, cancellations, expiry, tier up/down and referral abuse.

## P9 — Customers, reviews, reports, staff, admin
**Deliverables:** CRM list/detail, export; reviews feed; support ticket handling with refunds/points; reports dashboard (DESIGN 9.3) with CSV export; staff invites, roles, audit log; `/admin` platform area.

> **Prompt:** Do phase P9: merchant Customers, Reviews, Support, Reports, Staff & audit log, and the platform admin area (PRD §5.8–5.11, §9). Reports use SQL views/RPCs, not client-side aggregation.

## P10 — Polish, accessibility & launch
**Deliverables:** accessibility checklist (DESIGN §11) passing; Spanish ARB scaffold; performance pass (image sizes, list virtualization, jank < 1%); empty/error/offline states everywhere; force-update; account deletion & data export; App Store/Play listing assets; privacy labels; Fastlane release lanes; analytics events (view_item, add_to_cart, begin_checkout, purchase, reward_redeemed).

> **Prompt:** Do phase P10. Audit both apps against DESIGN.md §11 and §8.10, fix every issue, profile with DevTools and remove jank, add analytics events, and prepare release lanes. Give me a launch checklist with anything that still needs my input (Apple/Google accounts, Stripe live keys, DoorDash production access, legal pages).

---

## Things you (the human) must provide
- **Apple Developer account** (needed early: iOS is the priority) + App Store Connect API key for Codemagic; Google Play Console account
- Codemagic account connected to GitHub `kuro-2/Prime29-app`
- Access to a Mac (rented cloud Mac is fine) for hands-on iOS debugging when needed
- Supabase: dev project `pbnqaeatmpnbpsjtpxzi` ✓ (done); a prod project before launch
- Stripe account with Connect + Tax enabled
- Google Maps Platform API keys (iOS, Android, Web) with Places, Geocoding, Distance Matrix
- Firebase project (FCM), Twilio, Resend, Sentry, PostHog
- DoorDash Drive / Uber Direct developer access
- **Toast API access**: request **Custom integration** (or Partner) access from Toast, not just Standard API access, because Standard access cannot create orders. Ask for orders write, menus, config, stock, restaurants and webhooks for all franchise locations. Then give Claude Code: client ID, client secret, API hostname, webhook secrets.
- Privacy policy, terms, refund policy (have a lawyer review: payments, tipping disclosures, SMS consent)
- Brand name, logo, app icon; real restaurant photography for the launch partners
