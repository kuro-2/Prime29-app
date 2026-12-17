# DESIGN.md — Prime Concepts Detroit Design System ("PCD")

> **December 2026 redesign (second).** The customer app now follows the
> client's "Prime Concepts Detroit App" design (project folder + PDF of every
> page): a dark, editorial, members-club look for a restaurant group —
> full-bleed food video, light pill buttons, a red full stop after titles.
> This section **supersedes** the earlier "Pip" QSR section and the colours,
> type, shape and screen visuals of the original "Kitchen Table" spec below;
> layout rules, motion, accessibility, voice and component behaviour from the
> original still apply. The merchant app shares the same tokens.

## PCD system (current)

### Colour tokens (`Prime29Colors`, dark only)

| Design value | Token | Use |
|---|---|---|
| #171717 | `paper` | page background |
| #222222 | `surface` | cards, inputs |
| #0B0B0B | `deep` | stripe panels, media wells |
| #111111 | `bar` | bottom nav, composer |
| #2E2E2E | `line` | hairlines, row dividers |
| #3A3A3A | `lineStrong` | card and pill borders |
| #F3F3F2 | `ink` (= `tomato` fill for primary pills) | text, primary pill fill |
| #171717 | `onTomato` | text on light pills |
| #C9C9C6 | `soft` | secondary body copy |
| #A3A3A0 | `inkMuted` | captions, kickers |
| #F70206 | `red` | the full stop, live dots, progress, member accents |

Old token names stay as aliases, so screens that weren't rebuilt (checkout,
receipt, merchant) still pick up the palette.

### Type

Poppins (bundled, OFL). Titles 24/700 with a red "." (`PcdTitle`); kickers
11/600 caps with 3 px tracking (`Kicker`); button labels 12–14/700 caps with
1–2 px tracking; body 13–15.

### Shape and surfaces

Pills (999) for every button, chip and toggle; cards radius 14–18 with a 1 px
#3A3A3A border and no shadow; **stripe panels** (#0B0B0B with 2 px white@4%
stripes every 9 px) for tickets, ETAs, member cards and concierge answers.
No blur anywhere (performance); glass panels are #111111@78%.

### Components (in `prime29_ui/lib/src/components/pcd.dart`)

PcdPage, PcdTitle, PcdBackButton, Kicker, BrandMark (PCD / The Cut / Prima /
Prime Edit marks), ConciergeButton, CircleAction, PcdCard, StripePanel,
RedProgress, PointsGauge, DetailRow, PcdSwitch, PillChoices, ChoicePill,
PillButton, StatusTag, InitialsAvatar, DashedBox, SuccessMark, MemberCode
(real QR), MediaStrip, ReelBars, TimelineStep, PcdField, CoverImage
(decodes at drawn width), PcdBottomBar, PcdNavBar. `AppScaffold` titles are
`PcdTitle` after a round back button; `SectionHeader` is a kicker.

### Screens (customer)

- **Nav:** Home · Reserve · Order · The Edit · The Cut (red "C" tile; a
  diamond for members; Order shows the item count).
- **Home:** full-screen reel (Prime29 video 10 s, Sexy Steak and Aurora
  video 6 s, Nara still) with story bars and tap zones, PCD mark,
  Concierge, Scan & Pay and profile; "Now showing" venue + Reserve / Order;
  the active order or The Cut strip underneath. After dinner, a one-time
  "How was dinner?" sheet.
- **Reserve:** Tables (when boxes, search, cuisine pills, venue rows) and
  Events (featured, rows, The Cut. Socials); booking page with date, guests,
  time grid, concierge suggestions, seating, occasion, requests, member
  table card; confirmation; My Reservations; Socials RSVP; Private Events.
- **Order:** Carry Out / Delivery / Gift Card; restaurant pills; where/when
  card; concierge mini; Order Again; Popular Items; menu rows with + and
  counts; "Checkout · N items" bar.
- **The Edit:** hero, category pills, weekly specials, numbered stories,
  newsletter, "Join the 500+" application.
