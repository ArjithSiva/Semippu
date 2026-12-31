# Heads Up — Semippu Decisions & Gotchas

Running log of decisions, risks, and reminders. Update with every change.

## Spending Analysis Locked Decisions (2026-12-30)
- **Live URL & Repo:** `https://semippu.sec24ci016.workers.dev/#/home` | `https://github.com/arjithsiva/semippu.git`.
- **Navigation / Design:** **Option A** — dedicated `/spending` screen reached from Budget, Metro Poster theme, existing blue/yellow `₹` logo unchanged.
- **Data source & format:** **CSV first** (SBI, HDFC, ICICI, Axis, Indian Bank / Canara layouts; preamble metadata & trailing summary rows skipped). PDF/binary/Excel files rejected clearly; PDF deferred as a separate optional phase.
- **Persistence:** **Option 1** — in-memory by default, with an opt-in local-only "Remember on this device" toggle and a prominent **Delete all data** button that clears session, overrides, and saved toggle. Re-importing replaces the current dataset by default.
- **Privacy / AI:** 100% pure-Dart on-device parsing, rule-based categorization (including `UPI/...` merchant extraction in Phase 2), and anomaly detection — **zero AI on transactions**.
- **Anomaly threshold:** Top 5 debits + `>= 2.5x` category median or `>= 3x` overall median, with a short plain-language reason shown beside each flagged item.
- **Dark mode tokens:** Aligned `AGENTS.md` to match the existing **True AMOLED `#000000`** tokens in `app/lib/app/theme/metro_tokens.dart`.
- **File picker note:** Added `file_picker: ^13.6.3` (use `withData: true` / `bytes` so Web and Android behave identically).
- **Phase 4 PWA note:** Verify the production web build ships an active service worker for PWA installability and true flight-mode reload on Cloudflare Workers.

## Spending Analysis — Phase 4 Verification Notes
- **Critical PWA finding & fix:** Flutter `3.50.4`'s generated `flutter_service_worker.js` (815 bytes) is only a deprecation stub that unregisters itself. Created `app/web/sw.js` (`semippu-shell-v1.1.0`) and registered it from `app/web/index.html`: precaches app shell, bundled TTF fonts, icons, sample CSV, and `/content/*` JSONs for true flight-mode reload, and explicitly **never caches `/api/*`**.
- **Android compatibility audit (`android_file_picker 2.4.1`):** Zero storage permissions merged (only SAF `<queries>` intents: `GET_CONTENT`, `OPEN_DOCUMENT`, `OPEN_DOCUMENT_TREE`, `CREATE_DOCUMENT`); `compileSdk = flutter.compileSdkVersion`, `minSdk = 21`, Java 17 / Kotlin JVM 17, AGP 9 built-in Kotlin aware — matches `app/android/app/build.gradle.kts` and `.github/workflows/release-apk.yml`. `MainActivity.kt` keeps ``package `in`.semippu.app`` intact.
- **Full regression & bundle:** `flutter analyze` (0 issues), `flutter test` (65/65 passed), `flutter build web --release` (succeeded + Wasm dry run succeeded), `worker/` `vitest` (7/7), `tsc --noEmit` (0 errors), `wrangler deploy --dry-run` (87 static assets synced cleanly; `worker/src/index.ts` untouched).
- **No commit/push/deploy performed yet** — awaiting user approval for Cloudflare deploy and `v1.1.0` APK release tag.

## Spending Analysis — Phase 3 Implementation Notes
- Added `/spending` route in `app/lib/app/router/app_router.dart` (`CustomTransitionPage`, fade `<200ms`, respects `disableAnimationsOf`) and added an "Analyze Spending (CSV)" entry card in `app/lib/features/budget/budget_screen.dart` (keeps 5-tab bar unchanged).
- Created `app/lib/features/spending/spending_charts.dart` (`PlanComparisonBars`, `MonthlyTrendChart`, `CategoryBreakdownBars` using pure-Dart `CustomPainter` & `TweenAnimationBuilder` honoring reduced motion in both light and AMOLED `#000000` dark modes).
- Created `app/lib/features/spending/category_override_sheet.dart` (themed Metro Poster bottom sheets for editing category/bucket + `"Apply to all matching"` merchant rule, and Delete All Data confirmation).
- Created `app/lib/features/spending/spending_screen.dart` (Privacy & Option 1 header, `file_picker` `withData: true` + sample loader, Step 2 column mapping & preview table before import, Step 3 dashboard with 50/30/20 comparison, monthly trend, interactive category filter, top 5 & flagged anomalies, and editable transactions list).
- Extended `app/lib/app/locale/app_strings.dart` with full English & Tamil (`ta`) copy for `/spending` (categories, buckets, denominators, anomaly reasons, errors, confirmations).
- Updated `app/web/manifest.json` (`Semippu`, standalone, `#F5F3EC` / `#1B4FD8`, existing blue/yellow `₹` icons untouched) and `app/web/index.html` (`theme-color` meta tags for light/dark, pinch-zoom preserved).
- Added widget test suite `app/test/spending_screen_test.dart`.

