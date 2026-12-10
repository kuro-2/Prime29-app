# DECISIONS.md

Choices made where the docs were ambiguous or the machine differed from the docs.

## Phase S — Setup (2026-12-10)
- **Project folder:** files arrived nested in `D:\Prime29-app\Prime29-app`; moved up to `D:\Prime29-app` to match CLAUDE.md §7.
- **Supabase CLI:** already installed via npm (v2.101.0), so it was not reinstalled with Scoop. Scoop is used only for the Stripe CLI.
- **PATH:** the machine PATH lacked `C:\Windows\System32` (breaks Scoop/Flutter). Added it to the *user* PATH (no admin needed).
- **Line endings:** `.gitattributes` forces LF for source files so iOS/Codemagic (macOS) builds and Dart formatting are consistent; Windows scripts keep CRLF.
- **Git identity:** repo-local `kuro-2` with the GitHub no-reply email.
