# Semippu (சேமிப்பு) — P3 FinMind

A zero-account, zero-database personal budgeting and scam-spotting app built for students and first earners.

## Status
- **Phase 0:** Complete (Git initialized, audit done, 3 design previews created, **Metro Poster** design and **Cloudflare Workers with Static Assets** architecture approved).
- **Foundation (Docs):** Complete (`AGENTS.md`, `README.md`, `headsup.md`, `deployment.md`).
- **Next:** Install Flutter 3.50.x + Android build tools locally and confirm `flutter doctor` is green before scaffolding `app/`.

## Design & Tech Stack
- **Design:** **Metro Poster** — Newsprint `#F5F3EC`, Cobalt Signal `#1B4FD8`, Vermilion `#D92B2B`, Marigold `#FFD12A`, Ink Black `#141414` (+ dark mode). Bundled **`Baloo Thambi 2`** (headings) & **`Hind Madurai`** (body) TTFs for offline English & Tamil rendering.
- **App:** Flutter 3.50.x (Dart 3.14.x) + Riverpod 3.x (`Notifier` / `AsyncNotifier` / `Ref`) + `go_router`.
- **Hosting & AI:** **Cloudflare Workers with Static Assets** (Flutter web build + versioned JSON content + `/api/*` Groq proxy with Zero Data Retention).
- **Mobile:** Android APK distributed via GitHub Releases.

## Key Rules
- No accounts, no cloud DB, no logging of personal input.
- Sensitive numbers are masked client-side before sending text to AI.
- Offline-only message checker works even if the user declines AI consent (deterministic Dart URL/look-alike/shortened-link checks).
- Dart handles all budget math (default **50 / 30 / 20** Needs / Wants / Savings preset).
- Never labels any message `"safe"`. No investment advice. Practice chats have zero live links.
- Quick access to **1930** and **`cybercrime.gov.in`** from every screen.

## Files
- [SEMIPPU_PLAN_v3.md](SEMIPPU_PLAN_v3.md) — source of truth plan
- [AGENTS.md](AGENTS.md) — project engineering, privacy, safety, and design rules
- [headsup.md](headsup.md) — running notes, decisions, and gotchas
- [deployment.md](deployment.md) — Cloudflare Workers with Static Assets + Groq ZDR + APK guide
- [design-preview/index.html](design-preview/index.html) — Phase 0 interactive design preview
