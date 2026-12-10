# CLAUDE.md — Project Instructions for Claude Code

> Read this file fully before writing any code. Then read, in order:
> `docs/SETUP.md` → `docs/PRD.md` → `docs/ARCHITECTURE.md` → `docs/DESIGN.md` → `docs/TOAST_INTEGRATION.md` → `docs/BUILD_PLAN.md`.
> **If the machine is not set up yet (no Flutter, no git remote, Supabase not linked), do `docs/SETUP.md` first, before anything else.**
> These docs are the source of truth. If something you are asked to do conflicts with them, stop and ask.

---

## 1. What we are building

**Prime29** (repo: `kuro-2/Prime29-app`) is a food ordering platform for **US restaurants**, in the spirit of Domino's (great ordering + live tracker + rewards) and Swiggy (multi-restaurant discovery, smooth checkout).

There are **two Flutter apps** and **one backend**:

| Surface | Who uses it | Platforms |
|---|---|---|
| **Customer app** (`apps/customer`) | Guests ordering food for **delivery** or **pickup** | **iOS (priority)**, Android (equally release-ready) |
| **Merchant app** (`apps/merchant`) | Restaurant owners, managers, kitchen staff | **iPad (priority)**, Android tablet, Web (dashboard), phone (light use) |
| **Backend** (`supabase/`) | Both apps | Supabase (Postgres, Auth, Realtime, Storage, Edge Functions) + Stripe Connect |

Core pillars:
1. **Ordering** — browse, customise items, cart, checkout, delivery or pickup (ASAP or scheduled).
2. **Live order tracking** — Domino's-style step tracker, push notifications, curbside "I'm here".
3. **Loyalty** — points per dollar, tiers, rewards catalog, birthday reward, referrals. Configured per restaurant by the operator.
4. **Toast POS sync** — franchise stores are linked to Toast; every app order is automatically created in Toast (kitchen, POS, reports), with menus and stock synced back. See `docs/TOAST_INTEGRATION.md`.
5. **Restaurant operations** — live order board, menu builder, hours, delivery zones, promotions, loyalty settings, customers, reports, staff roles.

---

## 2. Tech stack (do not swap without asking)

- **Flutter** (latest stable) + **Dart 3** with **pub workspaces** monorepo
- **State:** `flutter_riverpod` + `riverpod_annotation` (code-gen)
- **Routing:** `go_router` (typed routes)
- **Models:** `freezed` + `json_serializable`
- **Backend:** `supabase_flutter` (Auth, Postgres, Realtime, Storage), Supabase **Edge Functions** (TypeScript/Deno) for anything involving money, secrets, or trust
- **Payments:** **Stripe** — PaymentSheet via `flutter_stripe`, **Stripe Connect** (each restaurant = connected account), **Stripe Tax** for US sales tax, Apple Pay + Google Pay
- **Maps / address:** Google Maps Platform (Places Autocomplete, Geocoding, Distance Matrix), `google_maps_flutter`
- **POS:** Toast API (Orders v2, Menus v3, Config, Stock, Restaurants, Webhooks) through Edge Functions only
- **Delivery fulfillment:** provider abstraction — `in_house` drivers (v1.1) and **DoorDash Drive** / **Uber Direct** (white-label delivery)
- **Push:** Firebase Cloud Messaging (`firebase_messaging`) + `flutter_local_notifications`
- **Email / SMS:** Resend (email), Twilio (SMS, with TCPA consent)
- **Animation:** Flutter implicit/explicit animations, `flutter_animate`, Hero, optional `rive` for the tracker illustration
- **Images:** `cached_network_image`, Supabase Storage + image transforms
- **Observability:** Sentry (`sentry_flutter`), PostHog analytics
- **Testing:** `flutter_test`, `mocktail`, golden tests (`alchemist`), integration tests (`patrol`), pgTAP / SQL tests for RLS

Always use the **latest stable** version of each package at the time you add it. Run `flutter pub outdated` before pinning.

---

## 3. Repository layout

