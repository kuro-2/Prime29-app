# SETUP.md — Machine setup, repo & Supabase (do this BEFORE phase P0)

> **For Claude Code:** Do every step in this file, in order, on the user's **Windows** PC. Use **PowerShell**.
> Before installing anything, check whether it is already installed (`<tool> --version`) and skip it if it is.
> Some steps need the user: an **admin prompt**, a **restart**, a **browser login**, or a click in Android Studio. When you reach one, stop and tell the user exactly what to click or type, then continue after they confirm.
> Never print secrets in chat, never commit them, and never put them in any tracked file.

---

## 0. Fixed project facts

| Item | Value |
|---|---|
| OS | Windows (PowerShell) |
| Project folder | **`D:\Prime29-app`** (all code lives here, nowhere else) |
| Tools folder | `D:\dev` (Flutter SDK, Android SDK if moved, etc.) |
| GitHub repo | **https://github.com/kuro-2/Prime29-app.git** |
| GitHub account | **kuro-2** (every commit & push uses this account) |
| Default branch | `main` |
| Supabase project URL | `https://pbnqaeatmpnbpsjtpxzi.supabase.co` |
| Supabase project ref | `pbnqaeatmpnbpsjtpxzi` |
| Supabase publishable key | in `env/dev.json` (git-ignored), key `SUPABASE_PUBLISHABLE_KEY` |
| Supabase DB password | in `.env.local` (git-ignored), key `SUPABASE_DB_PASSWORD`. **Never** in any tracked file |
| Platform priority | **iOS first**, Android fully release-ready too (see CLAUDE.md §7) |

---

## 1. Secrets & .gitignore (FIRST — before any `git add`)

1. Confirm `D:\Prime29-app\.gitignore` exists and contains at least:
   ```
   .env
   .env.*
   !.env.example
   env/*.json
   !env/example.json
   supabase/.temp/
   supabase/.branches/
   **/ios/Runner/GoogleService-Info.plist
   **/android/app/google-services.json
   *.jks
   *.keystore
   key.properties
   *.p8
   *.p12
   *.mobileprovision
   .dart_tool/
   build/
   .idea/
   ```
2. Confirm `.env.local` and `env/dev.json` exist (the user placed them there) and that `git check-ignore .env.local env/dev.json` prints both paths. If either is not ignored, **stop and fix before continuing**.
3. Create committed templates without real values: `.env.example` and `env/example.json`.
4. Note: the DB password contains an `@`. Inside a Postgres connection URL it must be URL-encoded as `%40`. Use the `SUPABASE_DB_URL` value from `.env.local`, which is already encoded.

## 2. Install the tools (winget first, Scoop for the rest)

Run `winget --version` to confirm winget is available. If a `winget` ID below is not found, run `winget search <name>` and use the correct ID.

```powershell
winget install --id Git.Git -e
winget install --id GitHub.cli -e
winget install --id Google.Chrome -e
winget install --id OpenJS.NodeJS.LTS -e
winget install --id Google.AndroidStudio -e
winget install --id Docker.DockerDesktop -e      # optional but recommended (local Supabase, function testing)
```

Scoop (no admin needed) for the Supabase CLI and Stripe CLI:
```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
irm get.scoop.sh | iex
scoop bucket add supabase https://github.com/supabase/scoop-bucket.git
scoop install supabase
scoop bucket add stripe https://github.com/stripe/scoop-stripe-cli.git
scoop install stripe
```

Docker Desktop needs WSL 2. If `wsl --status` shows it is missing, ask the user to run `wsl --install` in an **admin** PowerShell and restart.

After installs, open a **new** PowerShell so PATH updates apply.

## 3. Flutter SDK

```powershell
New-Item -ItemType Directory -Force D:\dev | Out-Null
git clone https://github.com/flutter/flutter.git -b stable D:\dev\flutter
[Environment]::SetEnvironmentVariable("Path", [Environment]::GetEnvironmentVariable("Path","User") + ";D:\dev\flutter\bin", "User")
```
Open a new PowerShell, then:
```powershell
flutter --version
flutter precache --android --web
flutter config --enable-web
flutter doctor -v
```

### Android toolchain
1. Ask the user to open **Android Studio** once → finish the setup wizard (Standard) → **More Actions → SDK Manager**: install latest Android SDK Platform, **SDK Command-line Tools (latest)**, Platform-Tools, Build-Tools, Emulator.
2. Then:
   ```powershell
   flutter doctor --android-licenses     # user types 'y' to accept each
   ```
3. Ask the user to create an emulator: **Device Manager → Create device → Pixel 8 → latest system image**.
4. `flutter emulators` should list it.

