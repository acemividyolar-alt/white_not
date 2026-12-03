#!/bin/bash
# White Note: dış nabız adreslerini ayarlar (healthchecks.io gibi bir "ölü adam anahtarı" servisi).
# Kullanım: sudo bash /usr/local/lib/whitenote/whitenote-nabiz-ayarla.sh
#   NABIZ_URL: sunucu sağlıklıyken 5 dakikada bir sinyal (öneri: healthchecks.io'da dönem 5 dk, tolerans 10 dk)
#   YEDEK_URL: gece Drive yedeği bitince sinyal (öneri: dönem 1 gün, tolerans 2 saat)
# Adresler gizlidir (bilen sahte "yaşıyorum" gönderebilir): dosya yalnız root'un okuyabileceği biçimde yazılır.
# Boş bırakılan adres kaldırılır.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "sudo ile çalıştır."; exit 1; }
F=/etc/whitenote-gozcu/nabiz.conf
umask 077
mkdir -p /etc/whitenote-gozcu
eskiN=$(sed -n 's/^NABIZ_URL=//p' "$F" 2>/dev/null | head -n 1 || true)
eskiY=$(sed -n 's/^YEDEK_URL=//p' "$F" 2>/dev/null | head -n 1 || true)
echo "Şu an: nabız ${eskiN:+ayarlı}${eskiN:-yok} · yedek ${eskiY:+ayarlı}${eskiY:-yok}"
oku() {   # $1 soru → adres (https://… ya da boş)
  local u
  while true; do
    read -r -p "$1 (boş: kaldır): " u
    u=$(printf '%s' "$u" | tr -d '[:space:]"'"'")
    if [ -z "$u" ] || [[ "$u" =~ ^https://[A-Za-z0-9./_-]+$ ]]; then printf '%s' "$u"; return; fi
    echo "  https:// ile başlayan bir adres yaz (ör. https://hc-ping.com/…)." >&2
  done
}
n=$(oku "Nabız adresi (sunucu ayakta)")
y=$(oku "Yedek adresi (gece Drive yedeği)")
printf 'NABIZ_URL=%s\nYEDEK_URL=%s\n' "$n" "$y" > "$F.yeni" && chmod 600 "$F.yeni" && mv -f "$F.yeni" "$F"
echo "Kaydedildi."
if [ -n "$n" ]; then
  if curl -fsS -m 10 -o /dev/null "$n"; then echo "✓ Nabız adresine ilk sinyal gitti."; else echo "✗ Nabız adresine ulaşılamadı; adresi denetle."; fi
fi
if [ -n "$y" ]; then
  if curl -fsS -m 10 -o /dev/null "$y"; then echo "✓ Yedek adresine ilk sinyal gitti."; else echo "✗ Yedek adresine ulaşılamadı; adresi denetle."; fi
fi
