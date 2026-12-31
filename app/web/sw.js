// Semippu Offline Service Worker (v1.1.0)
// - Precaches app shell, icons, bundled fonts, sample CSV, and public /content/* JSONs.
// - Explicitly NEVER caches /api/* requests (Zero-DB privacy guarantee).
// - Uses versioned cache names so future deploys clean up stale caches automatically.
'use strict';

const CACHE_NAME = 'semippu-shell-v1.1.0';

const PRECACHE_URLS = [
  './',
  './index.html',
  './manifest.json',
  './favicon.png',
  './flutter_bootstrap.js',
  './main.dart.js',
  './icons/Icon-192.png',
  './icons/Icon-512.png',
  './icons/Icon-maskable-192.png',
  './icons/Icon-maskable-512.png',
  './assets/FontManifest.json',
  './assets/AssetManifest.bin.json',
  './assets/assets/fonts/BalooThambi2-Variable.ttf',
  './assets/assets/fonts/HindMadurai-Regular.ttf',
  './assets/assets/fonts/HindMadurai-Medium.ttf',
  './assets/assets/fonts/HindMadurai-SemiBold.ttf',
  './assets/assets/fonts/HindMadurai-Bold.ttf',
  './assets/assets/sample_data/sample_statement.csv',
  './assets/assets/content/manifest.json',
  './assets/assets/content/lessons/en/lessons.v1.json',
  './assets/assets/content/lessons/ta/lessons.v1.json',
  './assets/assets/content/scenarios/en/scenarios.v1.json',
  './assets/assets/content/scenarios/ta/scenarios.v1.json',
  './content/manifest.json',
  './content/lessons/en/lessons.v1.json',
  './content/lessons/ta/lessons.v1.json',
  './content/scenarios/en/scenarios.v1.json',
  './content/scenarios/ta/scenarios.v1.json',
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME).then(async (cache) => {
      // Cache each URL individually so one optional miss cannot block install.
      await Promise.allSettled(
        PRECACHE_URLS.map((url) =>
          cache.add(new Request(url, { cache: 'reload' })).catch(() => undefined)
        )
      );
      await self.skipWaiting();
    })
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    (async () => {
      const keys = await caches.keys();
      await Promise.all(
        keys
          .filter((key) => key.startsWith('semippu-shell-') && key !== CACHE_NAME)
          .map((key) => caches.delete(key))
      );
      await self.clients.claim();
    })()
  );
});

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET') return;

  const url = new URL(request.url);
  // Only handle same-origin requests.
  if (url.origin !== self.location.origin) return;

  // NEVER cache API traffic (privacy: checked messages must never touch Cache Storage).
  if (url.pathname.startsWith('/api/')) return;
  if (url.pathname.endsWith('/flutter_service_worker.js')) return;

  // Navigation requests (SPA reload in flight mode): network first, cached index.html fallback.
  if (request.mode === 'navigate') {
    event.respondWith(
      fetch(request)
        .then((response) => {
          if (response && response.ok) {
            const copy = response.clone();
            caches.open(CACHE_NAME).then((cache) => cache.put('./index.html', copy));
          }
          return response;
        })
        .catch(async () => {
          const cached =
            (await caches.match('./index.html')) ||
            (await caches.match('./'));
          return cached || Response.error();
        })
    );
    return;
  }

  // Static assets (JS, fonts, icons, CanvasKit, content JSON, sample CSV):
  // Cache-first with background refresh when online.
  event.respondWith(
    caches.match(request).then((cached) => {
      const networkFetch = fetch(request)
        .then((response) => {
          if (response && response.ok && response.type === 'basic') {
            const copy = response.clone();
            caches.open(CACHE_NAME).then((cache) => cache.put(request, copy));
          }
          return response;
        })
        .catch(() => undefined);

      return cached || networkFetch.then((res) => res || Response.error());
    })
  );
});
