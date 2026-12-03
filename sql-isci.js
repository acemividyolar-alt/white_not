/* ==========================================================================
   White Note — SQL konsolunun yardımcı dosyası (iki görevi var)
   1) Sayfada: konsolun ek SQL işlevleri. MySQL / PostgreSQL / SQL Server yazımındaki DATEADD, DATEDIFF,
      DATE_FORMAT, TO_CHAR, LPAD, REGEXP gibi işlevleri SQLite'a JavaScript ile ekler.
      index.html bu dosyayı sql.js ile birlikte yükler (loadSqlJs) ve wnSqlIslevleri(SQL_UNITS) ile kullanır.
   2) Web Worker olarak (new Worker('sql-isci.js')): konsolun okuma sorgularını sayfadan ayrı bir iş parçacığında
      çalıştırır. Sonsuz döngüye giren bir sorgu (ör. durma koşulu olmayan WITH RECURSIVE) sayfayı dondurmaz;
      "Durdur" ya da 10 saniye sınırı işçiyi kapatır. Sayfa işçiye veritabanının anlık kopyasını gönderir;
      sayfadaki veritabanı tek doğru kaynaktır, işçideki kopya atılabilir.
   Bu dosya değişince index.html'deki SQL_ISCI adresindeki ?v= sayısını artır (eski kopya önbellekte kalmasın).
   ========================================================================== */
'use strict';

/* Ek işlevleri kurar; bir veritabanına işlevleri ekleyen conRegisterFns(db, getDialect) döndürür.
   SQL_UNITS: tarih birimlerinin adları (index.html'deki çeviriyle ortak tablo). */