- **The Cut:** members-only door (video still under stripes) → Sign In,
  Discover (two levels, how to be invited, this year's progress), Activate;
  member view over the dining-room photo: Diamond card, points gauge,
  benefits, table card, member profile progress.
- **Wallet / Scan & Pay, Profile, Prima (concierge chat):** as the design.
- **Checkout, Order Status, Receipt, Orders:** PCD title + kickers; the
  tracker is a stripe ETA panel with a red progress bar and a timeline.

### Performance rules

One video controller at a time (the visible slide only), muted, paused when
Home isn't the visible tab or route and when the app is backgrounded; reduce
motion shows the still poster and stops the timer. Images decode at the
width they're drawn (`cacheWidth`). No `BackdropFilter`, no shadows on
scrolling lists, `RepaintBoundary` around the gauge.

---

# Superseded: "Pip" QSR system (Dec 2026, first redesign)

Kept for history; nothing below this line in the Pip section is current.

## Pip system (superseded)

### Colour tokens (`Prime29Colors`)

| Design name | Token | Light | Dark |
|---|---|---|---|
| ground | `paper` / `ground` | #FFFFFF | #160A13 |
| surface | `surface` | #FFFFFF | #24121F |
| blush | `blush` (= `surfaceSunken`, `tomatoTint`) | #FDF0F7 | #33172B |
| ink | `ink` | #240A1D | #FDEEF7 |
| muted | `inkMuted` / `muted` | #6D5566 | #C7AABD |
| line | `line` | #F1DBE8 | #432539 |
| magenta (fills) | `magenta` (= `tomato`) | #C2107A | #C2107A |
| accent (text/icons) | `accent` | #C2107A | #FF7CC4 |
| plum (premium panels) | `plum` | #3B0A2C | #4A1239 |
| success | `success` (= `basil`) | #146C3C | #5FCE8E |

Old token names stay as aliases so every screen picked up the new palette.
Saffron, chili and sky remain for warnings, errors and scheduled states.

### Type

Baloo 2 (display: titles, headings, prices) + Nunito Sans (body), both
bundled (OFL) in `prime29_ui/assets/fonts`.
title 26/30 800 · heading 18/24 700 · body 15/21 600 · caption 13/17 600 ·
price 18 800 display face with tabular figures · card title 14/18 800.

### Shape, space, elevation

Spacing 4/8/12/16 (screen padding 16)/24 (between sections). Radius: 12
buttons & thumbnails (`radius.s`), 18 cards & bubbles (`radius.m`), 28 sheets
(`radius.l`), pills everywhere for buttons and toggles. Card = surface, 1 px
line, radius 18, shadow `0 6 18 plum@8%` (`elevation.e1`). Scrim #1A0614AA.

### Components (all in `prime29_ui`)

- **Buttons:** magenta pill (48+ tall), ghost pill (surface + muted border),
  accent text buttons.
- **PipMascot / PipStage** — Pip in 4 moods (happy, excited, cooking, sorry),
  idles with a bob and blink, talks while its line types out (28 ms/char),
  jumps with confetti when food goes in the bag. One Pip per screen, customer
  app only, lines under 70 characters. Reduced motion: still Pip, full line
  at once, no confetti.
- **FoodArt** — the design's burger/chicken/fries/shake illustrations plus a
  pizza slice and taco in the same style; the fallback for every missing
  food photo (`foodKindFor(name)` picks one).
- **LocationRow, SearchPill, OfferHeroCard (306×168; plum / magenta / blush),
  PageDots, CategoryCircle, PillButton, showChoiceSheet (sort), FoodCard
  (blush image well, tag, calories beside price, Add + → BagStepper), BagBar
  (plum, radius 22, progress to the next offer), Chooser (blush + accent when
  selected), Box.**
- **OrderTicketCard** (kitchen): #code in the display face, age pill (magenta
  after 10 min), item rows with food art, one full-width action; the Ready
  column's action is success green.

### Screens

- **Customer nav:** Menu, Bag, Orders, Rewards, Account (line icons; accent
  when active; Android adds a blush pill behind the active icon).
- **Home:** location row → Pip stage → search pill → offer carousel with dots
  → category circles (from the cuisines nearby) → "Popular near you" + Sort
  → restaurant cards.
- **Restaurant menu:** cover, info, Pip stage with Sort, sticky category
  chips, each section a 2-column (3–4 on tablets) FoodCard grid. Plum bag bar
  at the bottom whenever the bag has items.
- **Bag:** Pickup/Delivery chooser, boxed lines with steppers, promo/rewards,
  totals, Checkout. Empty bag shows a sorry Pip.
- **Checkout:** boxed sections, tip pills, "Place order · $x".
- **Rewards:** plum card with a 40 px points number and progress ring.
- **Merchant board:** New / Cooking / Ready columns on blush, ticket cards as
  above.