```
D:\Prime29-app\          # local project root (Windows), = GitHub repo kuro-2/Prime29-app
├── CLAUDE.md
├── .gitignore           # secrets & build output ignored (see docs/SETUP.md §1)
├── .env.local           # git-ignored: SUPABASE_DB_PASSWORD, SUPABASE_DB_URL
├── env/                 # git-ignored dev.json; committed example.json
├── codemagic.yaml       # cloud iOS + Android builds → TestFlight / Play internal
├── docs/                    # PRD, ARCHITECTURE, DESIGN, BUILD_PLAN
├── apps/
│   ├── customer/            # Customer Flutter app
│   └── merchant/            # Merchant Flutter app (tablet + web)
├── packages/
│   ├── prime29_ui/         # Design system: tokens, theme, components, motion
│   ├── prime29_core/       # Domain models (freezed), money, enums, utils, validators
│   └── prime29_data/       # Supabase repositories, DTOs, realtime streams, Stripe glue
└── supabase/
    ├── migrations/          # SQL migrations (schema, RLS, functions, triggers)
    ├── functions/           # Edge Functions (TypeScript)
    ├── seed.sql             # Demo restaurants, menus, users
    └── tests/               # SQL / RLS tests
```

Inside each app, use **feature-first** structure:

```
lib/
├── main.dart
├── app/            # App widget, router, bootstrap, env
└── features/
    └── <feature>/
        ├── presentation/   # screens, widgets
        ├── application/    # riverpod controllers / notifiers
        └── domain/         # feature-specific models (if not in core)
```

---

## 4. Non-negotiable rules

### Money & trust
- **Never compute final prices, tax, tips, fees, discounts, or loyalty points on the client.** The client shows estimates; the **`quote_order`** and **`place_order`** Edge Functions are the authority.
- Store money as **integer cents** (`int amountCents`). Never `double`. Use `Money` value type from `prime29_core`. Format with `intl` `NumberFormat.simpleCurrency(locale: 'en_US')`.
- Loyalty is a **ledger** (`loyalty_ledger`), append-only. Balance = sum of ledger. Never mutate a balance column directly from the client.
- Stripe secret keys exist only in Edge Function secrets. The apps only ever hold the publishable key.

### Security
- **Row Level Security ON for every table.** Write RLS policies in the same migration that creates the table. Add a test for each policy.
- Merchant access is scoped by `restaurant_members` (role: `owner`, `manager`, `staff`). Check role in RLS, not just in UI.
- Validate every Edge Function input with `zod`.

### US localisation
- Currency USD, `en_US` locale, 12-hour time ("7:45 PM"), distance in **miles**, addresses with ZIP + state.
- Show calories where provided (FDA menu labeling), allergen info, and "Prices may differ from in-store" if the operator enables it.
- SMS requires explicit opt-in (TCPA). Marketing email requires opt-in (CAN-SPAM unsubscribe link).
- Provide "Delete my account" in-app (Apple requirement) and a data export (CCPA).

### Design
- **Follow `docs/DESIGN.md` exactly.** Every colour, radius, spacing value, text style and duration comes from `prime29_ui` tokens. **No hard-coded colours, sizes or durations in feature code.**
- Build components in `prime29_ui` first, then use them. If a component is missing, add it to `prime29_ui` with a widgetbook/golden test — do not build one-off variants inside a feature.
- Respect `MediaQuery.disableAnimations` / reduce motion and text scaling up to 200%.

### Code quality
- Strict analysis: `very_good_analysis` (or `flutter_lints` + strict mode). Zero warnings.
- No business logic in widgets. Widgets read providers and call controller methods.
- Every repository method returns typed results; handle errors with a sealed `Result`/`AppFailure` type and show friendly messages (see DESIGN.md → Voice).
- Write tests alongside features: unit tests for controllers and pricing helpers, golden tests for `prime29_ui` components, RLS tests for every policy.
- Run `dart format`, `flutter analyze`, and tests before you say a task is done.

---

## 5. How to work on this repo

1. Work through `docs/BUILD_PLAN.md` **one phase at a time**. Do not jump ahead.
2. At the start of each phase, write a short plan (files to create/change, migrations, tests) and wait for confirmation if the phase touches payments or the database schema.
3. Keep commits small and named by phase: `feat(customer): cart drawer [P3]`.
4. When a doc is ambiguous, choose the simplest option that fits the PRD, note it in `docs/DECISIONS.md` (create it if missing), and continue.
5. Use the seed data (`supabase/seed.sql`) so every screen can be run with realistic content: 3 restaurants (pizza, burgers, Mexican), full menus with modifiers, photos, hours, a loyalty program each.

