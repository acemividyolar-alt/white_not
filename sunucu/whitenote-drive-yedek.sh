#!/bin/bash
# =====================================================================
# White Note — gece yedeğinin şifreli dış kopyası (whitenote-drive-yedek.timer her gece 04:00'te çalıştırır; root)
#
# 1) Sunucunun gece yedeği (03:30, /var/lib/whitenote/yedek/whitenote-GÜN.db) age ile ŞİFRELENİR ve Google Drive'daki
#    "whitenote_yedek_kayit" klasörüne gider (whitenote-GÜN.db.age). Drive'da son 30 gün + son 12 ayın birer yedeği kalır.
# 2) Ayar paketi: veritabanında olmayan ama siteyi ayakta tutan dosyalar (Cloudflare tüneli, Drive erişimi, e-posta
#    ayarı, systemd birimleri, Pi betikleri, ağ ayarı …) şifreli tek paket olarak Drive'da "ayar/" altına gider (son 10).
#    Pi'nin diski ölürse yeni bir Pi bu iki dosya ve özel anahtarla kurulur: sunucu/kurtar.sh, README → "Felaket kurtarma".
# 3) İkinci disk (isteğe bağlı): /etc/whitenote-yedek/ikinci-disk dosyasında bir bağlama noktası (ör. /mnt/wn-yedek)
#    yazıyorsa ve orada bir disk takılıysa, aynı şifreli dosyalar oraya da kopyalanır (son 60 gün + 20 ayar paketi).
# 4) Nabız (isteğe bağlı): /etc/whitenote-gozcu/nabiz.conf'ta YEDEK_URL varsa iş bitince oraya sinyal gider.
#
# Şifreleme: Pi'de yalnız AÇIK anahtar durur (/etc/whitenote-yedek/age.pub). Pi ele geçse bile yedekler çözülemez;
# özel anahtar yalnız sahibindedir. Drive izni "drive.file": rclone yalnız kendi oluşturduğu dosyaları görür.
# Durum: /var/lib/whitenote-yedek/durum.json (sunucu bunu okur; sorun olursa yöneticilere e-posta gider).
# Kayıtlar: journalctl -u whitenote-drive-yedek · Hemen dene: sudo systemctl start whitenote-drive-yedek
# =====================================================================
set -Eeuo pipefail
CONF=/etc/whitenote-yedek/rclone.conf
PUB=/etc/whitenote-yedek/age.pub
UZAK=gdrive:whitenote_yedek_kayit
KAYNAK=/var/lib/whitenote/yedek
DURUM_KLASOR=/var/lib/whitenote-yedek
DURUM=$DURUM_KLASOR/durum.json
R=(rclone --config "$CONF" --retries 5 --low-level-retries 10)
umask 077