---

# Original spec ("Kitchen Table") — still applies where not superseded above

## 0. The idea

**"Kitchen Table"** — the app should feel like a well-designed menu on a clean table: warm paper, confident ink, real food photography, and one appetising accent colour. Calm by default, lively at the moments that matter (adding to cart, placing an order, earning a reward).

### Five principles
1. **Food is the hero.** Photography carries colour and emotion. UI chrome stays quiet: warm neutrals, thin lines, generous space.
2. **One clear next step.** Each screen has exactly one primary action, always in the same place (bottom, thumb-reach).
3. **No surprises about money.** Prices, fees and totals are always visible, legible and explained. Nothing appears for the first time on the payment step.
4. **Motion explains, never decorates.** Every animation shows where something came from or went to, or confirms an action. Nothing loops idly.
5. **Works for everyone.** Readable at 200% text size, usable one-handed, understandable to a first-time smartphone user and a power user alike.

### What we are NOT (anti-"AI design" rules)
These are hard bans. If you are tempted to use one, use the alternative.

| Don't | Do instead |
|---|---|
| Purple/blue gradients, neon, gradient text | Flat warm neutrals + one accent (Tomato) |
| Glassmorphism / frosted blur cards everywhere | Solid surfaces; blur only on the floating cart bar over photos |
| Emoji as icons, 3D clay illustrations, sparkle ✨ icons | One consistent line icon set (Phosphor Regular, 1.5 px) |
| Every card with a big drop shadow | Hairline borders (1 px `line`) and tonal surfaces; shadow only on floating elements |
| Everything centred, oversized hero text with a tagline | Left-aligned content, real data first (address, ETA, order again) |
| Huge border radius on everything (24–32 px pills) | Restrained radius scale (see §4) |
| Generic stock "happy people eating" images | Restaurant's own dish photography, consistently cropped |
| Bouncy, slow, attention-seeking animations | Short, eased, purposeful motion (see §6) |
| Toasts that say "Success!" | Specific copy: "Added Pepperoni Pizza" |
| Skeletons with a rainbow shimmer | Subtle tonal pulse |
| Dense dashboards with 12 colourful charts | Few numbers, large, with one chart per question |

---

## 1. Colour

### 1.1 Brand & neutrals (light theme)

| Token | Hex | Use |
|---|---|---|
| `paper` | `#FBF8F3` | App background (warm off-white, never pure white) |
| `surface` | `#FFFFFF` | Cards, sheets, inputs |
| `surfaceSunken` | `#F3EEE6` | Grouped backgrounds, chips at rest, segmented control track |
| `line` | `#E8E1D6` | Hairline borders & dividers |
| `lineStrong` | `#D6CCBD` | Input borders, focused-adjacent |
| `ink` | `#1E1B16` | Primary text, primary dark buttons |
| `inkMuted` | `#5E574C` | Secondary text |
| `inkSubtle` | `#756D61` | Tertiary text, placeholders, disabled labels |
| `tomato` | `#D63D24` | **Primary accent**: primary CTA, active states, cart badge |
| `tomatoPressed` | `#AE2F1B` | Pressed CTA |
| `tomatoTint` | `#FCE9E4` | Selected chip background, light highlight |
| `basil` | `#2F7D4F` | Success, "Open now", veg tag, order complete |
| `basilTint` | `#E4F2E9` | |
| `saffron` | `#E8A317` | Rewards / points / tier (gold), ratings stars |
| `saffronTint` | `#FDF3DC` | Rewards backgrounds |
| `chili` | `#B42318` | Errors, destructive, allergy flags |
| `chiliTint` | `#FDECEA` | |
| `sky` | `#2563A8` | Info, links, driver on map |
| `skyTint` | `#E7EFF8` | |

Text on `tomato` is `#FFFFFF` in light mode (4.6:1 ✔ AA). In dark mode, text on `tomato` is `#14120F` (6.2:1 ✔).
`inkMuted` on `paper` = 6.7:1 ✔. `inkSubtle` on `paper` ≈ 4.8:1 ✔. Verify every new pair with a contrast test in `prime29_ui` (unit test that fails below 4.5:1).

### 1.2 Dark theme

