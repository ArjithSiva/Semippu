# Semippu (சேமிப்பு) — P3 FinMind

A zero-account, zero-database personal budgeting and scam-spotting app built for students and first earners.

## Status
- **Phase 0:** Complete (Git initialized, audit done, 3 design previews created, **Metro Poster** design and **Cloudflare Workers with Static Assets** architecture approved).
- **Foundation:** Complete — Flutter `app/` scaffolded (`web` + `android`), **Metro Poster** light/dark theme tokens, bundled `Baloo Thambi 2` & `Hind Madurai` TTFs, responsive `go_router` shell, Riverpod 3.x theme controller, pinch-zoom preserved in `web/index.html`, and stub screens for all 8 screens.
- **Phase 1:** Complete — **Onboarding** (online AI ZDR disclosure + offline-only mode, student / first-earner profile, `INR ₹`, Tamil prep), **Home** dashboard hub, **Budget** (pure-Dart math, stateless in-memory + Reset, **Safe to spend today**, `50/30/20` + `Hostel/PG` + `At Home / 1st Job` + validated `Custom`, editable student line items, `CustomPainter` animated bar, **Impulse Check**, **EMI True Cost**, **Mini Sinking Fund**, **Emergency Buffer**), and **Help** (`1930`, `cybercrime.gov.in`, calm ephemeral **First 60 Minutes If Scammed** checklist).
- **Phase 2:** Complete — **Versioned JSON content** (`content/manifest.json`, 10 lessons, 7 labelled practice scenarios with exact span markers, bundled in `app/assets/content/`), offline-first `ContentRepository` (Riverpod 3.x `AsyncNotifier`, strict validation before caching in `shared_preferences`), **Lessons** (topic filter + **UPI "Pay vs. Receive" PIN Sanity Check**), **Practice Chat** (permanent Practice banner, zero clickable links, post-answer animated **Scam Highlighter** with numbered reasons), **Score** breakdown, and **6-Tap Offline Scam Red-Flag Checklist** (never labels any message `"safe"`).
- **Phase 3:** Complete — client-side **Privacy Masker** (`message_masker.dart`), deterministic **Link Checker** (`link_checker.dart`: shorteners, Punycode, mixed-script homographs, IP URLs, `@` tricks, obfuscated `[.]` links, look-alike bank/gov domains, `http://`), offline heuristic engine (`scam_eval_engine.dart`), same-origin **Cloudflare Worker with Static Assets** (`worker/src/index.ts`, `wrangler.jsonc`, Groq ZDR proxy, zero body logging, strict `"safe"` sanitization), live **Check a message** screen with masking preview & offline-only mode, and 28-item labelled evaluation dataset (`test_data/scam_checker_eval.v1.json`).
- **Phase 4:** Complete — **Tamil (`ta`) localization** (`app_strings.dart`, `locale_controller.dart` persisting only `'en'`/`'ta'`, `content/lessons/ta/lessons.v1.json` 10 lessons + `content/scenarios/ta/scenarios.v1.json` 7 scenarios mirrored in `app/assets/content/`), 360px + 1.3x text-scale Tamil glyph/overflow tests, **Android release signing** (`applicationId: in.semippu.app`, `INTERNET` permission only), **GitHub Actions APK release workflow** (`.github/workflows/release-apk.yml`), and **Cloudflare Workers Static Assets SPA** (`not_found_handling: "single-page-application"`, `sync-content.mjs`, `deploy:dry-run`).
- **Status:** All v1 phases (0–4) built and verified locally — ready for live Cloudflare deploy and tagged APK release.

## Local Evaluation Commands
```powershell
# Offline accuracy report (zero API key required)
cd app
flutter test test/scam_phase3_test.dart

# Worker tests + typecheck
cd ..\worker
npm test
npm run typecheck

# Live Worker + Groq ZDR local dev (after copying .dev.vars.example -> .dev.vars)
npx wrangler dev
```

## Design & Tech Stack
- **Design:** **Metro Poster** — Newsprint `#F5F3EC`, Cobalt Signal `#1B4FD8`, Vermilion `#D92B2B`, Marigold `#FFD12A`, Ink Black `#141414`, Mint Receipt `#1E8755` (+ dark mode tokens). Bundled **`Baloo Thambi 2`** (variable TTF) & **`Hind Madurai`** (400/500/600/700 TTFs) in `app/assets/fonts/` for offline English & Tamil rendering.
- **App:** Flutter `3.50.4` (Dart `3.14.4`) + standalone **`material_ui` `1.1.0`** + Riverpod `3.5.0` (`Notifier` / `NotifierProvider`) + `go_router` `18.2.1` + `shared_preferences` `2.5.6` + `http` `1.7.0` + `flutter_animate` `4.5.2` + `intl` `0.20.3`.
- **Hosting & AI:** **Cloudflare Workers with Static Assets** (Flutter web build + versioned JSON content + `/api/*` Groq proxy with Zero Data Retention).
- **Mobile:** Android APK distributed via GitHub Releases.

## Local Setup & Verification Commands
```powershell
cd app
flutter pub get
flutter analyze
flutter test
flutter build web --release
```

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
- [app/](app/) — Flutter web + Android app
