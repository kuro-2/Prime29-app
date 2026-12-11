# Prime29 launch checklist

Everything in code is done (P0–P10). What's left needs **your** accounts,
keys, legal decisions or store work. Items are in rough order. ☐ = to do,
☑ = done.

## A. Already done on the hosted dev project (`pbnqaeatmpnbpsjtpxzi`)

- ☑ All 16 migrations applied (schema, RLS, cron, loyalty, Toast, P9 ops, P10 privacy).
- ☑ All 16 Edge Functions deployed.
- ☑ Generated secrets set: `CRON_SECRET`, `QUOTE_SIGNING_SECRET`, plus `APP_ENV=dev`, `TOAST_ENABLED=false`, `STRIPE_MERCHANT_DISPLAY_NAME`, `PUBLIC_SITE_URL`.
- ☑ Vault holds `project_url` and `cron_secret`, so the cron jobs can call the workers (checked: `order_jobs` answers 200 with the secret, 401 without).
- ☑ Demo data seeded (3 restaurants, 6 locations, 38 items, 3 loyalty programs, 4 demo users).

## B. Keys and accounts to create

Give me the values for **Edge Function secrets** in a git-ignored file or set
them yourself. Never paste them in chat. Then run
`npx supabase secrets set --env-file <file> --remote=pbnqaeatmpnbpsjtpxzi --yes`.
App-side **publishable** values go in `env/dev.json` (and `env/prod.json` /
Codemagic's `prime29_env` group).

| # | Service | What to create | Where it goes |
|---|---|---|---|
| 1 | **Stripe** | Platform account with **Connect (Express)** + **Stripe Tax** on; test keys now, live keys at launch | `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET` (secrets); `STRIPE_PUBLISHABLE_KEY` (env) |
| 2 | Stripe webhook | Endpoint `https://pbnqaeatmpnbpsjtpxzi.supabase.co/functions/v1/stripe_webhook`, events `payment_intent.succeeded`, `payment_intent.payment_failed`, `payment_intent.canceled`, `charge.refunded`, `account.updated` (enable "Listen to events on Connected accounts") | signing secret → `STRIPE_WEBHOOK_SECRET` |
| 3 | **Apple Pay** | Merchant ID `merchant.com.prime29`, registered in Stripe → Apple Pay | already in Runner.entitlements and the app |
| 4 | **Google Maps Platform** | Key with Places (New), Geocoding, Maps SDK Android/iOS, Maps JavaScript; restrict by app/bundle/referrer | `GOOGLE_MAPS_API_KEY` (env) |
| 5 | **Firebase** | Project with iOS + Android apps (`com.prime29.customer`, `com.prime29.merchant`); APNs key uploaded | `FIREBASE_*` (env), `google-services.json` (git-ignored), service-account JSON on one line → `FCM_SERVICE_ACCOUNT` |
| 6 | **Sign in with Apple / Google** | Apple Services ID + key; Google OAuth iOS + web client IDs | Supabase → Auth → Providers; `GOOGLE_IOS_CLIENT_ID`, `GOOGLE_WEB_CLIENT_ID` (env) |
| 7 | **Resend** | Verified sending domain (e.g. `prime29.com`) | `RESEND_API_KEY`, `EMAIL_FROM` |
| 8 | **Supabase Auth email** | Custom SMTP (use Resend's SMTP) so sign-in codes reach everyone, not only team members | Supabase → Auth → SMTP |
| 9 | **Twilio** | Number or Messaging Service with **A2P 10DLC** registration (required for US SMS) | `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, `TWILIO_FROM_NUMBER` |
| 10 | **DoorDash Drive** | Developer account (sandbox now, production access later); webhook to `/functions/v1/delivery_webhook` | `DOORDASH_DEVELOPER_ID`, `DOORDASH_KEY_ID`, `DOORDASH_SIGNING_SECRET`, `DOORDASH_WEBHOOK_SECRET` |
| 11 | **Toast** (franchise stores) | Partner API credentials + webhook secrets; then `TOAST_ENABLED=true` | `TOAST_CLIENT_ID`, `TOAST_CLIENT_SECRET`, `TOAST_API_HOST`, `TOAST_WEBHOOK_SECRET_*` |
| 12 | **Sentry** | Two projects (customer, merchant) | `SENTRY_DSN` (env) |
| 13 | **PostHog** | Project (US cloud) | `POSTHOG_KEY` (env) |

## C. Stores and signing

- ☐ **Apple Developer Program** (organisation) and the App Store Connect apps `com.prime29.customer` and `com.prime29.merchant` (iPad).
- ☐ App Store Connect **API key** → Codemagic integration "Prime29 ASC" (or `APP_STORE_CONNECT_API_KEY_PATH` for Fastlane).
- ☐ **Codemagic**: connect the GitHub repo, then create the `prime29_env` group (env values) and the `google_play` group (`GCLOUD_SERVICE_ACCOUNT_CREDENTIALS`).
- ☐ **Google Play Console**: two apps, then upload one bundle by hand the first time (Play needs this before API uploads work).
- ☐ **Android upload keystore**: create it and keep it out of git. Put `android/key.properties` (git-ignored) next to it and back both up somewhere safe.
- ☐ Store listings: names, subtitles, descriptions, keywords, support URL, marketing URL.
- ☐ Screenshots: iPhone 6.9", iPhone 6.5", iPad 13" (merchant), Android phone and 10" tablet. Use the demo data.
- ☐ App icon artwork at 1024 px (the placeholder icons need the final brand art).
- ☐ **Privacy labels / Data safety.** Collected and linked to the user: contact info, purchases, coarse location, user ID, crash data. Not used for tracking. No ATT prompt is needed, because analytics is first-party and holds no ad IDs.
- ☐ Age rating questionnaires; content rights; export compliance (standard HTTPS only, so "exempt").
- ☐ Fastlane (optional, from a Mac): run `bundle install`, then `bundle exec fastlane ios beta app:customer` or `fastlane android internal app:customer`.

## D. Legal and compliance (needs your decision or lawyer)

- ☐ **Privacy policy** at `https://prime29.com/legal/privacy` and **Terms** at `/legal/terms`. The apps link to both, and so must the store listings. Cover CCPA ("Do Not Sell or Share": we don't sell) and the data list above.
- ☐ Restaurant **merchant agreement**: commission (default 10%, editable in /admin), payout timing, chargebacks.
- ☐ **TCPA**: SMS opt-in copy is in the app. Twilio A2P campaign registration must match it.
- ☐ **CAN-SPAM**: a physical mailing address in the email footer (`EMAIL_FROM` domain).
- ☐ Sales-tax registration is handled per restaurant (marketplace-facilitator rules vary by state). Confirm with an accountant whether Prime29 or the restaurant remits.
- ☐ Alcohol: not supported in v1 (no ID check). Keep alcohol off menus.

## E. Production go-live steps

1. ☐ Create a **prod** Supabase project. Run `supabase link`, then `db push`, then `functions deploy`. Set secrets with **live** keys and `APP_ENV=prod`. Put `project_url` and `cron_secret` in Vault (same SQL as dev). Do **not** run `seed.sql`.
2. ☐ Write `env/prod.json` and the Codemagic `prime29_env` values for prod.
3. ☐ Stripe **live** webhook pointing at the prod project.
4. ☐ Set the `platform_admin` claim for Prime29 staff accounts (SQL in LOCAL_TESTING.md §2).
5. ☐ Onboard the first restaurants. They complete Stripe Connect, then you approve them in `/admin` and they go live.
6. ☐ Set `min_app_version` to the first store build (leave it off until a forced update is ever needed).
7. ☐ TestFlight / Play internal test with real cards (refund them). Test one delivery with DoorDash sandbox and one Toast-linked store if any.
8. ☐ Submit for review. Mention the demo account for Apple's reviewer: create a dedicated reviewer login on prod with a sample restaurant.

## F. Known follow-ups (post-launch, already in the PRD as v1.1)

- Public replies to reviews (`review_replies` flag).
- In-house drivers app.
- Full Spanish translation (`app_es.arb` is scaffolded; add `Locale('es')` to `shippedLocales` when done).
- Store-credit wallet (today "credit" = refund or points).