mkdir -p "$DURUM_KLASOR" && chmod 755 "$DURUM_KLASOR"
G=$(mktemp -d /tmp/wn-yedek.XXXXXX)
YEDEK_URL=$(sed -n 's/^YEDEK_URL=//p' /etc/whitenote-gozcu/nabiz.conf 2>/dev/null | head -n 1 | tr -d '\r"'"'" || true)
[[ "$YEDEK_URL" =~ ^https://[A-Za-z0-9./_-]+$ ]] || YEDEK_URL=""
nabiz() { [ -n "$YEDEK_URL" ] && curl -fsS -m 10 --retry 2 -o /dev/null "$YEDEK_URL$1" 2>/dev/null; return 0; }
temiz() { mesaj=$(printf '%s' "$1" | tr -d '"\\' | tr '\n\r\t' '   ' | cut -c1-200); }
durum() {   # $1 durum, $2 mesaj, $3 ek alanlar (JSON parçası)
  local mesaj; temiz "$2"
  printf '{"durum":"%s","zaman":%s,"mesaj":"%s","sifreli":true%s}\n' "$1" "$(date +%s)" "$mesaj" "${3:-}" > "$DURUM.yeni" && chmod 644 "$DURUM.yeni" && mv "$DURUM.yeni" "$DURUM"
}
trap 'rm -rf "$G"' EXIT
trap 'durum hata "satır $LINENO: komut başarısız"; nabiz /fail' ERR

[ -s "$PUB" ] || { durum hata "şifreleme anahtarı yok ($PUB): pi-guvence-kur.sh çalıştırılmalı"; nabiz /fail; exit 1; }
command -v age >/dev/null || { durum hata "age kurulu değil (sudo apt install age)"; nabiz /fail; exit 1; }
sifrele() { age -R "$PUB" -o "$2" "$1"; }   # $1 düz → $2 şifreli
gonder() {   # $1 yerel dosya, $2 uzak yol: gönderir ve md5 ile doğrular
  "${R[@]}" copyto "$1" "$2"
  local y u
  y=$(md5sum "$1" | cut -d' ' -f1)
  u=$("${R[@]}" md5sum "$2" | cut -d' ' -f1)
  [ "$y" = "$u" ] || { durum hata "$(basename "$2") Drive'a bozuk gitti (md5 farklı)"; nabiz /fail; exit 1; }
}

# 1) Veritabanı yedeği
son=$(ls -1 "$KAYNAK"/whitenote-*.db 2>/dev/null | sort | tail -n 1 || true)
if [ -z "$son" ]; then durum hata "sunucuda yedek dosyası bulunamadı"; echo "Yedek bulunamadı: $KAYNAK"; nabiz /fail; exit 1; fi
ad=$(basename "$son")
sifrele "$son" "$G/$ad.age"
gonder "$G/$ad.age" "$UZAK/$ad.age"
echo "Şifreli gönderildi ve doğrulandı: $ad.age ($(du -k "$G/$ad.age" | cut -f1) KB)"

# Saklama: son 30 dosya + son 12 ayın her birinin ilk dosyası
mapfile -t hepsi < <("${R[@]}" lsf --files-only --max-depth 1 --include 'whitenote-*.db.age' "$UZAK" | sort)
declare -A tut=() ay=()
n=${#hepsi[@]}
for ((i = n - 30; i < n; i++)); do if [ "$i" -ge 0 ]; then tut["${hepsi[$i]}"]=1; fi; done
for f in "${hepsi[@]}"; do m=${f:10:7}; if [ -z "${ay[$m]:-}" ]; then ay[$m]=$f; fi; done
while read -r m; do if [ -n "$m" ]; then tut["${ay[$m]}"]=1; fi; done < <(printf '%s\n' "${!ay[@]}" | sort | tail -n 12)
silinen=0
for f in "${hepsi[@]}"; do
  if [ -z "${tut[$f]:-}" ]; then "${R[@]}" deletefile "$UZAK/$f"; silinen=$((silinen + 1)); fi
done
kalan=$((n - silinen))

# Eski düz (şifresiz) yedekler: bir kez şifrelenip yerine konur, düz hâli Drive çöp kutusuna gider (30 günde kendiliğinden silinir)
mapfile -t duzler < <("${R[@]}" lsf --files-only --max-depth 1 --include 'whitenote-*.db' "$UZAK" | sort)
for f in "${duzler[@]}"; do
  [ -n "$f" ] || continue
  if ! printf '%s\n' "${hepsi[@]}" | grep -qxF "$f.age"; then
    if [ -f "$KAYNAK/$f" ]; then cp "$KAYNAK/$f" "$G/duz.db"; else "${R[@]}" copyto "$UZAK/$f" "$G/duz.db"; fi
    sifrele "$G/duz.db" "$G/duz.db.age"
    gonder "$G/duz.db.age" "$UZAK/$f.age"
    rm -f "$G/duz.db" "$G/duz.db.age"
    kalan=$((kalan + 1))   # yukarıdaki sayımda yoktu (sayım düz yedekler şifrelenmeden önce yapıldı)
  fi
  "${R[@]}" deletefile "$UZAK/$f"
  echo "Düz yedek şifreliyle değiştirildi: $f"
done

# 2) Ayar paketi (var olanlar; yoksa atlanır)
gun=$(date +%F)
AYARLAR=(/etc/cloudflared /home/san/.cloudflared /etc/whitenote-yedek /etc/whitenote-gozcu /var/lib/whitenote/eposta.json
  /etc/systemd/system/whitenote.service /etc/systemd/system/whitenote.service.d /etc/systemd/system/cloudflared.service
  /etc/systemd/system/whitenote-guncelle.service /etc/systemd/system/whitenote-guncelle.timer
  /etc/systemd/system/whitenote-drive-yedek.service /etc/systemd/system/whitenote-drive-yedek.timer
  /etc/systemd/system/whitenote-gozcu.service /etc/systemd/system/whitenote-gozcu.timer
  /etc/systemd/system/whitenote-bilesen.service /etc/systemd/system/whitenote-bilesen.timer
  /usr/local/lib/whitenote /etc/apt/apt.conf.d/20auto-upgrades /etc/apt/apt.conf.d/51whitenote-cloudflared
  /etc/apt/sources.list.d /usr/share/keyrings/cloudflare-main.gpg /etc/netplan /etc/NetworkManager/system-connections
  /etc/hostname /etc/hosts /var/lib/whitenote-guncelle/kurulu /etc/systemd/journald.conf.d)
var=()
for p in "${AYARLAR[@]}"; do [ -e "$p" ] && var+=("$p"); done
for p in /home/san/*.sh; do [ -f "$p" ] && var+=("$p"); done
tar -czf "$G/ayar.tar.gz" --absolute-names --ignore-failed-read "${var[@]}" 2>/dev/null || [ $? -eq 1 ]   # 1: okunurken değişen dosya; yine de paketlenir
sifrele "$G/ayar.tar.gz" "$G/ayar-$gun.tar.gz.age"
gonder "$G/ayar-$gun.tar.gz.age" "$UZAK/ayar/ayar-$gun.tar.gz.age"
mapfile -t ayarlar < <("${R[@]}" lsf --files-only --include 'ayar-*.tar.gz.age' "$UZAK/ayar" | sort)
na=${#ayarlar[@]}
for ((i = 0; i < na - 10; i++)); do "${R[@]}" deletefile "$UZAK/ayar/${ayarlar[$i]}"; done
echo "Ayar paketi gönderildi: ayar-$gun.tar.gz.age (${#var[@]} öğe)"

# 3) İkinci disk (isteğe bağlı)
ikinci='"ikinci":"yok"'; ek_mesaj=""; son_durum=tamam
IK=$(head -n 1 /etc/whitenote-yedek/ikinci-disk 2>/dev/null | tr -d '\r' || true)
if [ -n "$IK" ]; then
  if mountpoint -q "$IK"; then
    H="$IK/whitenote-yedek"
    if mkdir -p "$H/ayar" && cp "$G/$ad.age" "$H/$ad.age.yeni" && mv -f "$H/$ad.age.yeni" "$H/$ad.age" &&
       cp "$G/ayar-$gun.tar.gz.age" "$H/ayar/ayar-$gun.tar.gz.age" && sync; then
      ls -1 "$H"/whitenote-*.db.age 2>/dev/null | sort | head -n -60 | xargs -r rm -f --
      ls -1 "$H"/ayar/ayar-*.tar.gz.age 2>/dev/null | sort | head -n -20 | xargs -r rm -f --
      ikinci='"ikinci":"tamam"'; ek_mesaj="; ikinci diske de kopyalandı"
      echo "İkinci diske kopyalandı: $H"
    else
      ikinci='"ikinci":"hata"'; ek_mesaj="; ikinci diske yazılamadı ($IK)"; son_durum=uyari
    fi
  else
    ikinci='"ikinci":"takili-degil"'; ek_mesaj="; ikinci disk takılı değil ($IK)"; son_durum=uyari
  fi
fi

echo "Drive'da $kalan şifreli yedek var ($silinen eski yedek çöp kutusuna taşındı)$ek_mesaj."
durum "$son_durum" "$ad şifreli gönderildi; Drive'da $kalan yedek + ayar paketi$ek_mesaj" ",$ikinci"
nabiz ""
