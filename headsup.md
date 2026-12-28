# Heads Up — Semippu Decisions & Gotchas

Running log of decisions, risks, and reminders. Update with every change.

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