## Spending Analysis — Phase 2 Implementation Notes
- Created `app/lib/core/spending/categorizer.dart` (locale-neutral `SpendingCategory` enum, `normalizeMerchantKey` stripping `UPI`/`POS`/`IMPS`/`NEFT`, UTRs, and `@handle` suffixes, ordered student rule table covering RD/FD savings, self-transfers, refunds, ATM cash kept as spending, and fallback `other`, plus per-transaction & `"apply to all matching"` merchant rules).
- Created `app/lib/core/spending/spending_analytics.dart` (`MonthlySpendingSummary`, `CategoryBreakdownItem`, `PlanComparison` with explicit `PlanDenominatorSource` and zero `NaN`/`Infinity`, top 5 debits, and structured `AnomalyFlag` with `>= 2.5×` category median for `>= 3` debits or `>= 3×` overall median).
- Created `app/lib/features/spending/spending_controller.dart` (`SpendingNotifier` with Option 1 persistence: strictly in-memory by default, opt-in `shared_preferences` storage for structured JSON only, wipe on toggle-off, full wipe on `deleteAllData()`, replace-on-reimport preserving saved merchant rules).
- Added unit test suite `app/test/spending_analytics_test.dart` (covering rules, overrides, refunds/transfers/ATM, edge cases, Option 1 persistence, and end-to-end `sample_statement.csv` run).

## Spending Analysis — Phase 1 Implementation Notes
- Created `app/lib/core/spending/spending_models.dart` (`SpendingBucket`, `StatementParseException`, `RawStatementTable`, `ColumnMapping`, `StatementTransaction`, `StatementParseResult`).
- Created `app/lib/core/spending/csv_parser.dart` (rejects PDF/XLSX/XLS/images/binary/empty/>5 MB, handles UTF-8 BOM + Latin-1 fallback + UTF-16 BOM, delimiter sniffing, RFC-4180 quote parsing, preamble/summary skipping, auto column mapping for Indian bank headers, Indian date & currency parsing, and `UPI/...` merchant hint extraction).
- Added anonymized 3-month demo CSV at `app/assets/sample_data/sample_statement.csv` (36 transactions, total debits `35,931.00`, total credits `36,299.00`).
- Added unit test suite `app/test/csv_parser_test.dart`.

## Locked Decisions (Phase 0 Approval)
- **Visual design:** Switched from `Tangerine chat` to **Metro Poster** (bold civic-transit neo-brutalism). Bundled `BalooThambi2-Variable.ttf` and `HindMadurai-{Regular,Medium,SemiBold,Bold}.ttf` (with OFL licenses) inside `app/assets/fonts/` so Tamil and Latin text work offline in the Android APK.
- **Hosting:** Switched from separate Cloudflare Pages + Worker to **Cloudflare Workers with Static Assets** (single same-origin deployment for Flutter web, versioned JSONs, and `/api/*` Groq proxy).
- **State management:** **Riverpod 3.x** (`3.5.0`) only (`Notifier` / `AsyncNotifier` / `Ref` + `ref.mounted`). Do not use legacy `StateNotifierProvider`, `StateProvider`, or `ChangeNotifierProvider`.
- **Budget preset:** Default **50 / 30 / 20** (Needs / Wants / Savings), editable with student-friendly categories. Pure Dart math only.
- **Offline-only checker:** If a user declines online AI consent (or is offline), keep the message checker usable with deterministic Dart URL / look-alike / shortened-link checks and state clearly that AI text analysis is off.
- **Groq model:** Keep `GROQ_MODEL` strictly configurable via Worker environment variable; never hardcode a model ID in code. Select the production model during Phase 3 accuracy evaluation.

