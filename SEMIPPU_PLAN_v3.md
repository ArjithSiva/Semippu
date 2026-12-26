# Semippu (P3 FinMind): plan v3

## Goal
Students and first earners learn budgeting and spot scams. No accounts, no database.

## Features
**Version 1:** consent, profile, budget summary, 10 lessons, scam chat practice, message checker, look-alike and shortened link warnings with highlights, score with reasons, 1930 and cybercrime.gov.in help.
**Testing:** a labelled set of invented and anonymised messages to measure how often the checker is right.
**Later:** device-only savings goals, voice, on-device checking.

## Screens
Onboarding, Home, Budget, Lessons, Practice chat, Score, Check a message, Help.

## Stack and hosting
Flutter (Dart), Riverpod 3.x (`Notifier` / `AsyncNotifier` / `Ref`), **Cloudflare Workers with Static Assets** (single same-origin deployment serving the Flutter web build, versioned JSONs, and `/api/*` Groq proxy), Groq (Zero Data Retention on), APK on GitHub Releases.
Scenarios and lessons are versioned JSON files served statically by the Worker: the app downloads updates and caches them, with a bundled copy for first run.

## Rules
Code does the sums (default Needs / Wants / Savings 50 / 30 / 20 preset, plus Hostel/PG 60/25/15, Living at Home / First Salary 30/30/40, and Custom 100%-validated split) and link checks. Student/first-earner tools included in Phase 1 (pure Dart, stateless in-memory + Reset): "Safe to spend today" (income minus fixed bills ÷ days left), Impulse Check, EMI / Fee True-Cost Calculator, Mini Sinking Fund, and 3/6-month Emergency Buffer target (Needs only). Help includes a calm "First 60 Minutes If Scammed" interactive checklist (resets on close, never logs data). Hide numbers before sending text to AI. If a user declines online AI consent or is offline, keep the checker usable with deterministic Dart URL/look-alike/shortened-link checks and state clearly that AI text analysis is off. No investment advice. Never call a message "safe". Practice screens are always labelled, with no live links.

## Backlog (Phases 2–3)
- UPI "Pay vs. Receive" PIN sanity check.
- 6-tap offline scam red-flag checklist.

## Design: Metro Poster (approved Phase 0)
Bold civic-transit neo-brutalism: Newsprint `#F5F3EC`, Cobalt Signal `#1B4FD8`, Vermilion `#D92B2B`, Marigold `#FFD12A`, Ink Black `#141414`, Mint Receipt `#1E8755` (with matching dark-mode tokens). Crisp ink borders, flat offset shadows, high-contrast warning tags, zero generic Material 3 card defaults. Bundled **`Baloo Thambi 2`** headings + **`Hind Madurai`** body text in `assets/fonts/` (offline Tamil + Latin rendering). Warning signs get marked on the fake message after you choose.

## Phases
0 design preview; 1 screens and budget maths; 2 content and practice; 3 Worker, checker and accuracy test; 4 Tamil, APK, deploy.

## Environment
Worker: `GROQ_API_KEY`, `GROQ_MODEL`

## Shared rules
- Personal input is not stored or logged. Online AI apps say it is sent to an AI service, with Groq Zero Data Retention on.
- Keys stay server-side. Validate inputs. Pinch-zoom stays on. Light and dark, 360 px and desktop.

## Antigravity prompt
> Read this file; it is the source of truth. Do Phase 0 only: findings, file structure, task list, questions, and a preview of the named design plus two alternatives. Then stop. Build one phase at a time after I say continue, showing what you tested. Check current official docs for every library and host. Do not invent real-world data. Ask before changing design, stack or rules. Update README.md, headsup.md and deployment.md with every change.
