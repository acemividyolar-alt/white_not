#!/bin/bash
# =====================================================================
# White Note — yerel gözcü ve dış nabız (whitenote-gozcu.timer dakikada bir çalıştırır; root)
#
# 1) Gözcü: sunucu ayakta görünüp takıldıysa (sonsuz döngü, kilitlenme …) systemd bunu fark etmez; ziyaretçi
#    Cloudflare'in 524 sayfasını görür. Gözcü dakikada bir http://127.0.0.1:8080/api/durum'a 5 sn süreyle bakar;
#    3 kez üst üste cevap alamazsa hizmeti yeniden başlatır. Olay /var/lib/whitenote-gozcu/durum.json'a yazılır;
#    sunucu açılınca yöneticilere e-postayla haber verir (Yönetim → E-posta → Uyarı e-postaları).
#    Güncelleme sürerken (whitenote-guncelle / whitenote-bilesen) ya da hizmet bilerek durdurulmuşken karışmaz.
# 2) Nabız (isteğe bağlı): /etc/whitenote-gozcu/nabiz.conf'ta NABIZ_URL varsa (ör. healthchecks.io), sunucu sağlıklıyken
#    en çok 5 dakikada bir oraya "yaşıyorum" sinyali gider; hizmet çalışmıyorsa ya da yeniden başlatma işe yaramadıysa
#    "/fail" gider. Pi kapanır ya da internet giderse sinyal kesilir; dışarıdaki servis e-posta gönderir.
#    Ayarlamak: sudo bash /usr/local/lib/whitenote/whitenote-nabiz-ayarla.sh
#
# Kayıtlar: journalctl -t WN-GOZCU · Durdurmak: sudo systemctl disable --now whitenote-gozcu.timer
# =====================================================================
set -uo pipefail
PORT="${WN_PORT:-8080}"
D=/var/lib/whitenote-gozcu
SAYAC=/run/whitenote-gozcu.sayac
SON_NABIZ=/run/whitenote-gozcu.nabiz
SON_YB=/run/whitenote-gozcu.yeniden
umask 022
mkdir -p "$D" && chmod 755 "$D"

NABIZ_URL=$(sed -n 's/^NABIZ_URL=//p' /etc/whitenote-gozcu/nabiz.conf 2>/dev/null | head -n 1 | tr -d '\r"'"'" || true)
[[ "$NABIZ_URL" =~ ^https://[A-Za-z0-9./_-]+$ ]] || NABIZ_URL=""
nabiz() {   # $1: "" (yaşıyorum) ya da "/fail"
  [ -n "$NABIZ_URL" ] || return 0
  if [ -z "$1" ]; then   # sağlıklıyken 5 dakikada bir yeter
    local son; son=$(cat "$SON_NABIZ" 2>/dev/null || echo 0)
    [ $(( $(date +%s) - son )) -lt 290 ] && return 0
  fi
  curl -fsS -m 10 --retry 2 -o /dev/null "$NABIZ_URL$1" 2>/dev/null && date +%s > "$SON_NABIZ"
  return 0
}

# Güncelleme sürerken karışma: o betikler hizmeti kendileri yeniden başlatıp denetler
for k in /var/lib/whitenote-guncelle/kilit /var/lib/whitenote-bilesen/kilit; do
  if [ -e "$k" ] && ! flock -n "$k" true 2>/dev/null; then exit 0; fi
done

durum=$(systemctl is-active whitenote 2>/dev/null)
case "$durum" in
  active) ;;
  activating|reloading|deactivating) exit 0 ;;   # zaten yeniden başlıyor
  *) echo 0 > "$SAYAC"; nabiz /fail; exit 0 ;;    # durdurulmuş ya da çökmüş: gözcü başlatmaz, nabız "çalışmıyor" der
esac

if curl -fsS -m 5 -o /dev/null "http://127.0.0.1:$PORT/api/durum" 2>/dev/null; then
  echo 0 > "$SAYAC"
  nabiz ""
  exit 0
fi

n=$(( $(cat "$SAYAC" 2>/dev/null || echo 0) + 1 ))
echo "$n" > "$SAYAC"
logger -t WN-GOZCU "Sunucu 5 saniyede cevap vermedi ($n/3)"
[ "$n" -lt 3 ] && exit 0

# Son 15 dakikada zaten yeniden başlatıldıysa işe yaramamış demektir: dışarıya da haber ver
son_yb=$(cat "$SON_YB" 2>/dev/null || echo 0)
[ $(( $(date +%s) - son_yb )) -lt 900 ] && nabiz /fail

logger -t WN-GOZCU "3 dakikadır cevap yok; whitenote yeniden başlatılıyor"
echo "Son kayıtlar:"; journalctl -u whitenote -n 20 --no-pager -o cat 2>/dev/null || true
systemctl restart whitenote
echo 0 > "$SAYAC"
date +%s > "$SON_YB"
toplam=$(( $(sed -n 's/.*"sayi":\([0-9]*\).*/\1/p' "$D/durum.json" 2>/dev/null || echo 0) + 1 ))
printf '{"son":%s,"sayi":%s}\n' "$(date +%s)" "$toplam" > "$D/durum.json.yeni" && mv -f "$D/durum.json.yeni" "$D/durum.json"
