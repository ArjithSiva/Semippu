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
Flutter (Dart), Riverpod, Cloudflare Pages (web), Cloudflare Worker (AI), Groq, APK on GitHub Releases.
Scenarios and lessons are versioned JSON files served by Pages: the app downloads updates and caches them, with a bundled copy for first run.

## Rules
Code does the sums and link checks. Hide numbers before sending text to AI. No investment advice. Never call a message "safe". Practice screens are always labelled, with no live links.

## Design: Tangerine chat
Tangerine #F26A1B with charcoal text, rani pink #B0175A, charcoal #262225, white, sunflower #FFC43D. Coiny headings, Pavanam text. Warning signs get marked on the fake message after you choose.

## Phases
0 design preview; 1 screens and budget maths; 2 content and practice; 3 Worker, checker and accuracy test; 4 Tamil, APK, deploy.

## Environment
Worker: `GROQ_API_KEY`, `GROQ_MODEL`

## Shared rules
- Personal input is not stored or logged. Online AI apps say it is sent to an AI service, with Groq Zero Data Retention on.
- Keys stay server-side. Validate inputs. Pinch-zoom stays on. Light and dark, 360 px and desktop.

## Antigravity prompt
> Read this file; it is the source of truth. Do Phase 0 only: findings, file structure, task list, questions, and a preview of the named design plus two alternatives. Then stop. Build one phase at a time after I say continue, showing what you tested. Check current official docs for every library and host. Do not invent real-world data. Ask before changing design, stack or rules. Update README.md, headsup.md and deployment.md with every change.
