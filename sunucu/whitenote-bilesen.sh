#!/bin/bash
# =====================================================================
# White Note — kendiliğinden güncellemenin dışında kalan bileşenler (whitenote-bilesen.timer her gün 05:30; root)
#
# 1) Node.js: aynı ana sürümde (22.x) yeni bir sürüm çıktıysa nodejs.org'dan indirilir, SHA-256 özeti doğrulanır,
#    /usr/local/lib/nodejs/node-vX-linux-ARCH'a açılır; uygulama yeni Node ile veritabanının kopyasında duman testinden
#    geçer; "guncel" bağı değişir ve hizmet yeniden başlar. 30 sn'de cevap gelmezse eski Node'a dönülür.
#    Ana sürüm (22 → 24) kendiliğinden yükseltilmez. Geri dönüş için bir önceki sürüm klasörde kalır.
# 2) cloudflared: Cloudflare deposundan unattended-upgrades günceller (/etc/apt/apt.conf.d/51whitenote-cloudflared);
#    paket yenilendiyse tünel eski programla sürmesin diye yeniden başlatılır. Tünel çalışmıyorsa uyarı olur.
# 3) rclone ve çekirdek: sürümler yazılır; yeni bir çekirdek kurulu ama Pi yeniden başlatılmadıysa uyarı olur.
# Sonuç /var/lib/whitenote-bilesen/durum.json'a yazılır; "uyari" alanı doluysa sunucu yöneticilere e-posta gönderir.
# WN_BILESEN_KURMA=1: yalnız denetle, hiçbir şey kurma ya da yeniden başlatma.
# Kayıtlar: journalctl -u whitenote-bilesen · Hemen dene: sudo systemctl start whitenote-bilesen
# =====================================================================
set -uo pipefail
D=/var/lib/whitenote-bilesen
NL=/usr/local/lib/nodejs
UYG="${WN_UYGULAMA:-/opt/whitenote/white_not}"
PORT="${WN_PORT:-8080}"
KURMA="${WN_BILESEN_KURMA:-0}"
ORTAK="${WN_ORTAK:-/usr/local/lib/whitenote/wn-ortak.sh}"
umask 022
mkdir -p "$D" && chmod 755 "$D"
exec 9>"$D/kilit"
flock -n 9 || { echo "Başka bir bileşen denetimi sürüyor."; exit 0; }
# Uygulama güncellemesi sürüyorsa bitmesini bekle (ikisi aynı anda hizmeti yeniden başlatmasın)
mkdir -p /var/lib/whitenote-guncelle
exec 8>>/var/lib/whitenote-guncelle/kilit
flock -w 900 8 || { echo "Uygulama güncellemesi bitmedi; sonra denenecek."; exit 0; }
G=$(mktemp -d /tmp/wn-bilesen.XXXXXX) || exit 1
trap 'rm -rf "$G"' EXIT
chmod 711 "$G"
uyari=(); bilgi=()
saglam() { for _ in $(seq 1 30); do curl -fsS --max-time 2 "http://127.0.0.1:$PORT/api/durum" >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }
bagla() { ln -sfn "$1" "$NL/guncel.yeni" && mv -Tf "$NL/guncel.yeni" "$NL/guncel"; }   # bağ tek adımda değişir