## Phase 4 Implementation Notes
- **Tamil (`ta`) localization:** `locale_controller.dart` stores only `'en'` or `'ta'` in `shared_preferences`; `ContentBundleNotifier` watches `localeProvider` and switches between bundled English and Tamil lessons/scenarios automatically with independent per-locale cache keys.
- **Android package ID:** Configured as `in.semippu.app` (`app/android/app/build.gradle.kts`) with app label `Semippu` and only `INTERNET` permission declared.
- **Zero-local-Android-Studio APK releases:** `.github/workflows/release-apk.yml` builds and uploads `app-release.apk` + `.sha256` to GitHub Releases on `v*` tags using repository secrets (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`).
- **Workers SPA routing:** `worker/wrangler.jsonc` sets `not_found_handling: "single-page-application"` alongside `run_worker_first: ["/api/*"]`.

## Phase 3 Implementation Notes
- **Client-side masking before network:** `message_masker.dart` replaces UPI IDs, currency amounts, 12+ digit card/account/Aadhaar-like sequences, Indian mobile numbers, 10-digit numbers, and contextual OTP/PIN codes with `[UPI_ID]`, `[AMOUNT]`, `[NUMBER]`, `[PHONE]`, `[OTP]` before any `/api/check` request.
- **Deterministic link inspection:** `link_checker.dart` flags shorteners, Punycode (`xn--`), mixed-script homographs, IP URLs, `@` credential tricks, obfuscated `[.]` links, suspicious TLDs, non-HTTPS `http://`, and bank/UPI/courier/gov look-alikes.
- **Strict `"safe"` guardrail:** Both `AiCheckResult.fromJson` (Dart) and `sanitizeCheckResult` (Worker) rewrite/reject accidental `"safe"` verdicts.
- **Recommended current active Groq models for `GROQ_MODEL` (configured in env, never hardcoded):**
  - `openai/gpt-oss-120b` (flagship reasoning model — Worker sends `include_reasoning: false`)
  - `openai/gpt-oss-20b` (fast reasoning alternative — Worker sends `include_reasoning: false`)
  - `qwen/qwen3.8-27b` (low-latency multilingual option — Worker sends `reasoning_format: "hidden"` and `reasoning_effort: "none"`)
  - *(Note: `llama-3.1-8b-instant`, `llama-3.3-70b-versatile`, and `qwen/qwen3.6-27b` are deprecated on Groq's free/Developer tiers.)*
- **Zero logging:** `worker/src/index.ts` never calls `console.log` on request or response bodies.

## Phase 2 Implementation Notes
- **Dual-path versioned content:** Source JSONs live in `content/` (served statically by Cloudflare Workers Static Assets later) with identical offline first-run copies bundled in `app/assets/content/` and declared in `app/pubspec.yaml`.
- **Strict validation before caching:** `ContentRepository` parses & validates every remote JSON (including verifying every scenario flag substring exists inside its message) before caching public content in `shared_preferences`. Corrupted caches fall back cleanly to bundled assets.
- **Practice chat safety:** `ScamMessageText` uses strictly non-interactive `SelectableText` / `TextSpan`s — zero `TapGestureRecognizer`s and zero `launchUrl` calls. Highlights stay hidden until after the user picks a choice.
- **No `"safe"` verdict:** Both the "verify before acting" scenario and the 6-tap offline checklist explicitly state that zero warning signs never prove a message is `"safe"`.

## Phase 1 Implementation Notes
- **Stateless in-memory defaults:** Onboarding, Budget, and Help checklist hold state in memory (`Notifier` / local widget state) with explicit `Reset` actions — zero personal input persisted or logged.
- **Exact rupee rounding:** `computeBudgetAllocation()` uses largest-remainder integer rounding so `needsAmount + wantsAmount + savingsAmount == income` always holds exactly when percentages total 100%.
- **Division & negative guards:** All calculators (`budget_math.dart`) clamp negative inputs to `0`, guard `daysLeft <= 0`, `months <= 0`, `hourlyRate <= 0`, and `monthlySavings <= 0`, and never emit investment product advice.
- **Phase 2–3 backlog added to `SEMIPPU_PLAN_v3.md`:** UPI "Pay vs. Receive" PIN sanity check + 6-tap offline scam red-flag checklist.

## Flutter 3.50 Gotchas
- Flutter `3.50.4` formally deprecates `package:flutter/material.dart` and `package:flutter/cupertino.dart` in favor of standalone **`material_ui`** (`1.1.0`) and `cupertino_ui`. All app files import `package:material_ui/material_ui.dart`.
- **Localization delegates:** Do **not** import `GlobalMaterialLocalizations` from both `flutter_localizations` and `material_ui` — it causes an ambiguous import error. Use `localizationsDelegates: GlobalMaterialLocalizations.delegates` directly from `package:material_ui/material_ui.dart` (also avoids the deprecated `GlobalCupertinoLocalizations` warning from `flutter_localizations`).

## Current Toolchain Status (`flutter doctor -v`)
- **Flutter:** `3.50.4` (stable) at `D:\Project\flutter`, Dart `3.14.4` — `[√]`
- **Chrome (Web):** `Google Chrome 159.0.8154.113` — `[√]`
- **Android toolchain:** `[X]` Android SDK not yet installed (needed before Phase 4 APK builds; `app/android/` is already scaffolded).
- **`wrangler`:** Not yet installed (will be added locally in `worker/package.json` during Phase 3).

## Privacy & Safety Reminders
- Never store or log raw user messages in the app or Worker.
- Verify **Groq Zero Data Retention (ZDR)** is toggled ON in Groq Console → Data Controls before sending any live test traffic.
- Never commit `.env`, `.dev.vars`, or Android signing keystores (covered by `.gitignore`).
- Never label any message `"safe"` in UI copy, fallback states, or AI system prompts.
- Practice chat screens must remain non-clickable (zero live links) and clearly labelled as practice.
