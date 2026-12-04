#!/usr/bin/env node
/* =====================================================================
   White Note — duman testi
   Yeni bir sürüm (whitenote-guncelle) ya da yeni bir Node.js (whitenote-bilesen) asıl hizmete geçmeden önce, sunucu
   veritabanının KOPYASIYLA ayrı bir bağlantı noktasında açılır; bu betik onu dener:
     sayfa (200, sunucu işareti, güvenlik politikası sayfadaki betiklerle tutuyor mu) → /api/durum → sw.js → sql-isci.js →
     geçici bir hesapla giriş (işlem kanıtı çözülerek) → /api/ben → ekip kurma → sohbet alanları → çıkış.
   Geçici hesap yalnız kopyada açılır; gerçek veriye dokunulmaz. Kopyada e-posta ayarı olmadığı için e-posta gitmez.
   Kullanım:  node duman-testi.js http://127.0.0.1:8081 /kopyanin/veri/klasoru
   Çıkış:     0 = geçti ("TAMAM ..."), 1 = geçmedi (son satır: "GECMEDI adim: neden"), 2 = kullanım hatası
   ===================================================================== */
'use strict';
const crypto = require('node:crypto'), path = require('node:path'), { spawnSync } = require('node:child_process');
const [ADRES, VERI] = process.argv.slice(2);
if (!/^http:\/\/(127\.0\.0\.1|localhost):\d+$/.test(ADRES || '') || !VERI) { console.error('Kullanım: node duman-testi.js http://127.0.0.1:PORT VERI_KLASORU'); process.exit(2); }
const SUNUCU_JS = path.join(__dirname, 'whitenote-sunucu.js');
const bas = Date.now();
let adim = 'hazırlık';
function gecmedi(neden) { console.log('GECMEDI ' + adim + ': ' + String(neden).replace(/\s+/g, ' ').slice(0, 160)); process.exit(1); }
const sure = setTimeout(() => gecmedi('60 saniyede bitmedi'), 60000);

async function iste(yontem, yol, govde, cerez) {
  const h = { 'User-Agent': 'whitenote-duman-testi', Accept: 'application/json' };
  if (cerez) h.Cookie = cerez;
  if (yontem !== 'GET') { h['X-WN'] = '1'; h['Content-Type'] = 'application/json'; h.Origin = ADRES; }
  const r = await fetch(ADRES + yol, { method: yontem, headers: h, body: yontem === 'GET' ? undefined : JSON.stringify(govde || {}), signal: AbortSignal.timeout(15000) });
  const metin = await r.text();
  let veri = null; try { veri = JSON.parse(metin); } catch (e) {}
  const sc = r.headers.get('set-cookie');
  return { kod: r.status, veri, metin, baslik: r.headers, cerez: sc ? sc.split(';')[0] : null };
}
function powCoz(p) {
  if (!p || typeof p.tuz !== 'string' || !(p.zorluk > 0 && p.zorluk <= 24)) gecmedi('işlem kanıtı bulmacası beklenen biçimde değil');
  for (let i = 0; i < 1e8; i++) {
    const d = crypto.createHash('sha256').update(p.tuz + i).digest();
    let ok = true;
    for (let b = 0; b < p.zorluk; b++) if (d[b >> 3] & (0x80 >> (b & 7))) { ok = false; break; }
    if (ok) return { tuz: p.tuz, zorluk: p.zorluk, sayi: String(i), imza: p.imza };
  }
  gecmedi('işlem kanıtı çözülemedi');
}

