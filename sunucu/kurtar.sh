#!/bin/bash
# =====================================================================
# White Note — felaket kurtarma: Pi'nin diski öldü / Pi değişti → yeni bir Pi'yi eskisinin yerine kurar.
#
# Gerekenler (README → "Felaket kurtarma"):
#   1) Raspberry Pi OS Lite 64-bit, kullanıcı adı ESKİSİYLE AYNI (san), SSH açık, internete bağlı.
#   2) Google Drive → whitenote_yedek_kayit klasöründen en yeni whitenote-GÜN.db.age ve ayar/ayar-GÜN.tar.gz.age
#      (ya da ikinci diskteki whitenote-yedek klasöründen), ve sende saklı ÖZEL anahtar dosyası.
#   3) Bu üç dosya ve bu betik Pi'ye kopyalanır (scp), sonra:
#        sudo bash kurtar.sh ANAHTAR.txt whitenote-GÜN.db.age ayar-GÜN.tar.gz.age [--ag] [--tunelsiz]
#      --ag: eski Pi'nin ağ ayarlarını da (sabit adres, Wi-Fi, ad) geri koyar; sonra yeniden başlatmak gerekir.
#      --tunelsiz: PROVA için: tünel, Drive yedeği, nabız ve kendiliğinden güncelleme açılmaz; eski Pi
#                  çalışmaya devam eder (site yeni Pi'ye geçmez). Yeni Pi'de: curl http://127.0.0.1:8080/api/durum
#
# Yaptığı: paketler (age, rclone, jq, sqlite3, unattended-upgrades) → ayar paketini çözer → Cloudflare tüneli, Drive
# erişimi, e-posta ayarı, systemd birimleri ve Pi betikleri yerine konur → Node.js 22 (nodejs.org, SHA-256 denetimli) →
# uygulama GitHub'dan → veritabanı yedeği geri yüklenir → hizmetler açılır → içeriden ve dışarıdan denenir.
# Tekrar çalıştırmak güvenlidir. Bitince özel anahtar Pi'den silinir (Pi'de yalnız açık anahtar kalmalı).
# ESKİ Pi hâlâ açıksa kapat: ikisi aynı tüneli kullanırsa ziyaretçiler rastgele birine düşer.
# DİKKAT: Bu betik yalnız deneme ortamında sınanmadı; gerçek bir felaketten önce yedek bir SD kartla bir kez prova et.
# =====================================================================
set -Eeuo pipefail
trap 'echo; echo "HATA: satır $LINENO başarısız oldu. Yukarıdaki iletiye bak; düzeltip betiği yeniden çalıştırabilirsin."' ERR
[ "$(id -u)" = 0 ] || { echo "sudo ile çalıştır: sudo bash $0 ANAHTAR DB.age AYAR.age"; exit 1; }
[ $# -ge 3 ] || { sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
ANAHTAR=$(readlink -f "$1"); DBA=$(readlink -f "$2"); AYA=$(readlink -f "$3"); AG=0; TUNELSIZ=0
for s in "${@:4}"; do case "$s" in --ag) AG=1 ;; --tunelsiz) TUNELSIZ=1 ;; *) echo "Bilinmeyen seçenek: $s"; exit 1 ;; esac; done
for f in "$ANAHTAR" "$DBA" "$AYA"; do [ -s "$f" ] || { echo "Dosya yok ya da boş: $f"; exit 1; }; done
case "$DBA" in *.db.age) ;; *) echo "İkinci dosya whitenote-GÜN.db.age olmalı: $DBA"; exit 1 ;; esac
case "$AYA" in *.tar.gz.age) ;; *) echo "Üçüncü dosya ayar-GÜN.tar.gz.age olmalı: $AYA"; exit 1 ;; esac
id san >/dev/null 2>&1 || echo "UYARI: 'san' kullanıcısı yok; Cloudflare kimliği yine /home/san/.cloudflared'e konur."

