/* GitHub Pages yayını: sayfaya içerik güvenlik politikası (CSP) eklenerek yayınlanır.
   GitHub Pages yanıt başlığı eklemeye izin vermez; politika bu yüzden <meta http-equiv> olarak sayfanın başına yazılır.
   Satır içi betiklerin özetleri her yayında yeniden hesaplanır (sayfa değiştikçe özetler de değişir, elle tutulamaz).
   Raspberry Pi sunucusu aynı politikayı başlık olarak kendisi gönderir (sunucu/whitenote-sunucu.js → cspHesapla);
   buradaki ondan yalnız ekip alanının Firebase'i (Google ile giriş, Firestore) için gereken adreslerle ayrılır.
   Kullanım: node .github/pages-csp.js <depo klasörü> <çıktı klasörü>   (.github/workflows/pages.yml çalıştırır) */
'use strict';
const fs = require('fs'), path = require('path'), crypto = require('crypto');
const [kaynak, hedef] = process.argv.slice(2);
if (!kaynak || !hedef) { console.error('Kullanım: node .github/pages-csp.js <depo> <çıktı>'); process.exit(2); }
const ATLA = new Set(['.git', '.github', 'sunucu', path.basename(path.resolve(hedef))]);   // sunucu kodu sitede gerekmez

function kopyala(k, h) {
  fs.mkdirSync(h, { recursive: true });
  for (const ad of fs.readdirSync(k)) {
    if (k === kaynak && ATLA.has(ad)) continue;
    const a = path.join(k, ad), b = path.join(h, ad), st = fs.statSync(a);
    if (st.isDirectory()) kopyala(a, b); else fs.copyFileSync(a, b);
  }
}
fs.rmSync(hedef, { recursive: true, force: true });
kopyala(kaynak, hedef);

// Tarayıcı satır sonlarını (CRLF, tek CR) LF'e çevirip özeti öyle hesaplar: sayfa da LF ile yazılır ki özetler tutsun.
const html = fs.readFileSync(path.join(kaynak, 'index.html'), 'utf8').replace(/\r\n?/g, '\n');
const ozetler = [];
html.replace(/<!--[\s\S]*?-->/g, '').replace(/<script(\s[^>]*)?>([\s\S]*?)<\/script>/g, (m, at, ic) => {
  if (!/\bsrc=/.test(at || '') && ic.trim()) ozetler.push("'sha256-" + crypto.createHash('sha256').update(ic).digest('base64') + "'");
  return m;
});
if (!ozetler.length) { console.error('Sayfada satır içi betik bulunamadı; index.html beklenen biçimde değil.'); process.exit(1); }

const politika = [
  "default-src 'self'",
  // gstatic: Firebase kitaplığı · apis.google.com: Google ile giriş penceresinin yardımcısı · cdnjs / jsdelivr: SQLite motoru
  "script-src 'self' " + ozetler.join(' ') + " https://www.gstatic.com https://apis.google.com https://cdnjs.cloudflare.com https://cdn.jsdelivr.net 'wasm-unsafe-eval'",
  "style-src 'self' 'unsafe-inline'",
  "img-src 'self' data: blob: https://*.googleusercontent.com",   // ekip üyelerinin Google profil resimleri
  "font-src 'self' data:", "media-src 'self' blob:",
  "connect-src 'self' https://api.github.com https://cdnjs.cloudflare.com https://cdn.jsdelivr.net https://www.gstatic.com https://*.googleapis.com https://*.firebaseio.com wss://*.firebaseio.com https://*.firebaseapp.com",
  "frame-src https://*.firebaseapp.com https://*.web.app https://accounts.google.com https://apis.google.com",   // Firebase giriş yardımcı çerçevesi
  "worker-src 'self' blob:", "manifest-src 'self'", "base-uri 'none'", "form-action 'self'", "object-src 'none'"
].join('; ');

const CHARSET = /<meta charset="UTF-8">[^\n]*\n/i;
if (!CHARSET.test(html)) { console.error('<meta charset="UTF-8"> satırı bulunamadı: politika betiklerden önce yazılamıyor.'); process.exit(1); }
const yeni = html.replace(CHARSET, m => m + '<meta http-equiv="Content-Security-Policy" content="' + politika.replace(/"/g, '&quot;') + '">\n');
fs.writeFileSync(path.join(hedef, 'index.html'), yeni);

// 404 sayfası köke göre (/) bağlantı verir: Pi sunucusunda her derinlikteki adreste çalışsın diye. Pages'te site depo adının
// altında (kullanici.github.io/depo/) yayınlandığından bağlantıların başına depo adı eklenir; kendi alan adı (CNAME) varsa dokunulmaz.
const s404 = path.join(hedef, '404.html'), depoAdi = String(process.env.GITHUB_REPOSITORY || '').split('/')[1] || '';
if (fs.existsSync(s404) && depoAdi && !/\.github\.io$/i.test(depoAdi) && !fs.existsSync(path.join(kaynak, 'CNAME'))) {
  fs.writeFileSync(s404, fs.readFileSync(s404, 'utf8').replace(/(href|src)="\/(?!\/)/g, '$1="/' + depoAdi + '/'));
  console.log('404.html: bağlantılar /' + depoAdi + '/ altına alındı');
}
console.log('index.html: ' + ozetler.length + ' satır içi betik özeti ile güvenlik politikası eklendi → ' + path.join(hedef, 'index.html'));