(async () => {
  // 1) Sayfa: 200, sunucu işareti, güvenlik politikası (CSP) sayfadaki her satır içi betiğin özetini içeriyor mu
  adim = 'sayfa';
  let r = await iste('GET', '/');
  if (r.kod !== 200) gecmedi('ana sayfa ' + r.kod + ' döndü');
  if (!/<meta name="wn-sunucu"/.test(r.metin)) gecmedi('sayfada sunucu işareti yok');
  const csp = r.baslik.get('content-security-policy') || '';
  if (!/script-src/.test(csp)) gecmedi('güvenlik politikası başlığı yok');
  const eksik = [];
  r.metin.replace(/\r\n?/g, '\n').replace(/<!--[\s\S]*?-->/g, '').replace(/<script(\s[^>]*)?>([\s\S]*?)<\/script>/g, (m, at, ic) => {
    if (!/\bsrc=/.test(at || '') && ic.trim()) { const o = "'sha256-" + crypto.createHash('sha256').update(ic).digest('base64') + "'"; if (!csp.includes(o)) eksik.push(o.slice(8, 20)); }
    return m;
  });
  if (eksik.length) gecmedi(eksik.length + ' satır içi betik güvenlik politikasında yok (sayfa beyaz kalır)');

  adim = 'durum';
  r = await iste('GET', '/api/durum');
  if (r.kod !== 200 || !r.veri || r.veri.whitenote !== true) gecmedi('/api/durum ' + r.kod);

  adim = 'sw';
  r = await iste('GET', '/sw.js');
  if (r.kod !== 200) gecmedi('sw.js ' + r.kod);
  adim = 'sql-isci';   // SQL konsolunun ek işlevleri ve işçisi: betik olarak sunulmalı (yoksa işçi açılmaz)
  r = await iste('GET', '/sql-isci.js');
  if (r.kod !== 200 || !/javascript/.test(r.baslik.get('content-type') || '') || r.metin.indexOf('function wnSqlIslevleri') < 0) gecmedi('sql-isci.js ' + r.kod + ' ' + (r.baslik.get('content-type') || ''));
  adim = 'ses-isleyici';   // sesli kanalların gürültü kapısı (AudioWorklet): betik olarak sunulmalı (yoksa ses kapısı çalışmaz)
  r = await iste('GET', '/ses-isleyici.js');
  if (r.kod !== 200 || !/javascript/.test(r.baslik.get('content-type') || '') || r.metin.indexOf("registerProcessor('wn-kapi'") < 0) gecmedi('ses-isleyici.js ' + r.kod + ' ' + (r.baslik.get('content-type') || ''));

  // 2) Geçici hesap: sürümün kendi komut satırıyla, yalnız kopyada açılır
  adim = 'hesap';
  const ad = 'duman' + crypto.randomInt(100000, 999999), sifre = crypto.randomBytes(18).toString('base64url') + 'Aa9!';
  const k = spawnSync(process.execPath, ['--no-warnings', SUNUCU_JS, 'kullanici-ekle', ad], {
    input: sifre + '\n' + sifre + '\nDuman testi\n', env: Object.assign({}, process.env, { WN_VERI: VERI }), encoding: 'utf8', timeout: 30000 });
  if (k.status !== 0) gecmedi('kullanici-ekle çalışmadı: ' + (k.stderr || k.stdout || k.error || '').toString().slice(0, 120));

  adim = 'giris';
  const pow = await iste('GET', '/api/pow');
  if (pow.kod !== 200) gecmedi('/api/pow ' + pow.kod);
  r = await iste('POST', '/api/giris', { ad, sifre, _pow: powCoz(pow.veri) });
  if (r.kod !== 200 || !r.cerez) gecmedi('giriş ' + r.kod + ' ' + (r.veri && r.veri.hata || ''));
  const cerez = r.cerez;

  adim = 'ben';
  r = await iste('GET', '/api/ben', null, cerez);
  if (r.kod !== 200 || !r.veri || !r.veri.kullanici || r.veri.kullanici.ad !== ad) gecmedi('/api/ben ' + r.kod);

  adim = 'ekip';
  r = await iste('POST', '/api/ekip', { ad: 'Duman testi' }, cerez);
  if (r.kod !== 200 || !r.veri || !r.veri.ekip) gecmedi('ekip kurulamadı: ' + r.kod + ' ' + (r.veri && r.veri.hata || ''));
  r = await iste('GET', '/api/ben', null, cerez);
  if (!r.veri || !Array.isArray(r.veri.ekipler) || !r.veri.ekipler.some(e => e.ad === 'Duman testi')) gecmedi('kurulan ekip listede yok');

  adim = 'sohbet';   // sohbet alanları listesi (yeni tablolar açılabildi mi)
  r = await iste('GET', '/api/alan', null, cerez);
  if (r.kod !== 200 || !r.veri || !Array.isArray(r.veri.alanlar) || typeof r.veri.kurabilir !== 'boolean') gecmedi('/api/alan ' + r.kod);

  adim = 'cikis';
  r = await iste('POST', '/api/cikis', {}, cerez);
  if (r.kod !== 200) gecmedi('çıkış ' + r.kod);
  r = await iste('GET', '/api/ben', null, cerez);
  if (r.kod !== 401) gecmedi('çıkıştan sonra oturum hâlâ açık (' + r.kod + ')');

  clearTimeout(sure);
  console.log('TAMAM duman testi geçti (' + ((Date.now() - bas) / 1000).toFixed(1) + ' sn)');
  process.exit(0);
})().catch(e => gecmedi(e && (e.cause && e.cause.code || e.message) || e));