| Token | Hex |
|---|---|
| `paper` | `#14120F` |
| `surface` | `#1D1A16` |
| `surfaceSunken` | `#26221D` |
| `line` | `#332E27` |
| `lineStrong` | `#463F35` |
| `ink` | `#F5F0E8` |
| `inkMuted` | `#BDB4A6` |
| `inkSubtle` | `#9A9183` |
| `tomato` | `#F26B52` (label text `#14120F`) |
| `basil` | `#4CAF78` |
| `saffron` | `#F2B636` |
| `chili` | `#F0624F` |
| `sky` | `#5B9BE0` |
Tints in dark mode = accent at 16% opacity over `surface`.

### 1.3 Restaurant brand colour
Restaurants may set `brand_color`. It is used **only** for: the restaurant page header accent line, its loyalty card background (darkened to pass contrast), and its logo ring. The **primary CTA stays Tomato** everywhere for consistency. Run brand colour through a contrast check; if it fails AA against white text, darken in HSL until it passes.

### 1.4 Merchant app status colours
Order columns use colour + icon + label (never colour alone):
- New → `tomato` (pulsing dot)
- Preparing → `saffron`
- Ready → `basil`
- Late (past promised time) → `chili` outline + "Late 4 min"
- Scheduled → `sky`

---

## 2. Typography

**Two families, both free on Google Fonts:**
- **Display — "Fraunces"** (soft optical serif, opsz axis, SOFT 50, WONK 0). Used sparingly: restaurant names on the restaurant page, big moments (order confirmed, reward unlocked, empty-state headlines), points balance. Gives the "menu" warmth that sans-only apps lack.
- **UI — "Geist"** (clean grotesk with great numerals). Everything else. Enable tabular figures (`FontFeature.tabularFigures()`) for all prices, totals, timers and points.

| Token | Family | Size / Line | Weight | Use |
|---|---|---|---|---|
| `displayL` | Fraunces | 40 / 44 | 600 | Order confirmed, points balance |
| `displayM` | Fraunces | 30 / 36 | 600 | Restaurant name, screen hero |
| `displayS` | Fraunces | 24 / 30 | 600 | Section heroes, empty states |
| `titleL` | Geist | 20 / 26 | 600 | Screen titles, sheet titles |
| `titleM` | Geist | 17 / 22 | 600 | Card titles, item names |
| `titleS` | Geist | 15 / 20 | 600 | List headers, group titles |
| `bodyL` | Geist | 17 / 24 | 400 | Primary body (default on phones) |
| `bodyM` | Geist | 15 / 22 | 400 | Descriptions |
| `bodyS` | Geist | 13 / 18 | 400 | Meta (ETA, distance, calories) |
| `label` | Geist | 15 / 20 | 600 | Buttons |
| `labelS` | Geist | 13 / 16 | 600 | Chips, badges (sentence case, never ALL CAPS except order code) |
| `price` | Geist | 17 / 22 | 600, tabular | Prices |
| `mono` | Geist Mono | 15 / 20 | 500 | Order short code "#A7K2" |

Rules:
- Minimum body size 15 px. Never go below 13 px for anything a user must read.
- Letter-spacing: display −0.5%, titles −0.2%, body 0.
- Max line length ~60 characters for descriptions.
- Scale with `MediaQuery.textScaler`; layouts must reflow (wrap, stack) — never clip prices or CTA labels.

---

## 3. Spacing & layout

**4 px base, 8 px rhythm.** Tokens: `s1 4`, `s2 8`, `s3 12`, `s4 16`, `s5 20`, `s6 24`, `s8 32`, `s10 40`, `s12 48`, `s16 64`.

- Screen horizontal padding: **20** (phones), **32** (tablet).
- Gap between sections: **32**. Between cards in a list: **12**. Inside cards: **16**.
- Bottom primary action area: 16 padding + safe area; button height **56**.
- Touch targets ≥ **48×48**.
- Grid (merchant/tablet/web): 12 columns, 24 gutter, max content width 1280.
- Breakpoints: compact < 600, medium 600–1023, expanded ≥ 1024.

---

## 4. Shape, borders, elevation

| Token | Radius | Use |
|---|---|---|
| `rXs` | 6 | Badges, tags |
| `rS` | 10 | Inputs, chips, small buttons |
| `rM` | 14 | Cards, images in lists, buttons |
| `rL` | 20 | Bottom sheets (top corners), large images |
| `rFull` | 999 | Avatars, cart count badge, steppers only |