# ---------- 1) Node.js ----------
node_now=$("$NL/guncel/bin/node" -v 2>/dev/null || true)
case "$(uname -m)" in aarch64|arm64) arch=arm64 ;; armv7l) arch=armv7l ;; x86_64) arch=x64 ;; *) arch="" ;; esac
node_guncelle() {   # $1 yeni sürüm (vX.Y.Z), $2 güvenlik güncellemesi mi (true/false)
  local en="$1" guv="$2" ad="node-$1-linux-$arch" hedef="$NL/node-$1-linux-$arch" eski beklenen gercek
  eski=$(readlink -f "$NL/guncel")
  echo "Node $node_now → $en indiriliyor"
  if ! curl -fsS -m 900 -o "$G/$ad.tar.xz" "https://nodejs.org/dist/$en/$ad.tar.xz" ||
     ! curl -fsS -m 60 -o "$G/SHASUMS256.txt" "https://nodejs.org/dist/$en/SHASUMS256.txt"; then
    uyari+=("Node $en indirilemedi; $node_now ile devam ediliyor."); return
  fi
  beklenen=$(awk -v f="$ad.tar.xz" '$2 == f { print $1 }' "$G/SHASUMS256.txt")
  gercek=$(sha256sum "$G/$ad.tar.xz" | cut -d' ' -f1)
  if [ -z "$beklenen" ] || [ "$beklenen" != "$gercek" ]; then uyari+=("Node $en arşivinin SHA-256 özeti tutmadı; kurulmadı."); return; fi
  rm -rf "$hedef.yeni" && mkdir -p "$hedef.yeni"
  if ! tar -xJf "$G/$ad.tar.xz" -C "$hedef.yeni" --strip-components=1 --no-same-owner; then rm -rf "$hedef.yeni"; uyari+=("Node $en arşivi açılamadı (disk dolu mu?)."); return; fi
  if [ "$hedef" != "$eski" ]; then rm -rf "$hedef"; fi
  mv -T "$hedef.yeni" "$hedef" 2>/dev/null || { rm -rf "$hedef.yeni"; uyari+=("Node $en yerine konamadı."); return; }
  if [ "$("$hedef/bin/node" -v 2>/dev/null)" != "$en" ]; then uyari+=("Node $en bu Pi'de çalışmadı; kurulmadı."); echo "$en" > "$D/node-basarisiz"; return; fi
  # Uygulama yeni Node ile, veritabanının kopyasında denenir
  if [ -r "$ORTAK" ]; then
    . "$ORTAK"
    install -d -o whitenote -g whitenote -m 700 "$G/k"
    if ! anlik_yedek "$hedef/bin/node" "$G/k/kopya.db" 2>"$G/hata"; then uyari+=("Node $en: veritabanının kopyası alınamadı ($(head -c 120 "$G/hata")); kurulmadı."); return; fi
    if ! duman_testi "$hedef/bin/node" "$UYG" "$G/k/kopya.db" "$G"; then
      uyari+=("Node $en uygulamayla duman testinden geçmedi (${DUMAN_SONUC#GECMEDI }); $node_now ile devam ediliyor.")
      echo "$en" > "$D/node-basarisiz"; return
    fi
  fi
  bagla "$hedef"
  systemctl restart whitenote
  if saglam; then
    bilgi+=("Node $node_now → $en$([ "$guv" = true ] && echo ' (güvenlik güncellemesi)')")
    echo "Node $en'e geçildi."
    for k in "$NL"/node-v*-linux-*; do   # yalnız şimdiki ve bir önceki sürüm kalır
      [ -d "$k" ] && [ "$k" != "$hedef" ] && [ "$k" != "$eski" ] && rm -rf "$k"
    done
    node_now="$en"
  else
    echo "Yeni Node ile sunucu açılmadı; eski Node'a dönülüyor."
    journalctl -u whitenote -n 20 --no-pager -o cat 2>/dev/null || true
    bagla "$eski"
    systemctl restart whitenote
    saglam || uyari+=("UYARI: eski Node ile de sunucu cevap vermiyor!")
    uyari+=("Node $en ile sunucu açılmadı; $node_now'a geri dönüldü.")
    echo "$en" > "$D/node-basarisiz"
  fi
}
if [ -z "$node_now" ] || [ -z "$arch" ] || [ ! -L "$NL/guncel" ]; then
  bilgi+=("Node: kurulum biçimi tanınmadı ($NL/guncel); denetlenmedi")
