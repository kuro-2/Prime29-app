# Testing Prime29 locally

The quickest way to try everything is to run both apps on this Windows machine
against the **hosted dev project** (`pbnqaeatmpnbpsjtpxzi`). It already has
every migration, all 16 Edge Functions, cron jobs and the demo seed data.

## 1. What already works with no extra keys

| Works now | Needs a key first |
|---|---|
| Sign in with the demo accounts (email + password) | Card / Apple Pay / Google Pay: `STRIPE_*` (until then payment is **simulated**, the order still goes through) |
| Browse 3 restaurants, menus, modifiers, cart | Address search and maps: `GOOGLE_MAPS_API_KEY` (use **pickup** or the 2 saved demo addresses) |
| Quotes with **estimated** US sales tax | Real tax: Stripe Tax (comes with the Stripe key) |
| Place orders, live tracker, merchant order board | Push: Firebase (`FIREBASE_*` + `FCM_SERVICE_ACCOUNT`) |
| Loyalty, rewards, promos, reports, CRM, team, admin | Email / SMS: `RESEND_API_KEY`, `TWILIO_*` |
| Account export + delete | Delivery by courier: DoorDash Drive keys |
| | Toast POS: Toast partner credentials |

## 2. Demo accounts

Listed at the top of [`supabase/seed.sql`](../supabase/seed.sql), with the
shared demo password. They're test-only accounts on the dev project.

| Email | Use it for |
|---|---|
| `customer@prime29.test` | Customer app: has 2 saved addresses, a birthday and rewards |
| `owner@prime29.test` | Merchant app as **owner** of all 3 restaurants |
| `manager@prime29.test` | Merchant app as **manager** (no payouts / role changes) |
| `staff@prime29.test` | Merchant app as **staff** (order board + menu stock only) |

**Platform admin (`/admin`)**: give one account the claim once, in the
Supabase dashboard → SQL editor:

```sql
update auth.users
   set raw_app_meta_data = raw_app_meta_data || '{"platform_admin": true}'
 where email = 'owner@prime29.test';
```

Sign out and back in, then open **More → Prime29 admin** in the merchant app.

## 3. Run the apps (PowerShell)

`env/dev.json` already holds the Supabase URL and publishable key.

```powershell
$env:Path = 'C:\WINDOWS\System32;' + $env:Path + ';D:\dev\flutter\bin'
```

**Merchant app in Chrome** (the iPad layout appears in a wide window):

```powershell
cd D:\Prime29-app\apps\merchant; flutter run -d chrome --dart-define-from-file=../../env/dev.json
```

**Customer app on the Android emulator** (start Pixel 8 from Android Studio's Device Manager first):

```powershell
cd D:\Prime29-app\apps\customer; flutter run --dart-define-from-file=../../env/dev.json
```

### A full round trip (about 5 minutes)

1. Merchant (Chrome): sign in as `owner@prime29.test`, then pick Tony's Pizza · Hoboken. Leave the **Orders** board open.
2. Customer (emulator): sign in as `customer@prime29.test`. Open Tony's Pizza, add a pizza with toppings, then go to the cart and **Checkout** (pickup is easiest).
3. Place the order. Payment is simulated until Stripe keys are set.
4. The order appears on the board with a chime. Click **Accept**, then **Ready**, then **Complete**. Watch the tracker on the phone move step by step.
5. Customer → **Rewards**: the points from the order appear.
6. Merchant → **Reports** and **Customers**: the order and the guest appear.
7. Customer → **Account**: try **Download my data**. To try **Delete my account**, sign up a new test account (e.g. by email code). Don't delete the seeded demo users.

## 4. Quality checks

```powershell
cd D:\Prime29-app\apps\customer; dart format lib test; flutter analyze; flutter test
```

```powershell
cd D:\Prime29-app\apps\merchant; flutter analyze; flutter test
```

```powershell
cd D:\Prime29-app\packages\prime29_ui; flutter test
```

Edge Function tests (Deno):

```powershell
cd D:\Prime29-app\supabase\functions; D:\dev\deno\deno.exe test -A tests/
```

SQL / RLS tests need the local Docker stack (see DECISIONS.md → local stack workaround):

```powershell
cd D:\Prime29-app; npx supabase start -x postgrest,studio,logflare,vector,imgproxy,supavisor,edge-runtime,postgres-meta --ignore-health-check
```

```powershell
cd D:\Prime29-app; npx supabase test db
```

## 5. Useful dev-project chores

The seed has already run on the dev project. It only inserts, so running it
again fails instead of duplicating data. Orders keep restaurants from being
deleted, so to start completely fresh, create a new Supabase project rather
than deleting demo rows.

Deploy after changing functions or migrations:

```powershell
cd D:\Prime29-app; npx supabase functions deploy --use-api --remote --yes
```

```powershell
cd D:\Prime29-app; npx supabase db push --linked --yes
```

Force-update test (SQL editor). The Android debug build number is 1:

```sql
update feature_flags set enabled = true, payload = '{"ios": 2, "android": 2}'
 where key = 'min_app_version';
```

Restart the customer app and it shows "Time for an update". Undo it with
`update feature_flags set enabled = false where key = 'min_app_version';`.
Before release, keep the payload at the lowest build you still support.