- Borders: 1 px `line`. Focus ring: 2 px `ink` (light) / `ink` (dark) with 2 px offset.
- Elevation — only three levels:
  - `e0` flat (default, use borders)
  - `e1` floating bar / FAB: `0 4 16 rgba(30,27,22,0.08)` + `0 1 2 rgba(30,27,22,0.06)`
  - `e2` sheets & dialogs: `0 12 40 rgba(30,27,22,0.14)`
- Scrim: `ink` at 40%.

---

## 5. Iconography, imagery, illustration

- **Icons:** Phosphor (Regular weight, 24 px default, 20 px in dense rows). Filled variant only for selected tab and active states. Never mix icon sets.
- **Food photos:** 4:3 in lists and item sheet, 16:9 for restaurant covers. Always `BoxFit.cover`, rounded `rM`. Lazy load with a warm `surfaceSunken` placeholder + 200 ms fade-in. No image? Show a tasteful placeholder with the item's initial in Fraunces on `surfaceSunken` — never a broken icon.
- **Illustrations:** minimal two-tone line drawings (ink + tomato) for empty states, onboarding and the order tracker (bag, oven, scooter, house, store). Keep a consistent 2 px stroke. Optional Rive file for the tracker scene.
- **Logos:** restaurant logo in a 48 px circle with 1 px `line` ring.

---

## 6. Motion

### 6.1 Tokens
| Token | Duration | Curve | Use |
|---|---|---|---|
| `instant` | 90 ms | `easeOut` | Press feedback, toggles |
| `quick` | 160 ms | `Cubic(0.2, 0, 0, 1)` | Chips, small state changes, fades |
| `base` | 240 ms | `Cubic(0.2, 0, 0, 1)` (emphasized decel) | Most transitions, expanding cards |
| `gentle` | 360 ms | `Cubic(0.2, 0, 0, 1)` | Page transitions, sheet open |
| `exit` | 200 ms | `Cubic(0.3, 0, 1, 1)` (accelerate) | Things leaving |
| `spring` | — | `SpringDescription(mass:1, stiffness:420, damping:34)` | Sheets drag/release, cart badge bump |

Rule: **enter slower, exit faster.** Nothing longer than 400 ms except the order-confirmed moment (≤ 1.2 s total, skippable).

### 6.2 Signature motions
1. **Press:** every tappable card/button scales to 0.97 over `instant`, back on release; paired with light haptic for primary actions.
2. **Item → detail:** item photo is a `Hero` into the item sheet; sheet rises with `spring`; content fades up 8 px staggered 30 ms.
3. **Add to cart:** button label morphs "Add to cart · $18.49" → check icon → "Added" (240 ms), a small photo thumbnail arcs (quadratic bezier, 450 ms) to the floating cart bar; the cart count does a spring bump (scale 1 → 1.18 → 1) and the total rolls (animated digits). Medium haptic.
4. **Floating cart bar:** slides up from bottom (`gentle`) the first time an item is added; stays above tab bar.
5. **Category tabs:** active underline slides between tabs (`base`); content scroll-sync uses `Scrollable.ensureVisible` with `gentle`.
6. **Delivery ↔ Pickup switch:** thumb slides (`base`); restaurant list cross-fades with ETA/fee numbers rolling to new values.
7. **Modifier selection:** radio/checkbox fills with a 160 ms scale-in; price in sticky button rolls to new total; required-group header ticks from "Required" to "✓ Chosen".
8. **Place order:** button collapses into a circular progress (240 ms), then expands into the full-screen confirmation: check mark draws (stroke animation 500 ms), headline fades up, then tracker slides in.
9. **Order tracker:** progress line fills between steps (`gentle`); the current step icon has a slow, subtle breathing (opacity 1 ↔ 0.7, 1.6 s) — the only allowed idle animation, and disabled under reduce motion.
10. **Points earned / reward unlocked:** points counter rolls up; saffron ring fills to progress; on unlock, a short (600 ms) burst of 8 small saffron dots — no confetti storms.
11. **Swipe to remove (cart):** row slides out, height collapses (`exit`), undo snackbar.
12. **Page transitions:** shared-axis horizontal (push) on phones; fade-through for tab switches; on tablet, list/detail panes cross-fade.
13. **Merchant new order:** card drops into "New" column (slide down 16 px + fade, `base`), 2 px tomato pulse ring until acknowledged; dragging cards between columns snaps with `spring`.