function wnSqlIslevleri(SQL_UNITS) {
  const CD_MON = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
  const CD_DAY = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
  const cdPad = (n, w) => String(Math.trunc(Math.abs(n))).padStart(w || 2, '0');
  function cdParse(v) { // → { t: saf saat (UTC ms), time: saat var mı }
    if (v == null) return null;
    if (typeof v === 'number') return isFinite(v) ? { t: Math.round((v - 2440587.5) * 86400000), time: true } : null; // jülyen gün (SQLite)
    const s = String(v).trim();
    let m = s.match(/^(\d{4})-(\d{1,2})-(\d{1,2})(?:[ T](\d{1,2}):(\d{2})(?::(\d{2})(?:\.(\d+))?)?)?\s*(?:Z|[+-]\d{2}:?\d{2})?$/);
    if (m) return { t: Date.UTC(+m[1], +m[2] - 1, +m[3], +(m[4] || 0), +(m[5] || 0), +(m[6] || 0), m[7] ? +(m[7] + '00').slice(0, 3) : 0), time: m[4] != null };
    if ((m = s.match(/^(\d{1,2})[./](\d{1,2})[./](\d{4})(?:\s+(\d{1,2}):(\d{2})(?::(\d{2}))?)?$/))) return { t: Date.UTC(+m[3], +m[2] - 1, +m[1], +(m[4] || 0), +(m[5] || 0), +(m[6] || 0)), time: m[4] != null };
    if ((m = s.match(/^(\d{1,2}):(\d{2})(?::(\d{2}))?$/))) return { t: Date.UTC(1900, 0, 1, +m[1], +m[2], +(m[3] || 0)), time: true };
    return null;
  }
  function cdFmt(t, time) {
    const d = new Date(t);
    const s = d.getUTCFullYear() + '-' + cdPad(d.getUTCMonth() + 1) + '-' + cdPad(d.getUTCDate());
    return time ? s + ' ' + cdPad(d.getUTCHours()) + ':' + cdPad(d.getUTCMinutes()) + ':' + cdPad(d.getUTCSeconds()) : s;
  }
  function cdNow() { const d = new Date(); return Date.UTC(d.getFullYear(), d.getMonth(), d.getDate(), d.getHours(), d.getMinutes(), d.getSeconds()); }
  function cdAdd(t, unit, n) {
    const d = new Date(t);
    if (unit === 'year' || unit === 'quarter' || unit === 'month') {
      const mo = d.getUTCMonth() + Math.trunc(n) * (unit === 'year' ? 12 : unit === 'quarter' ? 3 : 1);
      const y = d.getUTCFullYear() + Math.floor(mo / 12), m = ((mo % 12) + 12) % 12;
      const last = new Date(Date.UTC(y, m + 1, 0)).getUTCDate();
      return Date.UTC(y, m, Math.min(d.getUTCDate(), last), d.getUTCHours(), d.getUTCMinutes(), d.getUTCSeconds(), d.getUTCMilliseconds());
    }
    const ms = { week: 6048e5, day: 864e5, dayofyear: 864e5, weekday: 864e5, hour: 36e5, minute: 6e4, second: 1e3, millisecond: 1, microsecond: 1e-3 }[unit];
    return ms ? t + n * ms : null;
  }
  function cdPart(t, unit) {
    const d = new Date(t);
    switch (unit) {
      case 'year': return d.getUTCFullYear();
      case 'quarter': return Math.floor(d.getUTCMonth() / 3) + 1;
      case 'month': return d.getUTCMonth() + 1;
      case 'day': return d.getUTCDate();
      case 'dayofyear': return Math.round((Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate()) - Date.UTC(d.getUTCFullYear(), 0, 1)) / 864e5) + 1;
      case 'weekday': return d.getUTCDay() + 1; // SQL Server: 1 = Pazar
      case 'week': { const j = Date.UTC(d.getUTCFullYear(), 0, 1); return Math.floor((Math.round((t - j) / 864e5) + new Date(j).getUTCDay()) / 7) + 1; }
      case 'hour': return d.getUTCHours();
      case 'minute': return d.getUTCMinutes();
      case 'second': return d.getUTCSeconds();
      case 'millisecond': return d.getUTCMilliseconds();
    }
    return null;
  }
  function cdDiff(unit, a, b) { // SQL Server DATEDIFF: aradaki birim sınırı sayısı
    const A = new Date(a), B = new Date(b);
    const ym = x => x.getUTCFullYear() * 12 + x.getUTCMonth();
    switch (unit) {
      case 'year': return B.getUTCFullYear() - A.getUTCFullYear();
      case 'quarter': return (B.getUTCFullYear() * 4 + Math.floor(B.getUTCMonth() / 3)) - (A.getUTCFullYear() * 4 + Math.floor(A.getUTCMonth() / 3));
      case 'month': return ym(B) - ym(A);
      case 'week': { const w = x => Math.floor((Math.floor(x / 864e5) + 4) / 7); return w(b) - w(a); } // hafta Pazar başlar
      case 'day': case 'dayofyear': case 'weekday': return Math.floor(b / 864e5) - Math.floor(a / 864e5);
      case 'hour': return Math.floor(b / 36e5) - Math.floor(a / 36e5);
      case 'minute': return Math.floor(b / 6e4) - Math.floor(a / 6e4);
      case 'second': return Math.floor(b / 1e3) - Math.floor(a / 1e3);
      case 'millisecond': return b - a;
    }
    return null;
  }
  function cdFormat(t, fmt, style) { // style: 'mysql' (%Y-%m-%d) ya da 'pg' (YYYY-MM-DD)
    const d = new Date(t), Y = d.getUTCFullYear(), M = d.getUTCMonth(), D = d.getUTCDate(), h = d.getUTCHours(), mi = d.getUTCMinutes(), s = d.getUTCSeconds(), wd = d.getUTCDay();
    const h12 = h % 12 || 12;
    if (style === 'mysql') {
      const F = { Y: Y, y: cdPad(Y % 100), m: cdPad(M + 1), c: M + 1, d: cdPad(D), e: D, H: cdPad(h), k: h, h: cdPad(h12), I: cdPad(h12), l: h12, i: cdPad(mi), s: cdPad(s), S: cdPad(s),
        p: h < 12 ? 'AM' : 'PM', M: CD_MON[M], b: CD_MON[M].slice(0, 3), W: CD_DAY[wd], a: CD_DAY[wd].slice(0, 3), j: cdPad(cdPart(t, 'dayofyear'), 3), w: wd,
        T: cdPad(h) + ':' + cdPad(mi) + ':' + cdPad(s), r: cdPad(h12) + ':' + cdPad(mi) + ':' + cdPad(s) + ' ' + (h < 12 ? 'AM' : 'PM'), f: '000000', '%': '%' };
      return String(fmt).replace(/%(.)/g, (m, k) => (k in F ? String(F[k]) : k));
    }
    const P = [['YYYY', Y], ['YY', cdPad(Y % 100)], ['MONTH', CD_MON[M].toUpperCase()], ['Month', CD_MON[M]], ['MON', CD_MON[M].slice(0, 3).toUpperCase()], ['Mon', CD_MON[M].slice(0, 3)],
      ['MM', cdPad(M + 1)], ['DDD', cdPad(cdPart(t, 'dayofyear'), 3)], ['DD', cdPad(D)], ['DAY', CD_DAY[wd].toUpperCase()], ['Day', CD_DAY[wd]], ['DY', CD_DAY[wd].slice(0, 3).toUpperCase()],
      ['Dy', CD_DAY[wd].slice(0, 3)], ['D', wd + 1], ['HH24', cdPad(h)], ['HH12', cdPad(h12)], ['HH', cdPad(h12)], ['MI', cdPad(mi)], ['SS', cdPad(s)], ['AM', h < 12 ? 'AM' : 'PM'], ['PM', h < 12 ? 'AM' : 'PM']];
    let out = '', i = 0;
    const f = String(fmt);
    while (i < f.length) {
      const hit = P.find(([k]) => f.startsWith(k, i));
      if (hit) { out += hit[1]; i += hit[0].length; } else { out += f[i]; i++; }
    }
    return out;
  }
  function cdParseFmt(s, fmt, style) { // STR_TO_DATE / TO_DATE: biçime göre okur
    const map = style === 'mysql' ? { '%Y': 'Y', '%y': 'y', '%m': 'm', '%c': 'm', '%d': 'd', '%e': 'd', '%H': 'H', '%k': 'H', '%i': 'i', '%s': 's', '%S': 's' }
                                  : { YYYY: 'Y', YY: 'y', MM: 'm', DD: 'd', HH24: 'H', HH: 'H', MI: 'i', SS: 's' };
    const keys = Object.keys(map).sort((a, b) => b.length - a.length);
    let re = '', order = [], i = 0;
    const f = String(fmt);
    while (i < f.length) {
      const k = keys.find(x => f.startsWith(x, i));
      if (k) { re += map[k] === 'Y' ? '(\\d{4})' : '(\\d{1,2})'; order.push(map[k]); i += k.length; }
      else { re += f[i].replace(/[.*+?^${}()|[\]\\]/g, '\\$&'); i++; }
    }
    const m = String(s).trim().match(new RegExp('^' + re + '$'));
    if (!m) return null;
    const v = { Y: 1900, m: 1, d: 1, H: 0, i: 0, s: 0 };
    order.forEach((k, j) => { const x = +m[j + 1]; if (k === 'y') v.Y = 2000 + x; else v[k] = x; });
    const time = order.some(k => 'His'.includes(k));
    return cdFmt(Date.UTC(v.Y, v.m - 1, v.d, v.H, v.i, v.s), time);
  }

  /* Veritabanı bağlantısına uyum fonksiyonlarını ekler (çevirinin SQLite'ın kendi fonksiyonlarıyla yazamadıkları).
     SQLite türünde sadece SQLite'ın matematik fonksiyonları (ceiling, pow, ln, mod, trunc, log2) ve regexp çalışır;
     ötekiler gerçek SQLite gibi "no such function" der. Not: sql.js'te eklenen fonksiyonlar CHECK ve indeks
     ifadelerinde kullanılamaz; bu yüzden çeviri mümkün olan her şeyi SQLite'ın kendi fonksiyonlarına çevirir. */
  const conRegexCache = new Map();
  function conRegisterFns(db, getDialect) {
    const num = x => (x == null ? null : typeof x === 'number' ? x : isNaN(parseFloat(x)) ? 0 : parseFloat(x));
    const str = x => (x == null ? null : x instanceof Uint8Array ? '' : String(x));
    const dt = x => cdParse(x);
    const unit = x => SQL_UNITS[String(x).toLowerCase()] || null;
    const def = (names, fn, always) => names.split(' ').forEach(nm => {
      const w = function () {
        if (!always && getDialect() === 'sqlite') throw 'no such function: ' + nm.toUpperCase();
        try { return fn.apply(null, Array.from(arguments)); }
        catch (e) { throw typeof e === 'string' ? e : nm + '( ): ' + (e && e.message || e); }
      };
      Object.defineProperty(w, 'length', { value: -1 }); // sql.js değer sayısını buradan alır: -1 = istenen sayıda
      try { db.create_function(nm, w); } catch (e) { /* eklenemezse geç */ }
    });
    // --- matematik (SQLite 3.35+ ile aynı; her türde) ---
    def('ceiling', x => (x == null ? null : Math.ceil(num(x))), true);
    def('pow', (a, b) => (a == null || b == null ? null : Math.pow(num(a), num(b))), true);
    def('ln', x => (x == null || num(x) <= 0 ? null : Math.log(num(x))), true);
    def('mod', (a, b) => (a == null || b == null || num(b) === 0 ? null : num(a) % num(b)), true);
    def('trunc', (x, dg) => { if (x == null) return null; const p = Math.pow(10, dg == null ? 0 : Math.trunc(num(dg))); return Math.trunc(num(x) * p) / p; }, true);
    def('log2', x => (x == null || num(x) <= 0 ? null : Math.log2(num(x))), true);
    def('regexp', (p, v) => {
      if (p == null || v == null) return null;
      let src = String(p), fl = 'u';
      if (src.startsWith('(?i)')) { src = src.slice(4); fl = 'iu'; }
      const key = fl + '/' + src;
      let re = conRegexCache.get(key);
      if (!re) { try { re = new RegExp(src, fl); } catch (e) { throw 'geçersiz düzenli ifade (REGEXP): ' + e.message; } if (conRegexCache.size > 200) conRegexCache.clear(); conRegexCache.set(key, re); }
      return re.test(String(v)) ? 1 : 0;
    }, true);
    // --- tarih ve saat (çevirinin SQLite'a yazamadıkları) ---
    def('dateadd', (u, n, x) => {
      const p = dt(x), un = unit(u);
      if (!p || !un || n == null) return null;
      const t = cdAdd(p.t, un, num(n));
      return t == null ? null : cdFmt(t, p.time || !['year', 'quarter', 'month', 'week', 'day', 'dayofyear', 'weekday'].includes(un));
    });
    def('datediff datediff_big', (a, b, c) => {
      if (c === undefined) { const A = dt(a), B = dt(b); return A && B ? Math.floor(A.t / 864e5) - Math.floor(B.t / 864e5) : null; } // MySQL: gün farkı
      const un = unit(a), A = dt(b), B = dt(c);
      return un && A && B ? cdDiff(un, A.t, B.t) : null;
    });
    def('timestampdiff', (u, a, b) => { // MySQL: tam birim sayısı
      const un = unit(u), A = dt(a), B = dt(b);
      if (!un || !A || !B) return null;
      if (un === 'year' || un === 'quarter' || un === 'month') {
        let m = cdDiff('month', A.t, B.t);
        const adj = cdAdd(A.t, 'month', m);
        if (m > 0 && adj > B.t) m--; else if (m < 0 && adj < B.t) m++;
        return un === 'month' ? m : Math.trunc(m / (un === 'year' ? 12 : 3));
      }
      const ms = { week: 6048e5, day: 864e5, hour: 36e5, minute: 6e4, second: 1e3, millisecond: 1, microsecond: 1e-3 }[un];
      return ms ? Math.trunc((B.t - A.t) / ms) : null;
    });
    def('timestampadd', (u, n, x) => { const p = dt(x), un = unit(u); if (!p || !un) return null; const t = cdAdd(p.t, un, num(n)); return t == null ? null : cdFmt(t, true); });
    def('datepart date_part', (u, x) => { const p = dt(x), lu = String(u).toLowerCase(), un = unit(u); if (!p) return null; if (lu === 'dow') return new Date(p.t).getUTCDay(); return un ? cdPart(p.t, un) : null; });
    def('datename', (u, x) => { const p = dt(x), un = unit(u); if (!p || !un) return null; const dd = new Date(p.t); return un === 'month' ? CD_MON[dd.getUTCMonth()] : un === 'weekday' ? CD_DAY[dd.getUTCDay()] : String(cdPart(p.t, un)); });
    def('date_trunc datetrunc', (u, x) => {
      const p = dt(x), un = unit(u);
      if (!p || !un) return null;
      const dd = new Date(p.t), Y = dd.getUTCFullYear(), M = dd.getUTCMonth();
      const t = un === 'year' ? Date.UTC(Y, 0, 1) : un === 'quarter' ? Date.UTC(Y, M - M % 3, 1) : un === 'month' ? Date.UTC(Y, M, 1) : un === 'week' ? Date.UTC(Y, M, dd.getUTCDate() - (dd.getUTCDay() + 6) % 7)
        : un === 'day' ? Date.UTC(Y, M, dd.getUTCDate()) : un === 'hour' ? Math.floor(p.t / 36e5) * 36e5 : un === 'minute' ? Math.floor(p.t / 6e4) * 6e4 : Math.floor(p.t / 1e3) * 1e3;
      return cdFmt(t, true);
    });
    def('week', x => { const p = dt(x); return p ? cdPart(p.t, 'week') - 1 : null; });
    def('dayname', x => { const p = dt(x); return p ? CD_DAY[new Date(p.t).getUTCDay()] : null; });
    def('monthname', x => { const p = dt(x); return p ? CD_MON[new Date(p.t).getUTCMonth()] : null; });
    def('eomonth', (x, n) => { const p = dt(x); if (!p) return null; const dd = new Date(cdAdd(p.t, 'month', n == null ? 0 : num(n))); return cdFmt(Date.UTC(dd.getUTCFullYear(), dd.getUTCMonth() + 1, 0), false); });
    def('date_format', (x, f) => { const p = dt(x); return p && f != null ? cdFormat(p.t, f, 'mysql') : null; });
    def('to_char', (x, f) => { const p = dt(x); if (p && f != null) return cdFormat(p.t, f, 'pg'); return x == null ? null : String(x); });
    def('str_to_date', (x, f) => (x == null || f == null ? null : cdParseFmt(x, f, 'mysql')));
    def('to_date', (x, f) => { if (x == null) return null; if (f == null) { const p = dt(x); return p ? cdFmt(p.t, false) : null; } const r = cdParseFmt(x, f, 'pg'); return r ? r.slice(0, 10) : null; });
    def('to_timestamp', (x, f) => { if (x == null) return null; if (f == null) { if (typeof x === 'number') { const dd = new Date(x * 1000); return cdFmt(Date.UTC(dd.getFullYear(), dd.getMonth(), dd.getDate(), dd.getHours(), dd.getMinutes(), dd.getSeconds()), true); } const p = dt(x); return p ? cdFmt(p.t, true) : null; } return cdParseFmt(x, f, 'pg'); });
    def('from_unixtime', (n, f) => { if (n == null) return null; const dd = new Date(num(n) * 1000); const t = Date.UTC(dd.getFullYear(), dd.getMonth(), dd.getDate(), dd.getHours(), dd.getMinutes(), dd.getSeconds()); return f == null ? cdFmt(t, true) : cdFormat(t, f, 'mysql'); });
    // --- metin ---
    def('locate', (sub, x, from) => { if (sub == null || x == null) return null; const c = str(x), k = c.indexOf(str(sub), from == null ? 0 : Math.max(0, num(from) - 1)); return k < 0 ? 0 : Array.from(c.slice(0, k)).length + 1; });
    def('split_part', (x, dl, n) => { if (x == null || dl == null || n == null) return null; const p = str(x).split(str(dl)); const k = num(n); return (k > 0 ? p[k - 1] : p[p.length + k]) || ''; });
    const pad = left => (x, n, pp) => {
      if (x == null || n == null) return null;
      const c = Array.from(str(x)), k = Math.min(num(n), 1e6), fill = Array.from(pp == null ? ' ' : str(pp));
      if (c.length >= k) return c.slice(0, k).join('');
      if (!fill.length) return null;
      const add = [];
      while (add.length < k - c.length) add.push(fill[add.length % fill.length]);
      return left ? add.join('') + c.join('') : c.join('') + add.join('');
    };
    def('lpad', pad(true));
    def('rpad', pad(false));
    def('choose', function (i) { const a = Array.from(arguments); const k = num(i); return k >= 1 && k < a.length ? a[k] : null; });
    def('newid', () => cryptoUuid().toUpperCase());
    def('uuid gen_random_uuid uuid_generate_v4', () => cryptoUuid());
    def('rand', seed => (seed == null ? Math.random() : Math.abs(Math.sin(num(seed)) * 10000) % 1));
    def('regexp_like', (v, p, f) => (v == null || p == null ? null : (new RegExp(String(p), (String(f || '').includes('i') ? 'i' : '') + 'u').test(String(v)) ? 1 : 0)));
    def('regexp_replace', (v, p, r, f) => (v == null || p == null ? null : String(v).replace(new RegExp(String(p), (String(f || '').includes('i') ? 'i' : '') + (getDialect() !== 'postgres' || String(f || '').includes('g') ? 'g' : '') + 'u'), r == null ? '' : String(r))));
    def('truncate', (x, dg) => { if (x == null) return null; const p = Math.pow(10, dg == null ? 0 : Math.trunc(num(dg))); return Math.trunc(num(x) * p) / p; });
  }
  function cryptoUuid() {
    if (typeof crypto !== 'undefined' && crypto.randomUUID) return crypto.randomUUID();
    const b = new Uint8Array(16); (typeof crypto !== 'undefined' ? crypto : require('crypto').webcrypto).getRandomValues(b);
    b[6] = (b[6] & 15) | 64; b[8] = (b[8] & 63) | 128;
    const h = Array.from(b, x => x.toString(16).padStart(2, '0')).join('');
    return h.slice(0, 8) + '-' + h.slice(8, 12) + '-' + h.slice(12, 16) + '-' + h.slice(16, 20) + '-' + h.slice(20);
  }

  return conRegisterFns;
}