### iOS toolchain on Windows (read carefully)
Windows **cannot** run Xcode, the iOS Simulator, or build an iOS app locally. Because iOS is the priority, set up this path:
1. **Codemagic** (cloud Mac build service) connected to `kuro-2/Prime29-app`. Claude Code adds a `codemagic.yaml` in phase P0 that builds the iOS apps on every push to `main` and uploads to **TestFlight**. The user installs TestFlight on their iPhone to test each build.
2. The user needs an **Apple Developer Program** account ($99/yr) and creates an **App Store Connect API key** (.p8). That key is added in Codemagic's UI as a secret, **never** in the repo.
3. For live debugging on an iPhone (hot reload, iOS crash debugging), the user will need access to a Mac, such as a rented cloud Mac (MacinCloud or similar) or a borrowed one. Until then, develop on the Android emulator and Chrome, and verify iOS through TestFlight builds.
4. Claude Code must still write and maintain everything iOS needs: `ios/` project settings, `Info.plist` permission strings, entitlements (Sign in with Apple, Apple Pay, Push), Podfile, bundle IDs, and app icons/launch screens.

`flutter doctor` will show an iOS/Xcode warning on Windows. That is expected; everything else must be ✓.

## 4. VS Code

```powershell
code --install-extension Dart-Code.dart-code
code --install-extension Dart-Code.flutter
code --install-extension Anthropic.claude-code   # skip if already installed
```
Add `.vscode/launch.json` with configs: *Customer (dev)*, *Merchant (dev, Chrome)*, *Merchant (dev, tablet emulator)*, each passing `--dart-define-from-file=env/dev.json` and the right flavor.

## 5. Git & GitHub (account: kuro-2)

1. `gh auth status`. If not logged in as **kuro-2**, ask the user to run `gh auth login` → GitHub.com → HTTPS → login with browser → sign in as **kuro-2**. Then `gh auth setup-git`.
2. Set identity **for this repo only** (ask the user for their email, or use the GitHub no-reply address shown at github.com/settings/emails):
   ```powershell
   cd D:\Prime29-app
   git config user.name "kuro-2"
   git config user.email "<email from user>"
   ```
3. Connect the folder to the repo:
   ```powershell
   cd D:\Prime29-app
   git init -b main                    # skip if .git already exists
   git remote add origin https://github.com/kuro-2/Prime29-app.git   # or 'set-url' if it exists
   git fetch origin
   ```
   - If the remote already has commits: `git pull origin main --allow-unrelated-histories`. If there are conflicts, **stop and show the user**.
4. Check `git status`: no `.env.local`, `env/dev.json`, keys or keystores may appear. Then:
   ```powershell
   git add .
   git commit -m "chore: project docs and setup"
   git push -u origin main
   ```

### Ongoing git rules
- Small commits with clear messages (`feat(customer): item sheet [P3]`).
- Commit after each finished task. **Push to `origin main` at the end of every task that passes format/analyze/tests**, and always at the end of each phase.
- Never `git push --force`, never rewrite pushed history, never commit secrets. Run `git status` and check the staged files before every commit.
- If a secret is ever committed, stop and tell the user immediately. They must rotate it in Supabase/Stripe.

## 6. Supabase (hosted project pbnqaeatmpnbpsjtpxzi)

The hosted project is the **dev/staging** backend for now. A separate prod project will be created before launch.

```powershell
cd D:\Prime29-app
supabase --version
supabase login                       # opens the browser: the user approves
supabase init                        # only if the supabase/ folder does not exist yet
# load the DB password from .env.local without printing it:
$env:SUPABASE_DB_PASSWORD = (Select-String -Path .env.local -Pattern '^SUPABASE_DB_PASSWORD=(.*)$').Matches[0].Groups[1].Value
supabase link --project-ref pbnqaeatmpnbpsjtpxzi
```

Rules:
- Schema changes are **only** made as migration files in `supabase/migrations/`, applied with `supabase db push`. Never edit tables in the dashboard by hand.
- **Never run `supabase db reset --linked`** or anything that drops remote data without asking the user first.
- Seed the hosted DB by running `supabase/seed.sql` through `psql "$env:SUPABASE_DB_URL"` (from `.env.local`), and only after asking.
- Edge Function secrets (Stripe secret key, Twilio, Resend, Google server key, DoorDash) go in with `supabase secrets set NAME=value`, and are listed in `.env.example` with empty values.
- Deploy functions with `supabase functions deploy <name>`.
- If Docker Desktop is running, you may also use `supabase start` for a local stack to test migrations before pushing them.

## 7. Flutter app config values

`env/dev.json` (git-ignored, already provided) holds:
```json
{
  "APP_ENV": "dev",
  "SUPABASE_URL": "https://pbnqaeatmpnbpsjtpxzi.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "<provided>",
  "STRIPE_PUBLISHABLE_KEY": "",
  "GOOGLE_MAPS_API_KEY": "",
  "SENTRY_DSN": "",
  "POSTHOG_KEY": ""
}
```
Empty values are filled in when the related phase begins. Ask the user for them then.

## 8. Verify (all must pass, then tell the user setup is done)

- [ ] `flutter doctor -v`: Flutter, Android toolchain, Chrome, VS Code ✓ (Xcode warning is OK on Windows)
- [ ] `git remote -v` shows `kuro-2/Prime29-app`, `gh auth status` shows **kuro-2**
- [ ] `git check-ignore .env.local env/dev.json` lists both files
- [ ] `supabase projects list` shows `pbnqaeatmpnbpsjtpxzi` as linked
- [ ] `node -v`, `stripe --version`, `supabase --version` work
- [ ] An Android emulator boots (`flutter emulators --launch <id>`)
- [ ] First commit is visible on GitHub