## 6. Commands

```bash
# one-time
dart pub get                       # at repo root (pub workspace)
supabase link --project-ref pbnqaeatmpnbpsjtpxzi   # hosted dev project (see SETUP.md §6)
supabase db push                   # apply new migrations to the hosted project
supabase start                     # optional local stack (needs Docker Desktop)

# run
cd D:\Prime29-app\apps\customer && flutter run --dart-define-from-file=../../env/dev.json
cd D:\Prime29-app\apps\merchant && flutter run -d chrome --dart-define-from-file=../../env/dev.json

# codegen
dart run build_runner watch -d

# quality
dart format . && flutter analyze && flutter test
supabase test db                   # RLS / SQL tests
```

(Commands run in **PowerShell** on Windows.) Environment values live in `env/dev.json` (git-ignored). Provide `env/example.json` with keys:
`SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, STRIPE_PUBLISHABLE_KEY, GOOGLE_MAPS_API_KEY, SENTRY_DSN, POSTHOG_KEY, APP_ENV`.

---

## 7. Project specifics (always apply)

### Location, repo & account
- Local path: **`D:\Prime29-app`**. Never create project files anywhere else (tools go in `D:\dev`).
- Remote: **https://github.com/kuro-2/Prime29-app.git**, branch `main`, GitHub account **kuro-2** (`gh auth status` must show kuro-2 before any push).
- Commit after each finished task and **push to `origin main`** whenever format/analyze/tests pass, and always at the end of each phase. Never force-push. Check `git status` before every commit so no secret file is staged.

### Supabase
- Project URL `https://pbnqaeatmpnbpsjtpxzi.supabase.co`, project ref `pbnqaeatmpnbpsjtpxzi`.
- Publishable key: `env/dev.json` → `SUPABASE_PUBLISHABLE_KEY` (this is the new-style replacement for the old anon key; use it wherever docs say anon key).
- DB password / connection string: `.env.local` only (`SUPABASE_DB_PASSWORD`, `SUPABASE_DB_URL`). **Never write them into code, docs, commits or chat.**
- Schema changes are made only through migrations plus `supabase db push`. Never reset or drop remote data without asking.

### Platform priority: iOS first, Android fully ready
- **Every feature must look and work best on iPhone first** (and iPad for the merchant app), then be verified on Android before the task counts as done.
- iOS specifics to get right:
  - Sign in with Apple and Apple Pay as first-class options
  - iOS swipe-back gesture on every pushed screen
  - Correct safe areas and Dynamic Type
  - iOS-style haptics, and a bounce scroll feel on iOS
  - `Info.plist` usage strings (location, camera/photos, notifications)
  - Entitlements: Sign in with Apple, Apple Pay merchant ID, Push, Associated Domains
  - App Tracking Transparency only if tracking is added
  - Deployment target iOS 15+
  - App icons and a launch screen at every required size
- Bundle IDs: `com.prime29.customer`, `com.prime29.merchant` (Android `applicationId` the same).
- Android must be equally release-ready:
  - Google Pay
  - Predictive back gesture
  - Android 13+ notification permission
  - Adaptive icons, and a splash via `flutter_native_splash`
  - Edge-to-edge layout
  - Release signing config read from git-ignored `key.properties`
  - Play App Bundle build
- The dev machine is **Windows**, so iOS cannot be built locally. Maintain `codemagic.yaml` so every push to `main` builds iOS (→ TestFlight) and Android (→ Play internal testing). Keep the iOS build green: a broken iOS build is a blocker, the same as failing tests.
- Day-to-day you can only run Android emulators and Chrome. Make sure nothing you write is Android-only, and use platform-adaptive widgets where iOS conventions differ.

### Toast POS (franchise stores)
- Build the full Toast integration exactly as in `docs/TOAST_INTEGRATION.md`, ready to switch on with no code changes once credentials are set.
- For Toast-linked stores, **Toast is the source of truth for menu, prices and stock**. Every paid app order must reach Toast through the `pos_sync_jobs` outbox, with retries, duplicate prevention and loud alerts on failure. An order must never be silently lost.
- Toast credentials and webhook secrets live only in Supabase secrets. The app never calls Toast directly.