/* ---------- İşçi (Web Worker) ----------
   Sayfadan gelen iletiler (her birinde id; cevap aynı id ile döner):
     { tip: 'kur', taban, birimler }  sql.js'i sayfanın yüklediği adresten yükler, ek işlevleri hazırlar
     { tip: 'db', bayt }              veritabanını baytlarından açar (öncekini kapatır)
     { tip: 'sorgu', sql, lehce, sinir }  komut(lar)ı çalıştırır: son sonuç { cols, rows (en çok sinir), total }
                                      ya da yazma sayısı { dml, degisen }; hata olursa { hata } */
if (typeof WorkerGlobalScope !== 'undefined' && self instanceof WorkerGlobalScope) {
  let SQL = null, db = null, kaydet = null, lehce = 'sqlite';
  const cevap = (id, v) => self.postMessage(Object.assign({ id: id }, v));
  self.onmessage = async e => {
    const m = e.data || {};
    try {
      if (m.tip === 'kur') {
        if (!/^https:\/\//.test(String(m.taban))) throw new Error('sql.js adresi geçersiz');
        self.importScripts(m.taban + 'sql-wasm.js');
        SQL = await self.initSqlJs({ locateFile: f => m.taban + f });
        kaydet = wnSqlIslevleri(m.birimler || {});
        cevap(m.id, { tamam: true });
      } else if (m.tip === 'db') {
        if (db) { try { db.close(); } catch (_) {} db = null; }
        db = new SQL.Database(new Uint8Array(m.bayt));
        try { db.exec('PRAGMA foreign_keys = ON'); } catch (_) {}
        kaydet(db, () => lehce);
        cevap(m.id, { tamam: true });
      } else if (m.tip === 'sorgu') {
        if (!db) throw new Error('veritabanı açık değil');
        lehce = m.lehce || 'sqlite';
        const sinir = m.sinir > 0 ? m.sinir : 20000;
        let son = null, degisen = 0, dml = false;
        for (const st of db.iterateStatements(m.sql)) {
          const cols = st.getColumnNames(), q = st.getSQL();
          if (cols.length) {
            const rows = [];
            let total = 0;
            while (st.step()) { total++; if (rows.length < sinir) rows.push(st.get()); }
            son = { cols: cols, rows: rows, total: total };
          } else {
            st.step();
            if (/^\s*(?:INSERT|UPDATE|DELETE|REPLACE)\b/i.test(q)) { dml = true; degisen += db.getRowsModified(); }
          }
        }
        cevap(m.id, { tamam: true, son: son, dml: dml, degisen: degisen });
      } else cevap(m.id, { hata: 'bilinmeyen ileti' });
    } catch (err) {
      cevap(m.id, { hata: String(err && err.message || err) });
    }
  };
}