DEPO=acemividyolar-alt/white_not
UYG=/opt/whitenote/white_not
VERI=/var/lib/whitenote
NL=/usr/local/lib/nodejs
G=$(mktemp -d /root/wn-kurtar.XXXXXX)
chmod 700 "$G"
trap 'rm -rf "$G"' EXIT
cd /
saglam() { for _ in $(seq 1 40); do curl -fsS --max-time 2 http://127.0.0.1:8080/api/durum >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }

echo "== 1) Paketler"
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq age rclone jq sqlite3 curl xz-utils ca-certificates unattended-upgrades >/dev/null
echo "age $(age --version) · rclone $(rclone version | head -n 1 | awk '{print $2}')"

echo "== 2) Ayar paketini çöz"
age -d -i "$ANAHTAR" -o "$G/ayar.tar.gz" "$AYA" || { echo "Çözülemedi: anahtar bu yedeğe ait değil mi?"; exit 1; }
age -d -i "$ANAHTAR" -o "$G/veri.db" "$DBA" || { echo "Veritabanı yedeği çözülemedi: anahtar bu yedeğe ait değil mi?"; exit 1; }
mkdir "$G/a"
tar -xzf "$G/ayar.tar.gz" -C "$G/a" --no-same-owner 2>/dev/null   # yollar /etc/... diye saklanır; buraya göreli açılır
A="$G/a"
echo "Pakette: $(cd "$A" && find . -type f | wc -l) dosya"
[ -s "$A/etc/cloudflared/config.yml" ] || echo "UYARI: pakette Cloudflare tünel ayarı yok (/etc/cloudflared)"
[ "$(sqlite3 "$G/veri.db" 'PRAGMA quick_check;' 2>&1)" = ok ] || { echo "Veritabanı yedeği bozuk (quick_check)! Bir önceki günün yedeğini dene."; exit 1; }
echo "Veritabanı yedeği sağlam: $(sqlite3 "$G/veri.db" 'SELECT COUNT(*) FROM kullanici;') kullanıcı, $(sqlite3 "$G/veri.db" 'SELECT COUNT(*) FROM kayit;') kayıt"

koy() {   # $1 paketteki yol (/etc/...), $2 kip; dosya ya da klasör, varsa yerine konur
  local k="$A$1"
  [ -e "$k" ] || return 0
  mkdir -p "$(dirname "$1")"
  if [ -d "$k" ]; then mkdir -p "$1" && cp -a "$k/." "$1/"; else cp -a "$k" "$1"; fi
  if [ -n "${2:-}" ]; then chmod "$2" "$1"; fi
  echo "  $1"
  return 0
}

echo "== 3) Ayarlar yerine konuyor"
koy /etc/whitenote-yedek 700        # rclone.conf (Drive erişimi), age.pub, ikinci-disk
koy /etc/whitenote-gozcu 700        # nabız adresleri
koy /etc/cloudflared
chmod 600 /etc/cloudflared/*.json 2>/dev/null || true
koy /home/san/.cloudflared
id san >/dev/null 2>&1 && chown -R san: /home/san/.cloudflared 2>/dev/null || true
koy /usr/local/lib/whitenote
for u in whitenote.service cloudflared.service whitenote-guncelle.service whitenote-guncelle.timer \
         whitenote-drive-yedek.service whitenote-drive-yedek.timer whitenote-gozcu.service whitenote-gozcu.timer \
         whitenote-bilesen.service whitenote-bilesen.timer; do koy "/etc/systemd/system/$u" 644; done
koy /etc/systemd/system/whitenote.service.d
koy /etc/apt/apt.conf.d/20auto-upgrades 644
koy /etc/apt/apt.conf.d/51whitenote-cloudflared 644
koy /usr/share/keyrings/cloudflare-main.gpg 644
koy /etc/apt/sources.list.d/cloudflared.list 644   # öbür depolar (grafana vb.) anahtarları pakette olmadığı için konmaz
[ -s /etc/whitenote-yedek/age.pub ] || age-keygen -y "$ANAHTAR" > /etc/whitenote-yedek/age.pub
chmod 644 /etc/whitenote-yedek/age.pub
install -d -m 755 /var/lib/whitenote-gozcu /var/lib/whitenote-bilesen /var/lib/whitenote-yedek /var/lib/whitenote-guncelle
if [ "$AG" = 1 ]; then
  echo "  (ağ ayarları)"
  koy /etc/netplan; koy /etc/NetworkManager/system-connections 700
  chmod 600 /etc/NetworkManager/system-connections/* 2>/dev/null || true
  koy /etc/hostname 644; koy /etc/hosts 644
else
  mkdir -p /root/wn-kurtar-ag
  for p in etc/netplan etc/NetworkManager/system-connections etc/hostname etc/hosts; do
    if [ -e "$A/$p" ]; then mkdir -p "/root/wn-kurtar-ag/$(dirname "$p")" && cp -a "$A/$p" "/root/wn-kurtar-ag/$p"; fi
  done
  echo "  Ağ ayarları konmadı (--ag verilmedi); bakmak için /root/wn-kurtar-ag"
fi
if compgen -G "$A/home/san/*.sh" >/dev/null; then
  mkdir -p /root/wn-kurtar-betikler
  cp -a "$A"/home/san/*.sh /root/wn-kurtar-betikler/
  echo "  san'ın ev klasöründeki betikler /root/wn-kurtar-betikler'e kondu (elle bak, gerekirse taşı)"
fi

echo "== 4) Cloudflare tüneli (cloudflared)"
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq cloudflared >/dev/null
echo "cloudflared $(cloudflared --version 2>/dev/null | awk '{print $3}')"

echo "== 5) Node.js 22 (nodejs.org, SHA-256 denetimli)"
case "$(uname -m)" in aarch64|arm64) arch=arm64 ;; armv7l) arch=armv7l ;; x86_64) arch=x64 ;; *) echo "Tanınmayan işlemci: $(uname -m)"; exit 1 ;; esac
if [ -x "$NL/guncel/bin/node" ]; then
  echo "Node zaten kurulu: $("$NL/guncel/bin/node" -v)"
else
  en=$(curl -fsS -m 30 https://nodejs.org/dist/index.json | jq -r '[.[] | select(.version | startswith("v22."))][0].version')
  ad="node-$en-linux-$arch"
  curl -fsS -m 900 -o "$G/$ad.tar.xz" "https://nodejs.org/dist/$en/$ad.tar.xz"
  curl -fsS -m 60 -o "$G/SHASUMS256.txt" "https://nodejs.org/dist/$en/SHASUMS256.txt"
  [ "$(awk -v f="$ad.tar.xz" '$2 == f { print $1 }' "$G/SHASUMS256.txt")" = "$(sha256sum "$G/$ad.tar.xz" | cut -d' ' -f1)" ] ||
    { echo "Node arşivinin SHA-256 özeti tutmadı; durduruldu."; exit 1; }
  mkdir -p "$NL/$ad"
  tar -xJf "$G/$ad.tar.xz" -C "$NL/$ad" --strip-components=1 --no-same-owner
  ln -sfn "$NL/$ad" "$NL/guncel"
  echo "Node $("$NL/guncel/bin/node" -v) kuruldu"
fi
ln -sfn "$NL/guncel/bin/node" /usr/local/bin/node
if [ ! -f /etc/systemd/system/whitenote.service.d/node.conf ]; then   # hizmet /usr/bin/node'u değil bu Node'u kullansın
  mkdir -p /etc/systemd/system/whitenote.service.d
  printf '[Service]\nExecStart=\nExecStart=/usr/local/bin/node --no-warnings %s/sunucu/whitenote-sunucu.js\n' "$UYG" > /etc/systemd/system/whitenote.service.d/node.conf
fi

echo "== 6) Uygulama (GitHub $DEPO, main)"
id whitenote >/dev/null 2>&1 || useradd --system --home /opt/whitenote --shell /usr/sbin/nologin whitenote
install -d -o whitenote -g whitenote -m 755 /opt/whitenote
install -d -o whitenote -g whitenote -m 700 "$VERI" "$VERI/yedek"
sha=$(curl -fsS -m 25 -H 'Accept: application/vnd.github.sha' -H 'User-Agent: whitenote-kurtar' "https://api.github.com/repos/$DEPO/commits/main" | tr -d '\r\n ')
[[ "$sha" =~ ^[0-9a-f]{40}$ ]] || { echo "GitHub'dan sürüm alınamadı"; exit 1; }
curl -fsSL -m 300 -H 'User-Agent: whitenote-kurtar' -o "$G/a.tgz" "https://codeload.github.com/$DEPO/tar.gz/$sha"
kok="${DEPO#*/}-$sha"
tar -tzf "$G/a.tgz" | grep -qvE "^$kok(/|\$)" && { echo "Arşivde beklenmeyen yol"; exit 1; }
mkdir "$G/x"
tar -xzf "$G/a.tgz" -C "$G/x" --no-same-owner --no-same-permissions
for f in index.html sunucu/whitenote-sunucu.js manifest.webmanifest; do [ -s "$G/x/$kok/$f" ] || { echo "Arşivde eksik: $f"; exit 1; }; done
systemctl stop whitenote 2>/dev/null || true
rm -rf "$UYG.yeni"
cp -r "$G/x/$kok" "$UYG.yeni"
chmod -R a+rX "$UYG.yeni"
chown -R whitenote: "$UYG.yeni"
rm -rf "$UYG"
mv "$UYG.yeni" "$UYG"
echo "$sha" > /var/lib/whitenote-guncelle/kurulu; date +%s > /var/lib/whitenote-guncelle/zaman
rm -f /var/lib/whitenote-guncelle/basarisiz /var/lib/whitenote-guncelle/etag
echo "Uygulama ${sha:0:7} kuruldu"