### 6.3 Haptics
`selection` → chip/segment change; `light` → add/increase quantity; `medium` → add to cart, place order; `success` notification → order confirmed, reward unlocked; `warning` → validation error. Respect system settings.

### 6.4 Reduce motion
If `MediaQuery.disableAnimationsOf(context)` or platform reduce motion: replace movement with opacity cross-fades of `quick`, disable Hero arcs, breathing and bursts. Functionality unchanged.

---

## 7. Components (build in `prime29_ui`)

Each component: light/dark, all states (default, pressed, focused, disabled, loading, error), semantics label, golden test, Widgetbook story.

**Buttons**
- `PrimaryButton` — Tomato fill, white label (dark-ink label in dark mode), 56 h, `rM`, full width at bottom. Loading = spinner replaces label, width stays. Can show trailing price ("Add to cart · $18.49", price tabular).
- `SecondaryButton` — `ink` 1 px outline, ink label.
- `QuietButton` — text only, `ink`, underline on press.
- `IconButton` — 48 circle, `surfaceSunken`.
- `DestructiveButton` — `chili` text/outline (merchant).

**Inputs**
- `TextField` — 56 h, `surface`, 1 px `lineStrong`, `rS`, floating label, helper/error text below in `bodyS`. Error = `chili` border + icon + message.
- `AddressField` (Places autocomplete with recent addresses), `PhoneField` (+1 mask), `OtpField` (6 boxes, auto-fill), `SearchField` (sunken, icon left, clear button).
- `SegmentedSwitch` (Delivery | Pickup) — sunken track, white thumb with `e1`, 44 h.
- `Chip` (filter, choice), `QuantityStepper` (− 1 +, `rFull`, min 1, haptics), `RadioRow`, `CheckRow` with trailing "+$1.50", `PlacementPicker` (whole/left/right pizza icons), `TipSelector`, `TimeSlotPicker`.

**Display**
- `RestaurantCard` (cover 16:9, logo overlap, name `titleM`, meta row "Pizza · 25–35 min · $1.99 delivery · 1.2 mi", offer tag in saffron tint, closed state overlay "Opens 11:00 AM").
- `MenuItemTile` (text left, 96×96 photo right with "+" quick-add button overlapping bottom-right corner, badges, "from $" price).
- `CartLineTile`, `PriceBreakdown` (label left, tabular amount right, info "i" for fees → explanation sheet), `OrderStatusTracker`, `OrderCard`, `LoyaltyCard` (brand-colour card with points in Fraunces, tier, progress ring), `RewardTile`, `RatingStars`, `Badge`, `Tag`, `InfoBanner` (info/success/warning/error tints), `EmptyState` (illustration + display headline + one action), `Skeleton` (tonal pulse), `Toast/Snackbar` (ink background, white text, optional action "Undo").

**Containers**
- `AppScaffold`, `StickyBottomBar` (holds primary action, divider above), `Prime29BottomSheet` (drag handle, `rL` top corners, spring snap, max 92% height), `Dialog` (rare — only destructive confirmations), `SectionHeader`, `FloatingCartBar` (ink background, white text: "2 items · View cart · $27.40").

**Merchant-specific**
- `OrderBoardColumn`, `OrderTicketCard`, `PrepTimePicker` (big chips), `StatusPill`, `NewOrderAlertOverlay`, `MetricTile` (number in Fraunces, label, delta), `SideNav` (collapsible, icons + labels), `DataTable` (sortable, sticky header, row hover on web), `MenuTree` (drag-and-drop), `ImageCropField`, `HoursEditor`, `ZoneMapEditor`, `ToggleRow`.

---

## 8. Customer app — screen specs

**Navigation:** bottom bar with 4 tabs — **Home**, **Search**, **Orders**, **Rewards** — plus avatar (Account) top-right on Home. Floating cart bar above the tab bar when the cart is not empty. In single-brand mode: Menu, Deals, Orders, Rewards.

### 8.1 Welcome / location
- Full-bleed food photo (top 55%), below on `paper`: Fraunces headline "Good food, your way." one line of body copy, PrimaryButton "Use my location", QuietButton "Enter an address". No sign-up wall. Small "Sign in" link top-right.

