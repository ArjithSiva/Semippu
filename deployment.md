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

### Build & Deploy Steps (wired in Phases 3–4)
```powershell
# 1. Build Flutter Web (from app/)
flutter build web --release

# 2. Copy versioned content JSONs into the static assets folder if separate
# 3. Deploy unified Worker + Static Assets (from worker/)
npx wrangler deploy
```

> Local dev note: Keep local Worker secrets in `worker/.dev.vars` (gitignored). Copy from `worker/.dev.vars.example` once created in Phase 3.

## 2. Android APK (GitHub Releases)
1. Bundle `Baloo Thambi 2` and `Hind Madurai` TTFs under `app/assets/fonts/` so offline Tamil & English rendering works with zero network dependency.
2. Build release APK (wired in Phase 4):
   ```powershell
   flutter build apk --release
   ```
3. Keep any signing keystore and `key.properties` strictly local / in CI secrets (already gitignored).
4. Upload the signed APK as an asset on a versioned GitHub Release.
