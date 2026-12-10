# PRD — Prime29: Food Ordering for US Restaurants

**Version:** 1.0  **Owner:** Product  **Status:** Ready to build

---

## 1. Vision

Give independent and multi-location US restaurants a **Domino's-quality ordering experience** under one platform: guests discover restaurants, order for delivery or pickup in a few taps, watch their order live, and earn rewards. Operators run everything — orders, menus, hours, delivery zones, promotions and loyalty — from one calm, fast dashboard.

### Goals
- First-time guest can go from app open → order placed in **under 90 seconds**.
- Returning guest can **reorder in 3 taps**.
- Operator can accept an order in **1 tap** and publish a menu change in **under 30 seconds**.
- Loyalty members order more often: target **+20% order frequency** vs non-members.

### Non-goals (v1)
- Alcohol delivery (needs age/ID verification — v2)
- Table-side / dine-in QR ordering (v2)
- Group orders with split payment (v1.2)
- Marketplace ads / sponsored listings (v2)

---

## 2. Product model

- **Multi-restaurant platform** (Swiggy-like): the customer app lists many restaurants. Each restaurant has one or more **locations**.
- **White-label ready**: the customer app can be built for a single brand (Domino's-like) using a build flag `SINGLE_BRAND_ID`. In that mode, discovery is skipped and the app opens on the brand's nearest location.
- **Loyalty is per restaurant brand** (each operator runs their own program). Customers see all their programs in one Rewards tab.
- **Money flow:** Customer pays via Stripe → funds go to the restaurant's Stripe Connect account; the platform keeps an `application_fee` (configurable commission %, default 0% for pickup, X% for delivery).

---

## 3. Personas

| Persona | Description | Needs |
|---|---|---|
| **Maya, 29, busy professional** | Orders lunch on phone, 3×/week | Speed, reorder, accurate ETA, Apple Pay |
| **Robert, 64, occasional user** | Orders pizza for family on weekends | Big readable text, simple steps, no surprises in price |
| **Jess, 21, student** | Price-sensitive, loves deals | Coupons, rewards progress, pickup to save fees |
| **Tony, restaurant owner** | Runs 2 pizza locations | See orders live, edit menu fast, control hours, see sales |
| **Ana, kitchen lead** | Works the tablet during rush | Loud clear alerts, big buttons, one-tap status changes |

---

## 4. Customer app — features

### 4.1 Onboarding & account
- **Guest-first:** browse and build a cart without an account. Sign-in is required only at checkout.
- Sign in with **Apple**, **Google**, or **phone number (SMS OTP)**; email magic link as fallback.
- Location: ask permission with a pre-prompt explaining why; fallback to manual address / ZIP entry.
- Profile: name, phone, email, birthday (optional, for birthday reward), dietary preferences (optional).
- Saved addresses (Home / Work / Other) with apt/suite, gate code, drop-off instructions ("Leave at door", "Hand to me").
- Saved payment methods (Stripe customer), Apple Pay / Google Pay.
- Notification preferences: order updates (push, SMS), promotions (push, email, SMS — separate opt-ins).
- Delete account, download my data.

### 4.2 Fulfillment mode (top of every browsing screen)
A persistent **Delivery | Pickup** segmented switch + address/location + time ("ASAP" or "Today 7:30 PM").
- **Delivery:** show only restaurants whose delivery zone covers the address; show delivery fee, minimum order and ETA.
- **Pickup:** show nearest locations sorted by distance with prep-time ETA; option **Curbside** (enter car make/color) if the location enables it.
- **Scheduled orders:** pick a slot up to 7 days ahead within opening hours, in 15-minute slots, respecting the location's lead time.

### 4.3 Discovery (multi-restaurant mode)
- Home: greeting + fulfillment bar, **"Order again"** row, cuisine chips, featured/near-you restaurants, active offers.
- Search: restaurants, dishes, cuisines; recent searches; typo-tolerant (Postgres `pg_trgm`).
- Filters: cuisine, rating, delivery fee, ETA, price level ($–$$$$), dietary (vegetarian, vegan, gluten-free), "Offers", "Open now".
- Restaurant card: photo, name, cuisine, rating, ETA, fee, distance, offer tag, closed/opens-at state.

### 4.4 Restaurant & menu
- Restaurant page: cover image, name, rating, ETA/fee for current mode, hours, address, "More info" (phone, allergen policy).
- Sticky **category tabs** that scroll-sync with the menu.
- Menu item card: name, short description, price ("from $12.99" if variants), photo, tags (Popular, Spicy, Vegan, New), calories.
- **Item detail sheet:**
  - Large photo (Hero from list), description, calories, allergens.
  - **Modifier groups:** single-select (radio) or multi-select (checkbox) with min/max and required flag. Examples: Size (required, 1), Crust (required, 1), Toppings (0–10, each +$1.50), Sauce, Sides.
  - **Pizza placement** (optional per modifier group): Whole / Left half / Right half.
  - Quantity stepper, special instructions (operator can disable).
  - Sticky "Add to cart — $18.49" button, disabled with a clear reason until required groups are chosen.
- Out-of-stock (86'd) items show greyed with "Sold out today".
- Menus can be **time-based** (Breakfast 7–11 AM, Lunch, Dinner, Late night) — only the active menu is orderable; others show "Available from 11:00 AM".

### 4.5 Cart
- One restaurant per cart. Adding from another restaurant → confirm dialog to start a new cart.
- Line items with modifiers summary, edit (reopens sheet), quantity, remove (swipe + undo snackbar).
- **Upsell row**: "Goes well with" (drinks/sides configured by operator).
- Promo code field; available rewards to apply.
- Price breakdown: Subtotal, Discounts, Delivery fee, Service fee, Estimated tax, Tip (delivery & optionally pickup), **Total**.
- Minimum order message with progress bar ("Add $4.20 more for delivery").
- Cart persists locally and across sessions (server-synced when signed in).

### 4.6 Checkout
- Single scrolling page, no multi-step wizard:
  1. Fulfillment summary (mode, address or location, time) — editable inline.
  2. Contact (name, phone).
  3. Delivery instructions / curbside car details.
  4. Tip selector: 15% / 18% / 20% / Custom / None (default 18% for delivery). Show dollar values.
  5. Rewards & promo.
  6. Payment: Apple Pay / Google Pay first, saved cards, add card (Stripe PaymentSheet). Optional "Pay at store" for pickup if operator enables.
  7. Total + **"Place order"** (slide-to-confirm not needed; one button with loading state).
- Server re-quotes before charging. If price changed (item became unavailable, fee changed), show a clear diff and ask to confirm.
- 3-D Secure handled by Stripe.
- Idempotency key per checkout attempt to prevent double charges.

### 4.7 Order tracking (the signature experience)
- Full-screen tracker immediately after payment, with a calm confirmation animation.
- **Steps (delivery):** Order placed → Accepted → Preparing → Out for delivery → Delivered.
- **Steps (pickup):** Order placed → Accepted → Preparing → Ready for pickup → Picked up.
- Live ETA that updates; driver location on map when out for delivery (provider permitting).
- Pickup: location address + "Directions" (Apple/Google Maps), **"I'm here"** button for curbside (notifies store, shows car details).
- Actions: Call restaurant, Contact support, Cancel (only before Accepted).
- Push notifications for every step; SMS fallback if opted in.
- Live Activity (iOS) / ongoing notification (Android) — v1.1.

### 4.8 Orders history
- Active and past orders, receipt view (itemised, tax, tip, payment method last 4), **Reorder** (re-validates availability/prices), rate order.
- **Ratings:** 1–5 stars for food, thumbs up/down for delivery, optional comment, optional photo. Prompted once, 45 min after completion.
- Help: "Missing item", "Wrong item", "Late order", "Something else" → creates a support ticket visible to the operator; operator can refund (full/partial) or issue credits/points.

### 4.9 Rewards (loyalty) tab
See §6 for full rules. Customer sees:
- Program cards per restaurant they've joined (auto-joined on first order if program exists; opt-in toggle).
- Points balance (animated counter), tier badge, progress to next reward and next tier.
- Rewards catalog: "Free 2-liter — 250 pts", "$5 off — 500 pts", "Free medium pizza — 1,000 pts". Tap → add to cart / apply at checkout.
- Activity history (earned, redeemed, expired, adjusted) with order links.
- Birthday reward banner when active. Referral code + share sheet.

### 4.10 Offers
- Restaurant offers: % off, $ off, free item, BOGO, free delivery, first-order discount.
- Shown on cards, restaurant page and cart. Auto-applied when the best single offer is eligible (one promo per order + rewards allowed if operator setting permits stacking).

### 4.11 Accessibility & inclusivity
- Fully usable with VoiceOver/TalkBack. All images have semantic labels; decorative images excluded.
- Dynamic type up to 200% without truncating prices or buttons.
- Colour is never the only signal (status uses icon + label).
- Minimum touch target 48×48 dp. Reduce-motion honoured.
- Spanish localisation ready (ARB files), English at launch.

---

## 5. Merchant app — features

### 5.1 Access & roles
- Sign in with email + password or magic link; optional 4-digit **staff PIN** for quick switching on a shared tablet.
- Roles per location:
  - **Owner:** everything incl. payouts, staff, loyalty, delete location.
  - **Manager:** orders, menu, hours, promotions, customers, reports; no payouts/staff ownership changes.
  - **Staff:** live orders + mark items sold out only.
- Multi-location switcher (top-left). Owners can view "All locations" in reports.

### 5.2 Onboarding a restaurant
Wizard: Business info → Location address (geocoded) & phone → Hours → Fulfillment (delivery/pickup/curbside, prep time) → Delivery zone & fees → Stripe Connect onboarding (Express) → Menu (import CSV or build) → Loyalty (optional template) → Go live checklist.

### 5.3 Live orders (home screen on tablet)
- **Kanban board** columns: **New** → **Preparing** → **Ready** → **Completed** (collapsible). Scheduled orders show in a "Later" tray and auto-move to New at `scheduled_for − lead_time`.
- New order: loud repeating chime + flashing card until acknowledged; configurable sound & volume; screen stays awake.
- Order card: order # (short, e.g. **#A7K2**), customer first name, mode badge (Delivery / Pickup / Curbside), items count, total, promised time with countdown, notes icon, allergy flag.
- **Accept** with prep-time picker (chips: 10/15/20/30/45 min, default from settings) or **Reject** with reason (Too busy, Item unavailable, Closing soon, Other) → auto refund.
- Order detail: items with modifiers clearly indented, special instructions highlighted, customer phone (masked call), delivery status/driver, payment status, loyalty member badge.
- Actions: Mark ready, Mark picked up/completed, Adjust (remove item → partial refund), Cancel & refund, Print ticket, Contact customer.
- **Auto-accept** setting (with default prep time).
- **Pause ordering** button (15/30/60 min/rest of day) and **Busy mode** (+10/+20 min to prep times).
- Curbside "I'm here" alerts with car details.
- Kitchen printer support (Star / Epson ESC/POS over LAN/Bluetooth) — v1.1.

### 5.4 Menu manager
- Structure: **Menu** (e.g. All-day, Breakfast) → **Categories** → **Items** → **Modifier groups** (shared, reusable) → **Modifiers**.
- Item fields: name, description, photo (crop to 4:3, auto-optimised), base price, tax category, calories, allergens (top 9 US allergens: milk, eggs, fish, shellfish, tree nuts, peanuts, wheat, soy, sesame), dietary tags, badges (Popular/New/Spicy), visibility per fulfillment mode, per-location price overrides.
- Modifier group fields: name, required, min, max, selection type, allow placement (whole/half), per-modifier price, default selection, sold-out toggle.
- Drag-and-drop reorder of categories and items; duplicate item; bulk edit price (% or $).
- **Sold out (86)** toggle per item / modifier: "Until tomorrow" or "Indefinitely".
- Menu availability schedules (days + time ranges).
- **CSV import/export** of menus.
- Preview as customer.
- Changes publish instantly (realtime) — show "Live" indicator.

### 5.5 Store settings
- Regular hours per day (multiple ranges), holiday/special hours, temporarily closed.
- Fulfillment: enable delivery / pickup / curbside; default prep time; scheduled ordering window & lead time; order throttling (max orders per 15-min slot).
- **Delivery zones:** draw polygon on map or radius in miles; per zone: delivery fee, minimum order, extra ETA. Delivery provider: in-house or DoorDash Drive / Uber Direct.
- Fees: service fee (% or flat, capped), small-order fee, packaging fee. All clearly shown to guest.
- Tipping on/off for pickup; tip goes 100% to staff/driver (displayed to customer).
- Tax: handled by Stripe Tax from location address; tax category per item (prepared food, packaged goods, beverages).

### 5.6 Promotions
- Create: type (% off, $ off, free item, BOGO, free delivery), code or automatic, min subtotal, eligible items/categories, mode (delivery/pickup/both), start/end date, days/hours, usage limit total & per customer, first-order only, members-only.
- Performance: redemptions, revenue, discount cost.

### 5.7 Loyalty program settings
See §6. Operator can: enable/disable, choose a template, set earn rate, tiers, rewards catalog, expiration, birthday & referral bonuses, manually adjust a customer's points (with reason, logged).

### 5.8 Customers (CRM-lite)
- List with search: name, orders count, lifetime spend, last order, loyalty tier, points.
- Customer detail: order history, points history, notes, support tickets. Issue points or credit.
- Export CSV (only opted-in marketing contacts flagged).

### 5.9 Reviews & support
- Ratings feed with filters; reply publicly (v1.1).
- Support tickets from customers (missing/wrong item etc.) → refund full/partial, give points, reply.

### 5.10 Reports
- Dashboard: today's sales, orders, average order value, avg prep time, cancellation rate, new vs returning, loyalty-member share.
- Charts: sales by hour/day, top items, mode split (delivery vs pickup), promo cost, loyalty liability (outstanding points value).
- Date range picker, location filter, CSV export.
- Payouts: link to Stripe Express dashboard + payout list.

### 5.11 Staff management
- Invite by email, assign role & locations, set PIN, deactivate. Audit log of sensitive actions (refunds, price changes, point adjustments).


### 5.12 Toast POS integration (franchise stores)
- Each store can be linked to its Toast restaurant. Once linked, every Prime29 order is created in Toast automatically: it fires to the kitchen and appears on POS/KDS and in Toast reports, with items, modifiers, customer, delivery/pickup details, discounts, fees, tax, tip, and an "OTHER – Prime29 App" payment.
- Menus, prices and 86'd items sync from Toast to the app automatically. Order status from the Toast kitchen flows back to the customer tracker.
- Failed syncs are retried, then shown to managers loudly with a Retry button. Nightly reconciliation checks that totals match.
- Full spec: `docs/TOAST_INTEGRATION.md`.

---

## 6. Loyalty program — rules

Modelled on how Domino's Rewards, Starbucks Rewards and Chipotle Rewards work, but configurable per brand.

### 6.1 Earning
- **Earn rate:** default **10 points per $1** of eligible spend (subtotal after discounts; excludes tax, tips, delivery & service fees). Configurable.
- **Minimum order to earn:** optional (e.g. $10).
- **Pending points:** awarded as *pending* at order placement, become *available* when the order is **completed**. Cancelled/refunded orders void pending points; partial refunds reverse proportionally.
- **Tier multipliers:** e.g. Gold earns 1.25×.
- **Bonus events:** double points days, bonus on specific items, first-order bonus, app-download bonus.
- **Birthday reward:** a reward (e.g. free dessert) unlocked for 7 days around birthday; birthday must be set ≥30 days before to qualify (anti-abuse).
- **Referral:** referrer & friend get X points after the friend's first completed order ≥ $Y. One per new customer/device/payment card.

### 6.2 Tiers
- Default three tiers, qualifying by points earned in a **rolling 12 months**:
  - **Member** (0+), **Silver** (1,500+), **Gold** (4,000+).
- Benefits configurable: earn multiplier, free delivery on N orders/month, exclusive rewards, early access.
- Tier upgrades are immediate; downgrades evaluated monthly with a 30-day grace notice.

### 6.3 Redeeming
- **Rewards catalog** items: points cost + reward type (free item, $ off, % off, free delivery). Optional min subtotal.
- Redeem in cart/checkout. Points are **reserved** on place-order and **captured** when the order is completed; released if cancelled.
- Default limit: **one reward per order** (configurable). Rewards can stack with a promo code only if the operator allows.

### 6.4 Expiration
- Default: points expire after **12 months of account inactivity** (no earn or redeem). Alternative: each points batch expires N months after earning (FIFO).
- Notify the customer 30 days and 7 days before expiry.

### 6.5 Integrity
- All changes are ledger entries: `earn_pending`, `earn_confirm`, `earn_void`, `redeem_reserve`, `redeem_capture`, `redeem_release`, `expire`, `adjust`, `bonus`, `referral`, `birthday`.
- Only Edge Functions/DB triggers write to the ledger. Manual adjustments require Manager+ role and a reason.
- Fraud guards: earn caps per day, same-card/same-device referral checks, flag unusual redemption velocity.
- Liability report: outstanding points × configured value per point.

---

## 7. Order lifecycle (state machine)

```
                ┌─────────── rejected (by store) ──► refunded
                │
pending_payment ─► placed ─► accepted ─► preparing ─► ready ─┬─► picked_up      (pickup)
       │            │                                         └─► out_for_delivery ─► delivered (delivery)
       │            └─► cancelled (by customer, before accepted) ─► refunded
       └─► payment_failed
Any state after accepted ─► cancelled_by_store ─► refunded (full/partial)
```

- `scheduled` orders sit in `placed` with `scheduled_for`; the store sees them in the "Later" tray.
- Auto-cancel + refund if a `placed` order is not accepted within **N minutes** (default 8) and notify both sides.
- Every transition writes an `order_events` row (who, when, from, to, note). The customer tracker reads these via Realtime.

---

## 8. Notifications

| Event | Customer | Merchant |
|---|---|---|
| Order placed | Push + email receipt | Chime + push to all staff devices |
| Accepted (with ETA) | Push | — |
| Ready for pickup | Push + SMS (if opted in) | — |
| Out for delivery / Driver nearby | Push | — |
| Delivered / Picked up | Push → rating prompt later | — |
| Rejected / Cancelled | Push + email (refund info) | — |
| Curbside "I'm here" | — | Chime + banner |
| Points earned / reward unlocked / tier up | Push (in-app celebration) | — |
| Points expiring | Push + email | — |
| Order not accepted in 5 min | — | Escalation push to manager |

---

## 9. Platform admin (internal, web, minimal)
- Approve restaurants, view all orders, set commission per restaurant, issue platform refunds, view support escalations, feature flags. Build as a protected route set inside the merchant web app (`/admin`) gated by `platform_admin` claim.

---

## 10. Success metrics
- Checkout conversion (cart → paid) ≥ 65%
- Median time-to-order (new user) < 90 s; returning < 30 s
- Order acceptance median < 60 s
- Crash-free sessions ≥ 99.7%
- Loyalty enrolment ≥ 60% of ordering customers

## 11. Release phases
- **MVP (v1.0):** everything in §4, §5.1–5.8, §5.10 basic, §5.12 Toast integration (built and sandbox-tested; switched on per store when Toast access is granted), §6, §7, §8, DoorDash Drive delivery.
- **v1.1:** in-house driver app/mode, printers, Live Activities, review replies.
- **v1.2:** group orders, gift cards, catering orders.
- **v1.3:** Toast loyalty integration (so in-store Toast orders also earn and redeem Prime29 points; needs Toast partner approval).
- **v2:** dine-in QR, alcohol, more POS integrations (Square, Clover) behind the same `pos_provider` interface.
