const CACHE_NAME = 'kitapligim-pwa-v1';
const ASSETS = [
  './',
  './index.html',
  './manifest.json',
  './icon.svg'
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME).then((cache) => cache.addAll(ASSETS))
  );
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys().then((keys) =>
      Promise.all(
        keys.filter((key) => key !== CACHE_NAME).map((key) => caches.delete(key))
      )
    )
  );
  self.clients.claim();
});

self.addEventListener('fetch', (event) => {
  const url = new URL(event.request.url);

  // Google Books ve Open Library API istekleri için önce interneti dene
  if (url.hostname.includes('googleapis.com') || url.hostname.includes('openlibrary.org')) {
    event.respondWith(
      fetch(event.request).catch(() => new Response(JSON.stringify({ items: [], docs: [] }), {
        headers: { 'Content-Type': 'application/json' }
      }))
    );
    return;
  }

  // Uygulama dosyaları için önce önbellekten hızlı aç, arka planda güncelle
  event.respondWith(
    caches.match(event.request).then((cached) => {
      const networkFetch = fetch(event.request)
        .then((response) => {
          if (response && response.status === 200 && response.type === 'basic') {
            const copy = response.clone();
            caches.open(CACHE_NAME).then((cache) => cache.put(event.request, copy));
          }
          return response;
        })
        .catch(() => cached);

      return cached || networkFetch;
    })
  );
});