else
  ana=${node_now#v}; ana=${ana%%.*}
  if idx=$(curl -fsS -m 30 https://nodejs.org/dist/index.json 2>/dev/null); then
    en=$(printf '%s' "$idx" | jq -r --arg a "v$ana." '[.[] | select(.version | startswith($a))][0].version // empty')
    guv=$(printf '%s' "$idx" | jq -r --arg v "$en" '.[] | select(.version == $v) | .security')
    if [ -n "$en" ] && [ "$en" != "$node_now" ] && [ "$(printf '%s\n%s\n' "$node_now" "$en" | sort -V | tail -n 1)" = "$en" ]; then
      if [ "$(cat "$D/node-basarisiz" 2>/dev/null)" = "$en" ]; then uyari+=("Node $en daha önce kurulamadı; $node_now ile devam ediliyor (journalctl -u whitenote-bilesen).")
      elif [ "$KURMA" = 1 ]; then bilgi+=("Node $en çıktı (kurulu $node_now; yalnız denetlendi)")
      else node_guncelle "$en" "$guv"; fi
    else
      bilgi+=("Node $node_now güncel")
    fi
  else
    bilgi+=("nodejs.org'a ulaşılamadı; Node denetlenmedi")
  fi
fi

# ---------- 2) cloudflared ----------
cf_v=""
if command -v cloudflared >/dev/null 2>&1 || [ -x /usr/bin/cloudflared ]; then
  cf_bin=/usr/bin/cloudflared; [ -x "$cf_bin" ] || cf_bin=$(command -v cloudflared)
  cf_v=$("$cf_bin" --version 2>/dev/null | awk '{print $3}')
  kurulu_p=$(apt-cache policy cloudflared 2>/dev/null | awk '/Installed:/ {print $2}')
  aday_p=$(apt-cache policy cloudflared 2>/dev/null | awk '/Candidate:/ {print $2}')
  [ -n "$aday_p" ] && [ "$aday_p" != "(none)" ] && [ "$aday_p" != "$kurulu_p" ] && bilgi+=("cloudflared $aday_p bekliyor (gece kendiliğinden kurulur)")
  if systemctl is-active --quiet cloudflared; then
    bas=$(systemctl show cloudflared -p ExecMainStartTimestamp --value 2>/dev/null)
    bas_s=$(date -d "$bas" +%s 2>/dev/null || echo 0)
    # paket yenilenince dosyanın değişme zamanı (ctime) tünelin başlama zamanından yeni olur
    if [ "$bas_s" -gt 0 ] && [ "$(stat -c %Z "$cf_bin")" -gt "$bas_s" ]; then
      if [ "$KURMA" = 1 ]; then bilgi+=("cloudflared yenilenmiş; tünel yeniden başlatılmalı")
      else
        systemctl restart cloudflared; sleep 8
        if systemctl is-active --quiet cloudflared; then bilgi+=("cloudflared $cf_v: tünel yeni programla yeniden başlatıldı")
        else uyari+=("cloudflared yeniden başlatıldıktan sonra çalışmıyor: sudo systemctl status cloudflared"); fi
      fi
    fi
  elif systemctl list-unit-files cloudflared.service >/dev/null 2>&1 && [ "$(systemctl is-enabled cloudflared 2>/dev/null)" = enabled ]; then
    uyari+=("Cloudflare tüneli (cloudflared) çalışmıyor; site dışarıdan açılmıyor olabilir: sudo systemctl status cloudflared")
  fi
fi

# ---------- 3) rclone, çekirdek ----------
rc_v=$(rclone version 2>/dev/null | head -n 1 | awk '{print $2}')
calisan=$(uname -r)
if [[ "$calisan" == *+* ]]; then en_cek=$(ls -1 /lib/modules 2>/dev/null | grep -F -- "+${calisan#*+}" | sort -V | tail -n 1)
else en_cek=$(ls -1 /lib/modules 2>/dev/null | sort -V | tail -n 1); fi
if [ -n "$en_cek" ] && [ "$en_cek" != "$calisan" ]; then
  uyari+=("Yeni çekirdek kurulu ($en_cek) ama Pi hâlâ $calisan ile çalışıyor: yeniden başlatma gerekiyor (sudo reboot; site 1-2 dakika kapanır).")
elif [ -e /var/run/reboot-required ]; then
  uyari+=("Kurulan güncellemeler Pi'nin yeniden başlatılmasını istiyor (sudo reboot; site 1-2 dakika kapanır).")
fi

# ---------- durum ----------
u=$(printf '%s\n' "${uyari[@]}" | sed '/^$/d')
b=$(printf '%s\n' "${bilgi[@]}" | sed '/^$/d')
jq -n --arg u "$u" --arg b "$b" --arg node "$node_now" --arg cf "$cf_v" --arg rc "$rc_v" --arg k "$calisan" \
  '{zaman: (now | floor), node: $node, cloudflared: $cf, rclone: $rc, cekirdek: $k, uyari: $u, bilgi: $b}' > "$D/durum.json.yeni" &&
  chmod 644 "$D/durum.json.yeni" && mv -f "$D/durum.json.yeni" "$D/durum.json"
echo "Node $node_now · cloudflared $cf_v · rclone $rc_v · çekirdek $calisan"
[ -n "$b" ] && printf 'Bilgi:\n%s\n' "$b"
[ -n "$u" ] && printf 'UYARI:\n%s\n' "$u"
exit 0
