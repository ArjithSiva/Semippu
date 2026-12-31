# Semippu (P3 FinMind) — Project Rules

## Stack & Hosting
- **App:** Flutter 3.50.x (Dart 3.14.x), **Riverpod 3.x** (use unified `Notifier` / `AsyncNotifier` / `Ref` with `ref.mounted` checks; never legacy `StateNotifierProvider`, `StateProvider`, or `ChangeNotifierProvider`).
- **Routing:** `go_router` with responsive mobile bottom bar (`<600px`) / desktop navigation rail.
- **Web + API:** **Cloudflare Workers with Static Assets** (one same-origin deployment serving the Flutter web build, versioned JSONs, and `/api/*` Groq proxy).
- **AI Provider:** Groq API called strictly server-side from the Worker with **Zero Data Retention (ZDR)** enabled. `GROQ_API_KEY` and `GROQ_MODEL` are Worker environment variables (never hardcoded, never in the client).
- **Mobile:** Android APK built for **GitHub Releases**.
- **Packages:** `flutter_riverpod`, `go_router`, `shared_preferences`, `http`, `flutter_animate`, `flutter_localizations`, `intl`.

## Design System: Metro Poster
- **Visual identity:** Bold civic-transit neo-brutalism — crisp ink borders (`2–2.5px`), flat offset shadows, high-contrast warning tags, zero generic Material 3 card defaults.
- **Light mode tokens:** Newsprint `#F5F3EC`, Ink Black `#141414`, Cobalt Signal `#1B4FD8`, Vermilion `#D92B2B`, Marigold `#FFD12A`, Mint Receipt `#1E8755`, Surface `#FFFFFF`.
- **Dark mode tokens (True AMOLED):** Carbon `#000000`, Panel `#000000`, Panel Alt `#0E0E0E`, Ivory `#F5F3EC`, Bright Signal `#7AA6FF`, Marigold `#FFD12A`, Coral Alert `#FF7878`, Mint Light `#4ADE96`.
- **Typography:** Bundle **`Baloo Thambi 2`** (headings) and **`Hind Madurai`** (body/UI) TTFs in `app/assets/fonts/` so Tamil and Latin glyphs render offline without network requests.
- **Motion:** Core controls snappy (`<200ms`). Respect `MediaQuery.disableAnimationsOf(context)`. Use `flutter_animate` for staggered post-answer red-flag reveals and `TweenAnimationBuilder` / `CustomPainter` for the budget allocation bar.

## Zero-DB Privacy Rules
- No accounts, no login, no cloud database.
- Personal input is never stored or logged on the client or Worker.
- Mask sensitive digits/numbers (phone, OTP, account, UPI, card, Aadhaar-like sequences) **client-side** before sending any text to `/api/*`.
- Clearly disclose when text is sent to an online AI service (Groq ZDR enabled).
- Secrets stay strictly server-side in Cloudflare Worker secrets; never commit `.env` or `.dev.vars`.

## Safety & Honesty Rules
- Pure **Dart code** handles all budget math (default **50 / 30 / 20** Needs / Wants / Savings preset with editable amounts and student-friendly categories) and all URL / look-alike / shortened-link checks.
- **Offline-only mode:** If the user declines online AI consent or is offline, keep the message checker usable with deterministic Dart link/number checks and state clearly that AI text analysis is off.
- **Never label any message `"safe"`** — even when zero warning signs are found.
- No investment advice.
- Practice chat screens are **always labelled as practice**, with **zero live/clickable links**.
- Surface **1930** and **`cybercrime.gov.in`** help quickly from every screen.

## UX, Accessibility & Localization
- Keep pinch-zoom enabled (never disable viewport scaling).
- WCAG AA contrast (`>= 4.5:1`) for normal text in both light and dark modes.
- Responsive from **360px** mobile to desktop.
- Tamil (`ta`) localization readiness from Phase 1 (ARB / `flutter_localizations`, generous Tamil line height).

## Workflow & Documentation Rule
- Build one phase at a time after explicit user approval, showing test results before moving on.
- Do not invent real-world data.
- Update `README.md`, `headsup.md`, and `deployment.md` with every meaningful change.
