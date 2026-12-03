# =====================================================================
# White Note — whitenote-guncelle ve whitenote-bilesen'in ortak işleri. Tek başına çalışmaz; "source" edilir.
# Kurulu yeri: /usr/local/lib/whitenote/wn-ortak.sh (root'a ait; GitHub'dan kendiliğinden güncellenmez)
#
#   anlik_yedek NODE HEDEF
#       Canlı veritabanının tutarlı bir kopyası (VACUUM INTO + quick_check), whitenote kullanıcısıyla.
#   duman_testi NODE UYGULAMA KOPYA ISKLASORU
#       UYGULAMA klasöründeki sunucuyu NODE ile, veritabanı KOPYA'sıyla 127.0.0.1:$WN_DUMAN_PORT'ta açar,
#       sunucu/duman-testi.js'i çalıştırır (sayfa, güvenlik politikası, giriş, ekip, çıkış), kapatır.
#       0 = geçti (ya da bu sürümde test yok / port dolu: atlandı); 1 = geçmedi. Sonuç DUMAN_SONUC'ta.
#       ISKLASORU: root'a ait, whitenote kullanıcısının içinden geçebildiği (711) geçici bir klasör.
#       Kopyada e-posta ayarı (eposta.json) yoktur: deneme sunucusu e-posta gönderemez.
# =====================================================================
WN_VERI="${WN_VERI:-/var/lib/whitenote}"
WN_DUMAN_PORT="${WN_DUMAN_PORT:-8081}"
DUMAN_SONUC=""

anlik_yedek() {
  local node="$1" hedef="$2"
  runuser -u whitenote -- "$node" --no-warnings -e '
    const { DatabaseSync } = require("node:sqlite"), fs = require("node:fs");
    const [kaynak, hedef] = process.argv.slice(1);
    fs.rmSync(hedef, { force: true });
    const d = new DatabaseSync(kaynak);
    d.exec("PRAGMA busy_timeout = 15000");
    try { d.exec("VACUUM INTO \x27" + hedef.replace(/\x27/g, "\x27\x27") + "\x27"); } finally { d.close(); }
    fs.chmodSync(hedef, 0o600);
    const t = new DatabaseSync(hedef, { readOnly: true });
    let s; try { s = Object.values(t.prepare("PRAGMA quick_check").get())[0]; } finally { t.close(); }
    if (s !== "ok") { fs.rmSync(hedef, { force: true }); console.error("kopya denetimden geçmedi: " + s); process.exit(1); }
  ' "$WN_VERI/whitenote.db" "$hedef"
}

duman_testi() {
  local node="$1" uyg="$2" kopya="$3" is="$4" tv pid sonuc kod i
  DUMAN_SONUC=""
  if [ ! -f "$uyg/sunucu/duman-testi.js" ]; then DUMAN_SONUC="atlandı (bu sürümde duman testi yok)"; return 0; fi
  if curl -fsS -m 2 -o /dev/null "http://127.0.0.1:$WN_DUMAN_PORT/" 2>/dev/null; then
    DUMAN_SONUC="atlandı ($WN_DUMAN_PORT numaralı port başka bir programda)"; return 0
  fi
  tv="$is/duman-veri"
  rm -rf "$tv"
  if ! { mkdir -m 700 "$tv" && cp "$kopya" "$tv/whitenote.db" && chown -R whitenote: "$tv"; }; then DUMAN_SONUC="GECMEDI hazırlık: kopya hazırlanamadı"; return 1; fi
  runuser -u whitenote -- env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="$tv" LANG=C.UTF-8 \
    WN_PORT="$WN_DUMAN_PORT" WN_HOST=127.0.0.1 WN_VERI="$tv" WN_UYGULAMA="$uyg" \
    WN_GUNCELLE_DURUM="$tv/yok" WN_DRIVE_DURUM="$tv/yok" WN_GOZCU_DURUM="$tv/yok" WN_BILESEN_DURUM="$tv/yok" \
    sh -c 'echo $$ > "$WN_VERI/pid"; exec "$0" --no-warnings "$1"' "$node" "$uyg/sunucu/whitenote-sunucu.js" > "$is/duman-sunucu.log" 2>&1 &
  for i in $(seq 1 30); do
    curl -fsS -m 2 -o /dev/null "http://127.0.0.1:$WN_DUMAN_PORT/api/durum" 2>/dev/null && break
    sleep 1
  done
  sonuc=$(runuser -u whitenote -- env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="$tv" LANG=C.UTF-8 \
    "$node" --no-warnings "$uyg/sunucu/duman-testi.js" "http://127.0.0.1:$WN_DUMAN_PORT" "$tv" 2>&1)
  kod=$?
  pid=$(cat "$tv/pid" 2>/dev/null || true)
  if [ -n "$pid" ]; then
    kill "$pid" 2>/dev/null
    for i in 1 2 3 4 5 6 7 8 9 10; do kill -0 "$pid" 2>/dev/null || break; sleep 0.5; done
    kill -9 "$pid" 2>/dev/null
  fi
  DUMAN_SONUC=$(printf '%s' "$sonuc" | tail -n 1 | tr -d '\r' | cut -c1-180)
  if [ "$kod" -ne 0 ]; then
    echo "Duman testi geçmedi: $DUMAN_SONUC"
    echo "Deneme sunucusunun son kayıtları:"; tail -n 15 "$is/duman-sunucu.log" 2>/dev/null
    return 1
  fi
  echo "$DUMAN_SONUC"
  return 0
}
