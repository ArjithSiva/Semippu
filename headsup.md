# Heads Up — Semippu Decisions & Gotchas

Running log of decisions, risks, and reminders. Update with every change.

## Locked Decisions (Phase 0 Approval)
- **Visual design:** Switched from `Tangerine chat` to **Metro Poster** (bold civic-transit neo-brutalism). Bundle `Baloo Thambi 2` and `Hind Madurai` TTF files inside `app/assets/fonts/` so Tamil and Latin text work offline in the Android APK.
- **Hosting:** Switched from separate Cloudflare Pages + Worker to **Cloudflare Workers with Static Assets** (single same-origin deployment for Flutter web, versioned JSONs, and `/api/*` Groq proxy).
- **State management:** **Riverpod 3.x** only (`Notifier` / `AsyncNotifier` / `Ref` + `ref.mounted`). Do not use legacy `StateNotifierProvider`, `StateProvider`, or `ChangeNotifierProvider`.
- **Budget preset:** Default **50 / 30 / 20** (Needs / Wants / Savings), editable with student-friendly categories. Pure Dart math only.
- **Offline-only checker:** If a user declines online AI consent (or is offline), keep the message checker usable with deterministic Dart URL / look-alike / shortened-link checks and state clearly that AI text analysis is off.
- **Groq model:** Keep `GROQ_MODEL` strictly configurable via Worker environment variable; never hardcode a model ID in code. Select the production model during Phase 3 accuracy evaluation.

## Current Blockers / Pre-requisites
- **Flutter SDK not yet installed on this machine** (`flutter` and `dart` were not found on `PATH`). Install Flutter 3.50.x + Android build tools and verify `flutter doctor` before scaffolding `app/`.
- **`wrangler` not yet installed** — will be added locally in `worker/package.json` during Phase 3.

## Privacy & Safety Reminders
- Never store or log raw user messages in the app or Worker.
- Verify **Groq Zero Data Retention (ZDR)** is toggled ON in Groq Console → Data Controls before sending any live test traffic.
- Never commit `.env`, `.dev.vars`, or Android signing keystores (covered by `.gitignore`).
- Never label any message `"safe"` in UI copy, fallback states, or AI system prompts.
- Practice chat screens must remain non-clickable (zero live links) and clearly labelled as practice.