echo "== 7) Veritabanı geri yükleniyor"
dbad=$(basename "$DBA" .age)
install -o whitenote -g whitenote -m 600 "$G/veri.db" "$VERI/yedek/$dbad"
koy /var/lib/whitenote/eposta.json 600
if [ -f "$VERI/eposta.json" ]; then chown whitenote: "$VERI/eposta.json"; fi
runuser -u whitenote -- env WN_VERI="$VERI" /usr/local/bin/node --no-warnings "$UYG/sunucu/whitenote-sunucu.js" geri-yukle "$VERI/yedek/$dbad"

echo "== 8) Hizmetler"
systemctl daemon-reload
systemctl enable --now whitenote >/dev/null 2>&1
if saglam; then echo "Sunucu çalışıyor: $(curl -fsS http://127.0.0.1:8080/api/durum | head -c 160)"
else echo "UYARI: sunucu cevap vermedi:"; journalctl -u whitenote -n 30 --no-pager -o cat; exit 1; fi
if [ "$TUNELSIZ" = 1 ]; then
  systemctl disable --now cloudflared >/dev/null 2>&1 || true
  echo "Tünel açılmadı (--tunelsiz: prova). Gerçek geçişte: sudo bash kurtar.sh ... (seçeneksiz) ya da sudo systemctl enable --now cloudflared"
