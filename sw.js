/* ==========================================================================
   White Note — çevrimdışı çalışma (service worker)
   - Sayfa (index.html): önce internetten istenir, böylece güncel sürüm gelir. İnternet 2,5 saniyede
     cevap vermezse (zayıf sinyal), internet yoksa ya da site hata veriyorsa son kaydedilen kopya açılır;
     geç gelen cevap yine kaydedilir, bir sonraki açılışta o gelir. "Yeni sürüme geç" yenilemesi (?wnyeni)
     internetin cevabını bekler: eski kopya yeniden açılıp yenileme döngüsü olmasın.
     Gezinme ön yüklemesi açıktır: service worker uyanırken sayfa isteği de yola çıkmış olur.
   - Simgeler ve yazı tipleri: önce cihazdaki kopya, arkada tazelenir.
   - SQLite motoru (sql.js, internetten bir kez iner): indikten sonra cihazda saklanır,
     böylece şema konsolu ve .db dışa aktarma internetsiz de çalışır.
   - Firebase kütüphanesi (ekip modu, internetten bir kez iner): aynı şekilde cihazda saklanır,
     böylece ekip alanı da internetsiz açılır.
   Hatırlatma bildirimine dokununca uygulama öne gelir ve görev açılır; bildirimdeki "10 dk ertele", "1 saat ertele",
   "Bitti" düğmeleri uygulamaya iletilir (uygulama kapalıysa kuyruğa yazılır, açılınca uygulanır).
   Notların kendisi burada değil: kişisel alan tarayıcının yerel deposunda (localStorage),
   ekip alanı Firebase'in cihazdaki kopyasında (IndexedDB) durur.
   ========================================================================== */
const CACHE = 'white-note-v2';
const CORE = [
  './', './index.html', './manifest.webmanifest',
  './icons/icon.svg', './icons/icon-192.png', './icons/icon-512.png', './icons/maskable-192.png', './icons/maskable-512.png', './icons/apple-touch-icon.png',
  './fonts/recursive-latin.woff2', './fonts/recursive-latin-ext.woff2'
];

self.addEventListener('install', event => {
  event.waitUntil(caches.open(CACHE).then(c => c.addAll(CORE)).then(() => self.skipWaiting()));
});

self.addEventListener('activate', event => {
  event.waitUntil(
    caches.keys()
      .then(keys => Promise.all(keys.filter(k => k.startsWith('white-note-') && k !== CACHE).map(k => caches.delete(k))))
      // Gezinme ön yüklemesi: tarayıcı sayfa isteğini service worker'ın uyanmasını beklemeden başlatır
      .then(() => self.registration.navigationPreload ? self.registration.navigationPreload.enable().catch(() => {}) : null)
      .then(() => self.clients.claim())
  );
});

// Hatırlatma bildirimi: dokununca uygulama öne gelir (kapalıysa açılır) ve görev açılır. Düğmeler (ertele, bitti)
// uygulamayı öne getirmez; seçim tek bir pencereye iletilir (iki pencere aynı görevi iki kez işlemesin).
const HAT_KUYRUK = 'wn-hatirlat', HAT_ANAHTAR = './__wn-hatirlat';
function hatKuyrugaYaz(m) {
  return caches.open(HAT_KUYRUK).then(c => c.match(HAT_ANAHTAR).then(r => (r ? r.json() : [])).catch(() => []).then(l => {
    l = Array.isArray(l) ? l.slice(-19) : [];
    l.push(m);
    return c.put(HAT_ANAHTAR, new Response(JSON.stringify(l), { headers: { 'Content-Type': 'application/json' } }));
  }));
}
self.addEventListener('notificationclick', event => {
  const n = event.notification;
  const id = n.data && typeof n.data.wnHat === 'string' && /^[A-Za-z0-9_-]{1,80}$/.test(n.data.wnHat) ? n.data.wnHat : '';
  const eylem = ['ertele10', 'ertele60', 'bitti'].indexOf(event.action) !== -1 ? event.action : 'ac';
  n.close();
  event.waitUntil(self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then(list => {
    const bizim = list.filter(c => c.url.indexOf(self.registration.scope) === 0);
    const hedef = bizim.find(c => c.focused) || bizim.find(c => c.visibilityState === 'visible') || bizim[0];
    let ilet = Promise.resolve();
    if (id) {
      if (hedef) hedef.postMessage({ wnHatirlat: { eylem: eylem, id: id } });
      else ilet = hatKuyrugaYaz({ eylem: eylem, id: id }).catch(() => {});
    }
    return ilet.then(() => {
      if (eylem !== 'ac') return null;
      if (hedef && 'focus' in hedef) return hedef.focus();
      return self.clients.openWindow ? self.clients.openWindow('./') : null;
    });
  }));
});

