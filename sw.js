// ============================================================
// Service Worker — ارفع CACHE_VERSION مع كل تعديل على الملفات
// الرقم يجب أن يطابق SW_CACHE_VERSION في config.js
// ============================================================
const CACHE_VERSION = 'v2';
const CACHE_NAME = 'ma3ad-' + CACHE_VERSION;
const ASSETS = ['./', 'index.html', 'priest.html', 'dashboard.html', 'config.js'];

self.addEventListener('install', e => {
  e.waitUntil(caches.open(CACHE_NAME).then(c => c.addAll(ASSETS)).then(() => self.skipWaiting()));
});

self.addEventListener('activate', e => {
  e.waitUntil(
    caches.keys()
      .then(keys => Promise.all(keys.filter(k => k !== CACHE_NAME).map(k => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', e => {
  const url = e.request.url;
  if (e.request.method !== 'GET') return;
  // بيانات الحجز لا تُخزَّن أبدًا: دائمًا من الشبكة
  if (url.includes('supabase.co')) return;
  e.respondWith(
    caches.match(e.request, { ignoreSearch: true }).then(hit => {
      if (hit) return hit;
      return fetch(e.request).then(res => {
        if (res.ok && (url.startsWith(self.location.origin) ||
            url.includes('cdn.jsdelivr.net') || url.includes('fonts.googleapis.com') || url.includes('fonts.gstatic.com'))) {
          const copy = res.clone();
          caches.open(CACHE_NAME).then(c => c.put(e.request, copy));
        }
        return res;
      });
    })
  );
});
