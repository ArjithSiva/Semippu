# Deployment Guide — Semippu

Architecture: **Cloudflare Workers with Static Assets** (single same-origin deployment) + **Android APK via GitHub Releases**.

## 1. Web App, Versioned JSONs & Groq Proxy (Cloudflare Workers with Static Assets)
Instead of separate Cloudflare Pages and Worker deployments, one Worker project serves:
1. The compiled Flutter Web bundle (`app/build/web`) as static assets at the edge (free static hits, no Worker CPU invocation).
2. Versioned content JSONs (`/content/manifest.json`, `/content/lessons/...`, `/content/scenarios/...`) for offline-first updates.
3. The AI proxy endpoint (`/api/*`), which validates input, applies request hygiene, never logs request bodies, and forwards masked text to Groq.

### Required Worker Environment Variables / Secrets
- `GROQ_API_KEY` — set via `npx wrangler secret put GROQ_API_KEY` (never commit to Git, never expose to Flutter).
- `GROQ_MODEL` — configurable env var (e.g., set via Wrangler var or secret; chosen during Phase 3 evaluation, never hardcoded).

### Groq Zero Data Retention (ZDR)
Before pointing production traffic at Groq:
1. Open **Groq Console → Data Controls**.
2. Enable **Zero Data Retention (ZDR)** so inputs/outputs are not retained even for reliability/abuse logs.
3. Note: ZDR restricts Batch Processing and Fine-Tuning, neither of which Semippu uses.

### Build & Verification Commands (Foundation through Phase 3)
```powershell
# 1. Flutter app tests + Web release build (from d:\Project\SEMIPPU\app)
flutter pub get
flutter analyze
flutter test
flutter build web --release

# 2. Worker typecheck + Vitest suite (from d:\Project\SEMIPPU\worker)
npm install
npm test
npm run typecheck

# 3. Local same-origin Worker + Static Assets dev (copy .dev.vars.example -> .dev.vars first)
npx wrangler dev

# 4. Deploy to Cloudflare Workers with Static Assets
npx wrangler secret put GROQ_API_KEY
npx wrangler deploy
```

`worker/wrangler.jsonc` maps `assets.directory` to `../app/build/web` with `run_worker_first: ["/api/*"]`, serving Flutter web assets, `/content/*` JSONs, and `/api/check` from one same-origin deployment.

Output lands in `app/build/web/`, which will be mapped as `assets.directory` in `worker/wrangler.toml` during Phase 3.

> Local dev note: Keep local Worker secrets in `worker/.dev.vars` (gitignored). Copy from `worker/.dev.vars.example` once created in Phase 3.

## 2. Android APK (GitHub Releases)
1. **Prerequisite:** Install Android Studio + Android SDK Command-line Tools and run `flutter doctor --android-licenses` until `flutter doctor -v` shows Android toolchain green.
2. `BalooThambi2-Variable.ttf` and `HindMadurai-{Regular,Medium,SemiBold,Bold}.ttf` are already bundled under `app/assets/fonts/` and declared in `app/pubspec.yaml` so offline Tamil & English rendering works with zero network dependency.
3. Build release APK (wired in Phase 4):
   ```powershell
   cd app
   flutter build apk --release
   ```
4. Keep any signing keystore and `key.properties` strictly local / in CI secrets (already gitignored).
5. Upload the signed APK as an asset on a versioned GitHub Release.
