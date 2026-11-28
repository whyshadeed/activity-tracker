// Khaep offline support. Online: always fetch the newest files (falling back to the
// saved copy if the network is slow). Offline: use the saved copy.
const CACHE = 'khaep-v2';
const FILES = ['./', 'index.html', 'manifest.webmanifest', 'icon-192.png', 'icon-512.png', 'apple-touch-icon.png'];

self.addEventListener('install', event => {
  event.waitUntil(caches.open(CACHE).then(cache => cache.addAll(FILES.map(f => new Request(f, { cache: 'reload' })))).then(() => self.skipWaiting()));
});

self.addEventListener('activate', event => {
  event.waitUntil(
    caches.keys()
      .then(keys => Promise.all(keys.filter(k => k !== CACHE).map(k => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', event => {
  if (event.request.method !== 'GET' || new URL(event.request.url).origin !== self.location.origin) return;
  event.respondWith((async () => {
    const cache = await caches.open(CACHE);
    const cached = await cache.match(event.request, { ignoreSearch: true });
    const network = fetch(event.request, { cache: 'no-cache' }).then(response => {
      if (response.ok) cache.put(event.request, response.clone());
      return response;
    });
    if (!cached) return network;
    const slow = new Promise(resolve => setTimeout(() => resolve(cached), 4000));
    return Promise.race([network.catch(() => cached), slow]);
  })());
});