### 8.2 Home
Top → bottom:
1. **Fulfillment header** (sticky, collapses on scroll): `SegmentedSwitch` Delivery|Pickup; row "Deliver to **Home · 214 Oak St** ▾" / "Pick up near **Midtown** ▾"; time pill "ASAP ▾".
2. Greeting in `titleL`: "Good evening, Maya".
3. **Order again** horizontal row (last 5 orders as compact cards with "Reorder").
4. Cuisine chips row (icon + label).
5. Active offers (max 3, horizontally scrolled, tinted cards, no gradients).
6. "Near you" vertical list of `RestaurantCard`s, sortable (Recommended / Fastest / Distance / Rating).

### 8.3 Restaurant
- Collapsing header: cover image → on scroll, collapses into a white app bar with restaurant name; back + search-in-menu + share icons.
- Info block: name in `displayM` (Fraunces), meta row (rating ★ 4.7 (1.2k) · Pizza · $$), status line in basil "Open until 11:00 PM" or chili "Closed · Opens 11:00 AM", mode-specific line "Delivery 25–35 min · $1.99 fee · $15 min".
- Rewards strip (saffron tint): "You have 640 pts · 360 to a free pizza" (or "Join rewards — earn on this order").
- Sticky category tabs; menu sections with `MenuItemTile`s; Popular section first.

### 8.4 Item sheet
- Bottom sheet, opens at 92%. Hero photo 4:3, name `titleL`, price, calories `bodyS`, description, allergens link.
- Modifier groups as sections: title, helper "Required · Choose 1" (chili text if user tried to submit without), options as `RadioRow`/`CheckRow` with price deltas, `PlacementPicker` for toppings when enabled.
- Special instructions (collapsed "Add a note").
- Sticky bottom: `QuantityStepper` + PrimaryButton "Add to cart · $18.49". If invalid on tap: sheet scrolls to the first missing group, which gently shakes (3 × 4 px, 240 ms) with warning haptic.

### 8.5 Cart (full-screen sheet)
- Restaurant name + mode + time (editable).
- Line items, swipe to delete, tap to edit. "Goes well with" horizontal row.
- Min-order progress bar if needed.
- Rewards & promo row → sheet.
- `PriceBreakdown`. Sticky "Go to checkout · $32.18".

### 8.6 Checkout
Single scroll with clear grouped sections on `surface` cards; each section has a title and an "Edit" quiet button. Tip selector as 5 equal chips with % and $ beneath. Payment row shows Apple Pay/Google Pay by default. Sticky bottom: total + "Place order". Legal line below in `bodyS`.