function put(req, res) {
  const copy = res.clone();
  caches.open(CACHE).then(c => c.put(req, copy));
  return res;
}
// Kayıtlı kopya yalnız bu uygulamanın önbelleğinde aranır (aynı sitedeki başka önbelleklere bakılmaz)
function kayitli(istek) { return caches.open(CACHE).then(c => c.match(istek)); }

self.addEventListener('fetch', event => {
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);

  // White Note sunucusunun API'si (giriş, ekip kayıtları, canlı yayın) hiç önbelleğe girmez
  if (url.origin === self.location.origin && url.pathname.indexOf('/api/') !== -1) return;

  // Sayfanın kendisi: önce internet; 2,5 saniyede gelmezse, internet yoksa ya da site hata veriyorsa kayıtlı kopya.
  // Yalnız uygulamanın sayfası (kapsamın kökü ya da index.html) böyle karşılanır: kapsamdaki başka bir dosya
  // (ör. manifest ya da bir simge) sekmede açılırsa kayıtlı sayfanın üstüne yazılmaz, olduğu gibi gösterilir.
  if (req.mode === 'navigate') {
    const kok = new URL(self.registration.scope).pathname;
    if (url.origin !== self.location.origin || (url.pathname !== kok && url.pathname !== kok + 'index.html')) return;
    const sayfa = () => kayitli('./index.html').then(hit => hit || kayitli('./'));
    let yazildi = Promise.resolve();
    // İnternetten gelen sayfa (ön yükleme açıksa onun isteği); iyi cevap, sayfa kayıtlı kopyadan açılmış olsa da kaydedilir
    const ag = Promise.resolve(event.preloadResponse).catch(() => null).then(on => on || fetch(req)).then(res => {
      if (res && res.ok) { const kopya = res.clone(); yazildi = caches.open(CACHE).then(c => c.put('./index.html', kopya)); }
      return res;
    });
    event.waitUntil(ag.then(() => yazildi, () => {}));
    // Site hata veriyorsa (404, 5xx …) kayıtlı kopya açılır: notlar bu cihazda durur, erişilebilir kalsın.
    // Yönlendirmeler (status 0) olduğu gibi tarayıcıya bırakılır.
    const agCevap = ag.then(res => res.status >= 400 ? sayfa().then(hit => hit || res) : res);
    if (url.searchParams.has('wnyeni')) { event.respondWith(agCevap.catch(sayfa)); return; }
    event.respondWith(new Promise(cevapla => {
      let bitti = false;
      const ver = r => { if (!bitti && r) { bitti = true; cevapla(r); } };
      // İnternet yavaşsa beklemeden kayıtlı kopya; kayıtlı kopya yoksa (ilk açılış) internet beklenir
      const sure = setTimeout(() => { sayfa().then(ver, () => {}); }, 2500);
      agCevap.then(r => { clearTimeout(sure); ver(r); },
        () => { clearTimeout(sure); sayfa().then(hit => ver(hit || Response.error()), () => ver(Response.error())); });
    }));
    return;
  }

  // SQLite motoru ve Firebase kütüphanesi: adreslerinde sürüm numarası var, değişmez; önce cihazdaki kopya
  if (/\/sql\.js[@/]|sql-wasm\.(js|wasm)/.test(url.href) || /^https:\/\/www\.gstatic\.com\/firebasejs\/\d+\.\d+\.\d+\//.test(url.href)) {
    event.respondWith(
      kayitli(req).then(hit => hit || fetch(req).then(res => (res.ok || res.type === 'opaque' ? put(req, res) : res)))
    );
    return;
  }

  // Bu sitedeki diğer dosyalar: cihazdaki kopya hemen, internetten arkada tazele
  if (url.origin === self.location.origin) {
    event.respondWith(
      kayitli(req).then(hit => {
        const net = fetch(req).then(res => (res.ok ? put(req, res) : res)).catch(() => hit);
        return hit || net;
      })
    );
  }
});
