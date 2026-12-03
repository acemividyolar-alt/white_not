#!/bin/bash
# =====================================================================
# White Note — Pi güvence kurulumu (bir kez; tekrar çalıştırmak güvenlidir)
#   • Güncellemeden önce anlık yedek + duman testi (whitenote-guncelle.sh, wn-ortak.sh)
#   • Yerel gözcü: takılan sunucuyu yeniden başlatır; isteğe bağlı dış nabız (whitenote-gozcu)
#   • Şifreli Drive yedeği + şifreli ayar paketi + ikinci disk desteği (whitenote-drive-yedek.sh, age)
#   • Node 22.x yamaları, cloudflared, çekirdek denetimi (whitenote-bilesen)
#   • Sunucuya bellek sınırı (sızıntıda süreç yeniden başlar)
#   • Kayıtlar (journalctl) diske yazılır: yeniden başlatmada kaybolmaz
# Kullanım (Pi'de, bu dosyalarla aynı klasörde):  sudo bash pi-guvence-kur.sh
# Hiçbir şey GitHub'dan indirilip yönetici olarak çalıştırılmaz: betikler bu klasördeki kopyalardan kurulur.
# =====================================================================
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "sudo ile çalıştır: sudo bash $0"; exit 1; }
K=$(cd "$(dirname "$0")" && pwd)
L=/usr/local/lib/whitenote
S=/etc/systemd/system
KUL="${SUDO_USER:-san}"
EV=$(getent passwd "$KUL" | cut -d: -f6)
BETIKLER=(wn-ortak.sh whitenote-guncelle.sh whitenote-gozcu.sh whitenote-bilesen.sh whitenote-drive-yedek.sh whitenote-nabiz-ayarla.sh)
BIRIMLER=(whitenote-gozcu.service whitenote-gozcu.timer whitenote-bilesen.service whitenote-bilesen.timer whitenote-drive-yedek.service whitenote-drive-yedek.timer)
for f in "${BETIKLER[@]}" "${BIRIMLER[@]}"; do [ -s "$K/$f" ] || { echo "Eksik dosya: $K/$f"; exit 1; }; done
for f in "${BETIKLER[@]}"; do bash -n "$K/$f" || { echo "Söz dizimi hatası: $f"; exit 1; }; done
saglam() { for _ in $(seq 1 30); do curl -fsS --max-time 2 http://127.0.0.1:8080/api/durum >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }

echo "== 1) age (yedek şifreleme aracı, Debian paketi)"
if ! command -v age >/dev/null; then apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq age; fi
echo "age $(age --version)"

echo "== 2) Betikler ve zamanlayıcılar"
install -d -m 755 "$L"
for f in "${BETIKLER[@]}"; do install -m 755 "$K/$f" "$L/$f"; done
chmod 644 "$L/wn-ortak.sh"
for f in "${BIRIMLER[@]}"; do install -m 644 "$K/$f" "$S/$f"; done
install -d -m 755 /var/lib/whitenote-gozcu /var/lib/whitenote-bilesen /var/lib/whitenote-yedek
install -d -m 700 /etc/whitenote-gozcu /etc/whitenote-yedek
echo "Kuruldu: ${BETIKLER[*]}"

echo "== 3) Sunucuya bellek sınırı (şu an ~125 MB kullanıyor; sınır 768 MB)"
install -d -m 755 "$S/whitenote.service.d"
printf '# Bellek sızıntısında süreç öldürülür ve systemd yeniden başlatır (Restart=on-failure)\n[Service]\nMemoryMax=768M\n' > "$S/whitenote.service.d/bellek.conf"

echo "== 3b) Kayıtlar yeniden başlatmada silinmesin"
# Raspberry Pi OS günlüğü yalnız bellekte tutar (/usr/lib/systemd/journald.conf.d/40-rpi-volatile-storage.conf):
# Pi yeniden başlayınca gece yedeğinin ve kesintinin kaydı kayboluyordu. 50-… dosyası 40-…'ın ayarını geçersiz kılar.
install -d -m 755 /etc/systemd/journald.conf.d
printf '# White Note: kayıtlar diske yazılsın (Pi OS varsayılanı yalnız bellek); en çok 200 MB yer kaplar\n[Journal]\nStorage=persistent\nSystemMaxUse=200M\n' > /etc/systemd/journald.conf.d/50-whitenote-kalici.conf
mkdir -p /var/log/journal && systemd-tmpfiles --create --prefix /var/log/journal   # sahiplik ve izinler systemd'nin kendi kuralıyla
systemctl restart systemd-journald && journalctl --flush
echo "Kayıtlar diskte: $(journalctl --disk-usage 2>/dev/null)"

echo "== 4) cloudflared da gece kendiliğinden güncellensin"
o=$(apt-cache policy 2>/dev/null | grep -A1 'pkg.cloudflare.com' | grep -o 'o=[^,]*' | head -n 1 | cut -d= -f2 || true)
if [ -n "$o" ]; then
  printf '// White Note: Cloudflare tüneli (cloudflared) deposu da kendiliğinden güncellensin\nUnattended-Upgrade::Origins-Pattern {\n        "origin=%s";\n};\n' "$o" > /etc/apt/apt.conf.d/51whitenote-cloudflared
  echo "origin=$o eklendi"
else
  echo "cloudflared deposu bulunamadı; atlandı"
fi

echo "== 5) Yedek şifreleme anahtarı"
OZEL="$EV/whitenote-yedek-ozel-anahtar.txt"
if [ -s /etc/whitenote-yedek/age.pub ]; then
  echo "Anahtar zaten var. Açık anahtar: $(cat /etc/whitenote-yedek/age.pub)"
else
  rm -f "$OZEL"
  ( umask 077; age-keygen -o "$OZEL" >/dev/null 2>&1 )
  chown "$KUL:" "$OZEL"; chmod 600 "$OZEL"
  age-keygen -y "$OZEL" > /etc/whitenote-yedek/age.pub
  chmod 644 /etc/whitenote-yedek/age.pub
  echo "Yeni anahtar üretildi. Açık anahtar (Pi'de kalır): $(cat /etc/whitenote-yedek/age.pub)"
  echo "ÖZEL anahtar şimdilik $OZEL dosyasında (yalnız $KUL okuyabilir)."
  echo "Bilgisayara alınıp Pi'den silinecek: Pi'de yalnız açık anahtar kalmalı."
fi

echo "== 6) Etkinleştir"
systemctl daemon-reload
systemctl enable --now whitenote-gozcu.timer whitenote-bilesen.timer >/dev/null 2>&1
systemctl enable whitenote-drive-yedek.timer >/dev/null 2>&1
systemctl restart whitenote
if saglam; then echo "Sunucu çalışıyor (bellek sınırı: $(systemctl show whitenote -p MemoryMax --value))"; else echo "UYARI: sunucu 30 sn'de cevap vermedi"; journalctl -u whitenote -n 20 --no-pager -o cat; fi

echo "== 7) Gözcü denemesi"
systemctl start whitenote-gozcu.service && echo "Gözcü çalıştı: $(systemctl is-active whitenote-gozcu.timer) (dakikada bir)"

echo "== 8) Şifreli Drive yedeği ve ayar paketi (bir iki dakika sürebilir)"
if systemctl start whitenote-drive-yedek.service; then echo "Tamam: $(cat /var/lib/whitenote-yedek/durum.json)"
else echo "Drive yedeği başarısız:"; journalctl -u whitenote-drive-yedek -n 25 --no-pager -o cat; fi

echo "== 9) Bileşenler (Node yaması varsa şimdi kurulur; duman testinden geçmezse kurulmaz)"
systemctl start whitenote-bilesen.service || true
journalctl -u whitenote-bilesen -n 15 --no-pager -o cat 2>/dev/null | tail -n 8 || true
echo "Durum: $(cat /var/lib/whitenote-bilesen/durum.json 2>/dev/null)"
saglam && echo "Sunucu çalışıyor: $(curl -fsS http://127.0.0.1:8080/api/durum | head -c 200)"

echo
echo "TAMAM. Sıradakiler:"
echo " • Dış nabız (healthchecks.io gibi) adresleri: sudo bash $L/whitenote-nabiz-ayarla.sh"
echo " • İkinci yedek diski takınca: bağlama noktasını /etc/whitenote-yedek/ikinci-disk dosyasına yaz (README)"
[ -s "$OZEL" ] && echo " • Özel anahtar $OZEL: bilgisayara alınacak ve Pi'den silinecek"
echo "Bu pencereyi kapatabilirsin."