### 8.7 Order confirmed → Tracker
- Confirmation moment (§6.2 #8) → tracker:
  - Top: Fraunces headline that changes per step ("We've got your order", "Your food is being made", "On its way", "Ready for pickup!", "Enjoy your meal").
  - Big ETA "Arriving 7:42 PM" (tabular) with "in 18 min".
  - Illustration/map area (map with driver when out for delivery; store map + Directions for pickup).
  - Horizontal 5-step tracker with icons and labels; current step emphasised.
  - Pickup curbside: large PrimaryButton "I'm here" (enabled when within 0.5 mi or after ready).
  - Order summary collapsible, "Need help?" QuietButton.

### 8.8 Rewards
- Carousel of `LoyaltyCard`s (one per restaurant program).
- Selected program: points in `displayL`, tier badge, progress ring to next reward, tier progress bar ("1,240 / 1,500 to Silver").
- Rewards catalog grid: redeemable rewards first (full colour), locked ones show points needed (muted, no greyed-out photos — use a subtle lock tag).
- "How it works" (3 steps with small illustrations), Activity list, Refer a friend card.

### 8.9 Orders & Account
- Orders: Active (with mini tracker) and Past (cards with reorder). Receipt screen looks like a clean paper receipt (Geist Mono for order code).
- Account: profile, addresses, payment methods, notifications, dietary prefs, help, legal, sign out, delete account (in "Privacy & data").

### 8.10 Empty, loading, error states
- Empty: illustration + Fraunces headline + one-line body + one action. E.g. Cart empty → "Your bag is empty" / "Browse restaurants".
- Loading: skeletons that match final layout. Never a full-screen spinner except during payment.
- Errors: inline, human, actionable. "We couldn't reach the restaurant. Check your connection and try again." + Retry. Never show raw error codes (log them to Sentry).
- Closed restaurant: allow browsing; CTA becomes "Schedule for later".

---

## 9. Merchant app — screen specs

**Layout (tablet/web):** left `SideNav` (Orders, Menu, Promotions, Rewards, Customers, Reviews, Reports, Settings), top bar with location switcher, store status pill (Open / Busy +10 / Paused) and the current user. On phones: bottom nav with Orders, Menu, More.

The merchant app uses the same tokens but is **denser and calmer**: base text `bodyM`, cards with hairline borders, larger tap targets on order actions (64 h) for greasy-finger kitchen use.

### 9.1 Orders board
- 3 visible columns (New / Preparing / Ready), Completed collapsed in a drawer, "Later" tray chip in the top bar ("3 scheduled").
- `OrderTicketCard`: big order code (Geist Mono, `titleL`), customer first name, mode StatusPill, item count, countdown "Due 7:42 PM · 12 min" (turns chili when late), notes/allergy icon, member badge.
- New order overlay (if app is idle on another tab): full-width banner with chime, "New order #A7K2 · Pickup · $32.18 — View".
- Order detail (right panel on tablet, full screen on phone): items in large readable type, modifiers indented with placement ("Left half: Mushrooms"), notes highlighted in saffron tint, allergies in chili tint. Primary action at bottom changes with status: **Accept** (with prep chips) → **Mark ready** → **Picked up / Hand to driver**. Secondary: Print, Contact, Adjust, Cancel.

### 9.2 Menu
- Two-pane: left `MenuTree` (menus → categories → items, drag to reorder, search), right editor form with live customer-style preview card at the top.
- Sold-out toggles visible directly in the tree (fast 86-ing during rush).
- Modifier groups library tab.

### 9.3 Reports
- Row of 4 `MetricTile`s (Sales, Orders, Avg order, Avg prep) with delta vs previous period.
- One chart per card: Sales by hour (bars), Top items (horizontal bars), Delivery vs pickup (single stacked bar), Loyalty share (number + small line). Use `basil`/`ink`/`saffron` only; no rainbow palettes.

### 9.4 Settings, promotions, loyalty
Form-based screens with grouped `surface` cards, `ToggleRow`s, inline help text, and a sticky "Save changes" bar that appears only when something changed. Loyalty settings include a **live preview** of the customer's loyalty card and a plain-English summary ("Customers earn 10 points per $1. 1,000 points = free large pizza.").

---

## 10. Voice & copy

- Friendly, short, specific. Sentence case everywhere. American English.
- Use "you"; avoid jargon ("fulfillment" → "Delivery or pickup").
- Buttons are verbs: "Add to cart", "Place order", "Mark ready". Never "Submit", "OK".
- Explain fees: "Service fee helps run the platform. Delivery fee goes to your driver's trip." Tips: "100% of your tip goes to your driver."
- Errors say what happened + what to do. No blame, no exclamation marks.
- Celebrate lightly: "Nice — you earned 184 points."
- Times: "7:45 PM", "Today", "Tomorrow", "Fri, Dec 12". Money: "$18.49". Distance: "1.2 mi".

---

## 11. Accessibility checklist (must pass before each release)
- [ ] All text meets WCAG 2.2 AA contrast in light & dark
- [ ] 200% text scale: no clipped prices, buttons or nav labels
- [ ] Screen reader: logical order, every control labelled ("Add Pepperoni Pizza to cart, $14.99"), prices read as "14 dollars 99"
- [ ] Order status announced via `SemanticsService.announce` when it changes
- [ ] Focus visible and logical on web/keyboard (merchant)
- [ ] Touch targets ≥ 48 dp; merchant order actions ≥ 64 dp
- [ ] Reduce motion respected
- [ ] No information conveyed by colour alone

---

## 12. Implementation notes for `prime29_ui`
- `Prime29Tokens` as a `ThemeExtension` (colours, spacing, radius, motion, elevation) with `lerp` for smooth theme switching.
- `Prime29Theme.light()` / `.dark()` build `ThemeData` (Material 3, `useMaterial3: true`) and override component themes so default Material widgets already look on-brand.
- Access via `context.tokens.tomato`, `context.space.s4`, `context.motion.base`, `context.text.titleM`.
- Fonts bundled as assets (not fetched at runtime) via `google_fonts` with `GoogleFonts.config.allowRuntimeFetching = false`.
- Ship a **Widgetbook** app in `packages/prime29_ui/widgetbook` showing every component and state in light/dark at 100% and 200% text.
