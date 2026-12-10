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
