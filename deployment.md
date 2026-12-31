# Deployment Guide — Semippu

Architecture: **Cloudflare Workers with Static Assets** (single same-origin deployment) + **Android APK via GitHub Releases**.

- **Live Web App:** `https://semippu.sec24ci016.workers.dev/#/home`
- **Repository:** `https://github.com/arjithsiva/semippu.git`
- **Spending Analysis Privacy:** All CSV parsing, rule-based categorization, and analytics run strictly client-side on-device; no new Worker routes or environment variables are needed. Opt-in "Remember on this device" stores compact structured JSON only in local `shared_preferences` (never raw CSV bytes).
- **PWA & Flight-Mode Offline:** `app/web/manifest.json` (`Semippu`, standalone, `#F5F3EC` / `#1B4FD8`), `app/web/index.html` (`theme-color` light/dark, pinch-zoom preserved), and custom versioned service worker `app/web/sw.js` (`semippu-shell-v1.1.0`, precaches shell/fonts/icons/sample CSV/`/content/*` JSONs and explicitly bypasses `/api/*`). Note: Flutter `3.50.4`'s generated `flutter_service_worker.js` is a deprecation stub, so bump `CACHE_NAME` in `app/web/sw.js` on future web releases.

## 1. Enable Groq Zero Data Retention (ZDR) & Set Secrets
1. Open **Groq Console → Data Controls** and turn **Zero Data Retention (ZDR)** **ON**.
2. Set Worker secrets (never commit `.env` or `.dev.vars`):
   ```powershell
   cd d:\Project\SEMIPPU\worker
   npx wrangler secret put GROQ_API_KEY
   npx wrangler secret put GROQ_MODEL
   ```
   *(Current active model options: `openai/gpt-oss-120b`, `openai/gpt-oss-20b`, `qwen/qwen3.8-27b`. Deprecated Llama models and `qwen/qwen3.6-27b` are no longer supported.)*

## 2. Build & Deploy to Cloudflare Workers with Static Assets
`worker/wrangler.jsonc` maps `assets.directory` to `../app/build/web`, sets `not_found_handling: "single-page-application"` for `go_router` deep links, and routes `/api/*` through `run_worker_first`.

```powershell
# 1. Build Flutter Web release + run all tests
cd d:\Project\SEMIPPU\app
flutter pub get
flutter analyze
flutter test
flutter build web --release

# 2. Sync versioned content/, run Worker tests, dry-run bundle check, and deploy
cd d:\Project\SEMIPPU\worker
npm test
npm run typecheck
npm run deploy:dry-run
npm run deploy
```

> Local dev note: copy `worker/.dev.vars.example` to `worker/.dev.vars` (gitignored) and run `npx wrangler dev`.

## 3. Android Release APK (GitHub Releases)
- **Application ID:** `in.semippu.app`
- **App Label:** `Semippu`
- **Permissions:** `INTERNET` only
- **Bundled Fonts:** `BalooThambi2-Variable.ttf` and `HindMadurai-{Regular,Medium,SemiBold,Bold}.ttf` (offline English & Tamil rendering).

### Generate a Signing Keystore (One Time)
```powershell
keytool -genkey -v -keystore release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias semippu
```
Never commit `release.jks` or `key.properties` (both are gitignored).

### Add GitHub Repository Secrets & Variables
In **GitHub → Settings → Secrets and variables → Actions**:
- **Secrets:**
  - `ANDROID_KEYSTORE_BASE64` (base64-encoded `release.jks`)
  - `ANDROID_KEYSTORE_PASSWORD`
  - `ANDROID_KEY_ALIAS` (`semippu`)
  - `ANDROID_KEY_PASSWORD`
- **Variables (optional, required for online AI check on APK):**
  - `API_BASE_URL` — your deployed Cloudflare Worker origin (e.g. `https://semippu.<subdomain>.workers.dev`). Passed via `--dart-define=API_BASE_URL=...` during the release APK build; if unset, the APK falls back gracefully to offline-only mode.

### Cut a Release (Automated via `.github/workflows/release-apk.yml`)
```powershell
git tag v1.0.0
git push --tags
```
GitHub Actions runs `flutter analyze`, `flutter test`, builds `app-release.apk`, generates `app-release.apk.sha256`, and attaches both to the GitHub Release.