elif [ -s /etc/cloudflared/config.yml ]; then
  systemctl enable --now cloudflared >/dev/null 2>&1 || true
  systemctl restart cloudflared; sleep 8
  systemctl is-active --quiet cloudflared && echo "Tünel çalışıyor" || echo "UYARI: tünel çalışmıyor: sudo journalctl -u cloudflared -n 30"
fi
zam=(whitenote-guncelle.timer whitenote-gozcu.timer whitenote-bilesen.timer whitenote-drive-yedek.timer)
if [ "$TUNELSIZ" = 1 ]; then zam=(); fi   # provada yeni Pi Drive'a yazmasın, nabız göndermesin, kendini güncellemesin
for t in "${zam[@]}"; do
  if [ -f "/etc/systemd/system/$t" ] && systemctl enable --now "$t" >/dev/null 2>&1; then echo "  $t açık"; fi
done

echo "== 9) Dışarıdan deneme"
adres=$(grep -ho 'WN_ADRES=[^ ]*' /etc/systemd/system/whitenote.service /etc/systemd/system/whitenote.service.d/*.conf 2>/dev/null | tail -n 1 | cut -d= -f2- || true)
if [ -n "$adres" ] && [ "$TUNELSIZ" = 0 ]; then
  sleep 5
  if curl -fsS -m 15 "$adres/api/durum" >/dev/null; then echo "$adres açılıyor."; else echo "UYARI: $adres dışarıdan açılmadı (tünel bağlanması bir dakika sürebilir; yeniden dene: curl $adres/api/durum)"; fi
fi

shred -u "$ANAHTAR" 2>/dev/null || rm -f "$ANAHTAR"
echo
if [ "$TUNELSIZ" = 1 ]; then
  echo "PROVA TAMAM: yeni Pi yedekten açıldı (tünel kapalı). Özel anahtar Pi'den silindi."
  echo "Bu karttan devam etmeyeceksen Pi'yi kapatıp kartı sil; kart Drive erişimini ve tünel kimliğini taşıyor."
  exit 0
fi
echo "KURTARILDI. Özel anahtar Pi'den silindi (senin saklı kopyan duruyor)."
echo " • Yedekten sonra yapılan değişiklikler kayıp; cihazlarda gönderilmeyi bekleyenler kendiliğinden gönderilir."
echo " • Eski Pi'yi açma (aynı tünel). Yeni Pi'ye SSH anahtarını koy: ssh-copy-id san@PI-ADRESI"
[ "$AG" = 1 ] && echo " • Ağ ayarları değişti: sudo reboot"
echo " • Bir gece sonra Drive yedeğinin gittiğini Yönetim → E-posta → Uyarılar'dan ya da /var/lib/whitenote-yedek/durum.json'dan denetle."
