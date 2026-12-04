# White Note sunucusu (Raspberry Pi)

Uygulamayı kendi alan adınla (ör. `https://whitenote.com.tr`) evdeki bir Raspberry Pi'den yayınlar ve
**ekip alanını** Firebase yerine bu sunucuda tutar:

- kullanıcı adı + şifre ile giriş (isteğe bağlı iki adımlı doğrulama)
- ekipler, davet kodları, roller (sahip / yönetici / üye / okur)
- anında eşitleme

Tek dosyadır, dış paket gerekmez (Node.js 22.13 ya da üstü yeter). Veriler Pi'deki bir SQLite dosyasında
durur ve her gece yedeklenir. Uygulamanın ekipte nasıl kullanıldığı ana
[README](../README.md#kendi-sunucunda-ekip-raspberry-pi)'de anlatılıyor.

İnternete açmak için **Cloudflare Tunnel** kullanılır:

- Modemde port açmak gerekmez.
- İnternet sağlayıcın CGNAT kullanıyor olsa da çalışır.
- HTTPS sertifikasını Cloudflare verir.

```
Tarayıcı ──HTTPS──> Cloudflare ──tünel──> cloudflared (Pi) ──> 127.0.0.1:8080 White Note sunucusu ──> SQLite
```

## 1. Pi'yi hazırla (bir kez)

1. **Raspberry Pi OS Lite (64-bit)** kur. Raspberry Pi Imager'ın ayarlarında kullanıcı adını, SSH anahtarını
   ve Wi-Fi'yi gir. Mümkünse kablolu ağ kullan; SD kart yerine USB 3 SSD daha dayanıklıdır.
2. Güncelle ve otomatik güvenlik güncellemelerini aç:
   ```bash
   sudo apt update && sudo apt full-upgrade -y
   sudo apt install -y git unattended-upgrades
   sudo dpkg-reconfigure -plow unattended-upgrades
   ```
3. **Node.js 22 LTS** (ya da 24):
   ```bash
   curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -
   sudo apt install -y nodejs
   node --version     # v22.13 ya da üstü olmalı (Raspberry Pi OS'un kendi paketi eskidir, bu yüzden NodeSource)
   ```
4. Sunucu için ayrı, oturum açamayan bir kullanıcı ve uygulamanın kopyası:
   ```bash
   sudo useradd --system --home /opt/whitenote --shell /usr/sbin/nologin whitenote
   sudo mkdir -p /opt/whitenote && sudo chown whitenote: /opt/whitenote
   sudo -u whitenote git clone https://github.com/acemividyolar-alt/white_not.git /opt/whitenote/white_not
   ```

## 2. Sunucuyu çalıştır

```bash
cd /opt/whitenote/white_not/sunucu
sudo cp whitenote.service /etc/systemd/system/
sudo nano /etc/systemd/system/whitenote.service     # WN_ADRES satırına kendi alan adını yaz
sudo systemctl daemon-reload
sudo systemctl enable --now whitenote
systemctl status whitenote                           # "active (running)" görmelisin
```

İlk kullanıcıyı (seni) yönetici olarak ekle. Şifre sorulur, en az 10 karakter olmalı:

```bash
sudo -u whitenote env WN_VERI=/var/lib/whitenote node /opt/whitenote/white_not/sunucu/whitenote-sunucu.js kullanici-ekle senin-adin --yonetici
```

Pi'nin kendisinde dene:

```bash
curl -s http://127.0.0.1:8080/api/durum
```

`{"whitenote":true,…}` cevabı sunucunun çalıştığını gösterir.

## 3. Alan adı ve Cloudflare Tunnel

1. Alan adını Cloudflare'e ekle (ücretsiz plan).
2. Kayıt firmasının (ör. Turhost) panelinde **nameserver**'ları Cloudflare'in verdiği iki adresle değiştir.
   `.tr` alan adlarında bu değişiklik günde birkaç kez işlenir. Cloudflare'de alan adı **Active** görünene
   kadar bekle.
3. Pi'ye `cloudflared` kur:
   ```bash
   curl -L https://pkg.cloudflare.com/cloudflare-main.gpg | sudo tee /usr/share/keyrings/cloudflare-main.gpg >/dev/null
   echo "deb [signed-by=/usr/share/keyrings/cloudflare-main.gpg] https://pkg.cloudflare.com/cloudflared any main" | sudo tee /etc/apt/sources.list.d/cloudflared.list
   sudo apt update && sudo apt install -y cloudflared
   ```
4. Tüneli oluştur ve alan adını bağla:
   ```bash
   cloudflared tunnel login                         # tarayıcıda alan adını seç
   cloudflared tunnel create whitenote
   cloudflared tunnel route dns whitenote whitenote.com.tr
   ```
5. `~/.cloudflared/config.yml` dosyasını oluştur. `UUID` yerine `tunnel create` komutunun yazdığı kimliği yaz:
   ```yaml
   tunnel: whitenote
   credentials-file: /home/KULLANICI/.cloudflared/UUID.json
   ingress:
     - hostname: whitenote.com.tr
       service: http://127.0.0.1:8080
     - service: http_status:404
   ```
6. Tüneli servis olarak başlat:
   ```bash
   sudo cloudflared --config ~/.cloudflared/config.yml service install
   ```
7. Cloudflare panelinde **SSL/TLS → Edge Certificates → Always Use HTTPS** açık olsun.

Artık `https://whitenote.com.tr` açılır. Ayrıntılar:
[Cloudflare belgesi](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/do-more-with-tunnels/local-management/create-local-tunnel).

## 4. İlk ekip

1. `https://whitenote.com.tr` adresini aç ve **Ekip**'e bas.
2. 2. adımda oluşturduğun kullanıcı adı ve şifreyle giriş yap.
3. **Yeni ekip kur**'a ekibin adını yaz.
4. Ekip açılınca **Ekip** penceresinde rolü, süreyi ve kişi sayısını seçip **Davet oluştur**'a bas.
   Bağlantıyı ekip arkadaşlarına gönder: bağlantıyı açan kişi kendi hesabını açar ve ekibe katılır.
5. İstersen **Hesap → İki adımlı doğrulamayı aç** ile hesabını telefonuna bağla. Açılınca 10 tek kullanımlık
   **kurtarma kodu** gösterilir (yalnız o an): telefon kaybolursa girişte telefondaki kodun yerine biri yazılır.
   Kalan kod sayısı ve "Yeni kurtarma kodları üret" Hesap'ta. **Hesap → Oturumlarım**'da kişi kendi açık
   oturumlarını (cihaz, son etkinlik, kısaltılmış adres) görür, tek tek ya da hepsini kapatır.
6. **KVKK.** Aydınlatma metni `gizlilik.html` (yayından önce içindeki `[iletişim adresi]` yerine gerçek bir
   iletişim adresi yaz). **Hesap → Verilerin ve hesabın**'da kişi sunucudaki kişisel verilerini tek JSON
   dosyası olarak indirir ya da **Hesabımı sil** der: hesap 14 gün sonra kalıcı silinir, bu sürede giriş yapıp
   vazgeçebilir (diğer cihazlardaki oturumları hemen kapanır). Silinince tek üyeli ekipleri içerikleriyle
   silinir; ortak ekiplerde yazdıkları kalır ama "silinen" olarak görünür, günlükte adı "silinen-hesap" olur.
   Başka üyesi olan bir ekibin sahibi önce **Sahipliği devret…** ile ekibi bir üyeye bırakmalıdır; son yönetici
   de (başka kullanıcılar varken) silinemez.

## Komutlar

```bash
sudo -u whitenote env WN_VERI=/var/lib/whitenote node /opt/whitenote/white_not/sunucu/whitenote-sunucu.js KOMUT
```

| Komut | İş |
| --- | --- |
| `kullanici-ekle AD [--yonetici]` | Yeni kullanıcı ekler (şifre sorulur). Normalde kullanıcılar davet koduyla kendileri hesap açar |
| `sifre-sifirla AD` | Şifreyi değiştirir, o kişinin açık oturumlarını kapatır |
| `totp-kapat AD` | İki adımlı doğrulamayı kapatır (telefon kaybolursa ve kurtarma kodu da kalmadıysa); kurtarma kodları da silinir |
| `kullanici-kapat AD` | Hesabı kapatır: giriş yapamaz, açık oturumları hemen kapanır |
| `kullanici-ac AD` | Kapatılan hesabı yeniden açar |
| `kullanicilar` | Kullanıcıları listeler (yönetici, iki adımlı, kapalı; e-postasız yöneticiler işaretlenir) |
| `giris-kodu AD` | Yöneticiye tek kullanımlık giriş kodu üretir (15 dakika geçerli). E-posta gelmiyorsa ya da yöneticinin doğrulanmış e-postası yoksa girişte e-posta kodunun yerine yazılır |
| `olaylar [N]` | Son N güvenlik olayı: girişler, hatalı denemeler, şifre / iki adımlı değişiklikleri, davetler, yedekler |
| `oturumlar AD` | Kişinin açık oturumları: ne zaman açıldı, hangi cihaz ve tarayıcı |
| `oturumlari-kapat AD` | Kişinin bütün oturumlarını kapatır; şüpheli bir giriş görürsen önce bunu, sonra `sifre-sifirla` |
| `yedek-al` | Hemen yedek alır |
| `geri-yukle DOSYA` | Yedeği geri yükler; önce sunucuyu durdur (aşağıda) |

## Yönetim paneli

Yönetici hesabıyla girince ekip penceresinde **Yönetim** düğmesi çıkar:

- **Özet:** şu an çevrimiçi ve seste olan kişi, açık oturum, kullanıcı (kapalı, yönetici, iki adımlı, e-postalı,
  silinecek, son 7 günde açılan / giren), ekip, kayıt, sohbet alanı ve mesaj sayıları; veritabanı ve disk boyutu,
  son yedek, e-posta ve Drive durumu, sunucu / uygulama sürümü ve son güncelleme, son 24 saatin olayları ve son
  hatalı denemeler. E-postası doğrulanmamış bir yönetici ya da kurulmamış e-posta gönderimi varsa en üstte uyarı
  çıkar. **Duyuru** de buradan yayınlanır (aşağıda).
- **Kullanıcılar:** herkesin son girişi, açık oturumu ve ekip sayısı. Bir kişinin satırındaki **İşlemler** ile:
  şifresini sıfırla (güçlü bir şifre üretilebilir; "ilk girişte değiştirsin" seçilebilir), oturumlarını kapat,
  iki adımlı doğrulamasını kapat, yönetici yap / yöneticiliğini al, **şifresini değiştirsin** (bir sonraki
  girişte yeni şifre koymadan giremez; açık oturumları kapanır), hesabını kapat / yeniden aç, **hesabı sil**
  (hemen ve kalıcı; onay için kullanıcı adı yeniden yazılır), kişinin istediği silmeyi iptal et, **görünen adını**
  değiştir, hangi cihazlardan girdiğini gör, e-postasını yaz ya da kaldır (yöneticinin yazdığı adres doğrulanmış
  sayılır). **Ayrıntılar**: hesabın açılışı, son girişi, ekipleri ve rolleri, sohbet alanları, kayıt ve mesaj
  sayısı, son 15 olayı.
- **Yeni kullanıcı:** davet kodu olmadan hesap açar (isteğe bağlı e-postasıyla); ilk şifresini kişiye güvendiğin
  bir yoldan ilet. Varsayılan olarak kişi ilk girişte kendi şifresini koyar.
- **Ekipler ve alanlar:** sunucudaki bütün ekipler ve sohbet alanları, yöneticinin üyesi olmadıkları da (yalnız
  adlar, üyeler ve sayılar; kayıtların ve mesajların içeriği görünmez). Bir ekibin sahipliği herhangi bir açık
  hesaba devredilir (ekipte değilse sahip olarak eklenir, eski sahip ekip yöneticisi olur); sohbet alanının
  kurucusu değiştirilir; ekip ya da alan, adı yeniden yazılarak silinir.
- **Kayıtlar:** yalnız yöneticiler görür. Üstte son 24 saatin özeti (giriş, hatalı giriş, bot / hız engeli, adres
  engeli, gönderilen e-posta, e-posta hatası, sunucu / yedek hatası). Kayıtlar türe göre süzülür (Sorunlar,
  Girişler, Hesaplar, Ekipler, Yönetim, E-posta, Bot / saldırı, Sistem), kullanıcı adı, adres (IP) ya da
  ayrıntıyla aranır ve **CSV indir** ile Excel'de açılacak dosyaya alınır. **Şu an engelli** listesinde çok hatalı
  deneme yüzünden kilitlenen adresler / kullanıcı adları ve bot belirtisi görülen adresler durur; yönetici
  bunları erkenden kaldırabilir. Sunucu hataları da (yol ve hata iletisiyle, istek içeriği olmadan) buraya düşer.
  Kayıtlar 180 gün saklanır.
- **E-posta:** SMTP ayarları, test e-postası ve yöneticilere giden **uyarılar** (aşağıda).

Değiştiren her işlemden önce yöneticinin şifresi (iki adımlı açıksa kodu da) yeniden sorulur; onay o oturumda
10 dakika geçerlidir. Kendi hesabını kapatamaz, silemez, kendi yöneticiliğini alamazsın; son yöneticinin hesabı
kapatılamaz ve silinemez. Her işlem güvenlik günlüğüne, yapan yöneticinin adıyla yazılır.

**Duyuru.** Özet'ten yazılan kısa metin (en çok 400 karakter, "Bilgi" ya da "Uyarı", 1–30 gün ya da kaldırılana
kadar) giriş yapmış herkesin sayfasının üstünde bant olarak görünür; açık sayfalara hemen ulaşır. Kişi × ile
kendi cihazında kapatır; yeni bir duyuru yeniden görünür.

### Yönetici girişi: zorunlu e-posta kodu

Yönetici hesabıyla girişte şifreden (ve iki adımlı açıksa telefon kodundan) sonra yöneticinin doğrulanmış
e-postasına 6 haneli bir kod gider (15 dakika geçerli, 5 yanlış denemede geçersiz, bir kez kullanılır; en sık
dakikada bir yeni kod). Kod yazılmadan oturum açılmaz. Açık oturumlar etkilenmez.

- Yöneticinin doğrulanmış e-postası yoksa ya da e-posta gönderimi kurulu değilse / gönderilemezse kod sunucuda
  üretilir: `giris-kodu AD` komutu (yukarıda) kodu yazar, girişte e-posta kodunun yerine o yazılır.
  Bu yüzden her yönetici **Ekip → Hesap → E-posta**'dan adresini eklemeli; Özet bunu hatırlatır.
- Hatalı kodlar güvenlik günlüğüne düşer, girişin hangi kodla yapıldığı (e-posta / komut satırı) yazılır.

## Davetsiz hesap açma (e-postayla doğrulanan)

E-posta gönderimi kuruluysa giriş penceresinde **Hesap aç** çıkar:

1. Kişi kullanıcı adı, görünen ad, e-posta ve şifre yazar; e-postasına 6 haneli bir kod gider (15 dakika geçerli,
   5 yanlış denemede geçersiz). Hesap bu adımda açılmaz; kullanıcı adı 15 dakika ayrılmış sayılır.
2. Kodu yazınca hesap açılır (e-postası doğrulanmış, yönetici değil, hiçbir ekipte değil) ve giriş yapılır.
   E-postası doğrulanmış yöneticilere "yeni hesap açıldı" e-postası gider.

- Adres zaten bir hesaba kayıtlıysa kod yerine o adrese "bu adresle zaten bir hesabın var" e-postası gider;
  ekrandaki cevap aynıdır (kimin kayıtlı olduğu bu yoldan öğrenilemez).
- Bot koruması açıktır (bulmaca, bal küpü, en az 2 saniye); bir adresten saatte en çok 5 hesap açma isteği.
- **Kapatmak / açmak:** Yönetim → Kullanıcılar → **Davetsiz hesap açma**. Kapatınca bekleyen kayıtlar da düşer;
  hesap yine davet koduyla ya da yöneticinin açmasıyla oluşur. E-posta kurulu değilse zaten kapalıdır.
- Tanımadığın bir hesabı Yönetim → Kullanıcılar → İşlemler → **Hesabı kapat** ile kapatabilirsin.

## E-posta ve "Şifremi unuttum"

E-posta gönderimi kurulunca:

- Herkes **Ekip → Hesap → E-posta** bölümünden adresini ekler; adrese gelen 6 haneli kodla doğrular.
- **Şifremi unuttum:** giriş penceresinde kullanıcı adını ya da e-posta adresini yazan kişinin doğrulanmış
  adresine 6 haneli bir kod gider (15 dakika geçerli, 5 yanlış denemede geçersiz, bir kez kullanılır). Kodla
  yeni şifre konur; bütün oturumlar kapanır. Cevap, hesap var olsun olmasın aynıdır (kimin kayıtlı olduğu
  anlaşılamaz). İki adımlı doğrulama açıksa girişte telefon kodu yine sorulur.
- **Bildirimler:** hesaba yeni bir cihazdan (tarayıcıdan) girilince, şifre değişince ya da sıfırlanınca, bir
  kurtarma kodu kullanılınca kişiye; bir adres çok hatalı giriş yüzünden engellenince yöneticilere (saatte en çok
  bir) e-posta gider.
- **"Bu sen değil misin?"** Yeni cihaz e-postasında tek kullanımlık bir bağlantı (7 gün geçerli) olur; açılıp
  onaylanınca kişinin bütün oturumları kapanır, sonra "Şifremi unuttum" ile şifresini değiştirmesi istenir.
  Bağlantı için `WN_ADRES` ayarlı olmalı (yoksa e-postada yalnız uyarı yazar).
- Kötüye kullanıma karşı alıcı başına saatte en çok 6 kod, 6 bildirim ve 20 yönetici uyarısı, sunucu genelinde
  saatte 60 e-posta gönderilir.

**Kurulum:** yönetici hesabıyla **Ekip → Yönetim → E-posta**. Ayarlar veri klasöründe `eposta.json`'da durur
(yalnız `whitenote` kullanıcısı okur); şifre bir daha gösterilmez. Kaydedince **Test e-postası gönder** ile dene.

- **Gmail:** sunucu `smtp.gmail.com`, SSL ve `465` (ya da STARTTLS ve `587`), kullanıcı adı ve gönderen adresi
  Gmail adresin. Şifre olarak normal Gmail şifren çalışmaz: Google hesabında iki adımlı doğrulamayı aç, sonra
  [myaccount.google.com/apppasswords](https://myaccount.google.com/apppasswords) sayfasından 16 karakterlik bir
  **uygulama şifresi** oluşturup onu yaz. Google hesap şifreni değiştirirsen uygulama şifresi iptal olur; yenisini gir.
- **Brevo** (ücretsiz, günde 300 e-posta): sunucu `smtp-relay.brevo.com`, STARTTLS ve `587`, kullanıcı adı
  Brevo'nun verdiği SMTP giriş adı, şifre SMTP anahtarı; gönderen adresini Brevo'da doğrula.
- Bağlantı her zaman şifrelidir (SSL ya da STARTTLS); şifresiz SMTP desteklenmez.

## Bot koruması

Herkese açık formlar (giriş, davet koduna bakma, hesap açma, şifremi unuttum, kodla sıfırlama) gönderilmeden
önce tarayıcı küçük bir bulmaca çözer (işlem kanıtı, ALTCHA benzeri: SHA-256 ile belli sayıda sıfır bit). İnsan
için ~0,1 saniyedir ve fark edilmez; aynı adresten hatalı deneme ya da bot belirtisi geldikçe zorlaşır (en çok
~1 milyon özet). Çözümler sunucunun imzasını taşır, 5 dakika geçerlidir ve bir kez kullanılır. Ayrıca:

- **Bal küpü:** formlarda insanın görmediği bir alan var; dolu gelirse istek reddedilir.
- **Süre:** hesap açma ve şifremi unuttum formu 2 saniyeden hızlı gönderilemez.
- **Hız sınırı:** bir adresten dakikada en çok 60 herkese açık istek ve 1200 API isteği (`WN_HIZ_ACIK`, `WN_HIZ_API`).
  Sohbet alanlarında ayrıca kişi başına dakikada en çok 30 mesaj ve 60 tepki / düzenleme (her biri alandaki herkese gider).
- **Deneme sınırı:** 15 dakikada bir adresten 20, bir kullanıcı adına 10 hatalı giriş; sonra 15 dakika bekleme.

Engellenen istekler **Kayıtlar**'a ("Bot engellendi", "Hız sınırı aşıldı", "Adres engellendi") ve sistem
günlüğüne tek satır olarak yazılır: `WN-GUVENLIK olay=giris-hatali ip=1.2.3.4`. İnternete açık kurulumda bu satırlarla
**fail2ban** adresi güvenlik duvarında da engelleyebilir. Örnek `/etc/fail2ban/filter.d/whitenote.conf`:

```ini
[Definition]
failregex = WN-GUVENLIK olay=(giris-hatali|totp-hatali|bot-engellendi|hiz-siniri|sifirlama-hatali) ip=<HOST>$
journalmatch = _SYSTEMD_UNIT=whitenote.service
```

ve `/etc/fail2ban/jail.d/whitenote.local`:

```ini
[whitenote]
enabled = true
backend = systemd
filter = whitenote
maxretry = 15
findtime = 15m
bantime = 1h
```

Cloudflare Tunnel arkasında adres Cloudflare'in başlığından gelir (`WN_VEKIL=cloudflare`); orada engeli
Cloudflare'in kendi kurallarıyla vermek daha doğrudur.

## Yalnız ev ağı

İnternete açmadan, evdeki telefon ve bilgisayarlardan kullanmak için `whitenote.service`'e (ya da bir ek
ayar dosyasına) şunlar yazılır:

```ini
Environment=WN_HOST=0.0.0.0
Environment=WN_YEREL_AG=1
Environment=WN_ADRES=
Environment=WN_VEKIL=
```

Sonra telefondan `http://PI-ADRESI:8080` açılır (Pi'nin ev ağındaki adresi, ör. `192.168.1.22`; iPhone'da
`http://raspberrypi.local:8080` de olur). `WN_YEREL_AG=1` yerel olmayan adreslerden gelen istekleri reddeder;
adres çubuğundaki ad da bir IP, `localhost` ya da `.local` adı olmalıdır (başka bir sitenin adını Pi'ye
yönlendirme saldırısına karşı). Bu modda bağlantı şifrelenmez (http): şifreler ev ağında açık gider, çevrimdışı
çalışma ve "uygulamayı yükle" yoktur. Pi'nin adresi değişmesin diye modemde ona sabit adres vermek iyi olur.

## Ayarlar

`whitenote.service` dosyasındaki `Environment=` satırları:

| Ayar | Varsayılan | Ne işe yarar |
| --- | --- | --- |
| `WN_ADRES` | (boş) | Sitenin adresi, ör. `https://whitenote.com.tr`. Değiştiren isteklerde aynı site denetimi ve güvenli çerez için gerekli |
| `WN_PORT` / `WN_HOST` | `8080` / `127.0.0.1` | Dinlenen adres. Tünel aynı cihazdan bağlandığı için dışarı açmaya gerek yok |
| `WN_VERI` | `/var/lib/whitenote` | Veritabanı ve yedekler (uygulama klasörünün dışında olmalı) |
| `WN_VEKIL` | `cloudflare` | Gerçek ziyaretçi adresi Cloudflare'in başlığından alınır (deneme sınırları için) |
| `WN_YEREL_AG` | (boş) | `1` ise yalnız ev ağından gelen isteklere cevap verilir (yukarıda) |
| `WN_KOTA_MB` / `WN_KOTA_ADET` | `300` / `100000` | Bir ekibin kayıtları için depolama sınırı |
| `WN_GECMIS_MB` | `150` | Bir ekibin eski sürümleri (not geçmişi) için en fazla yer; aşılınca en eskiler silinir |
| `WN_HIZ_ACIK` / `WN_HIZ_API` | `60` / `1200` | Bir adresten dakikada en çok herkese açık istek / bütün API isteği (bot koruması) |

## Güncelleme (kendiliğinden)

Pi yeni sürümleri kendisi kurar; elle bir şey yapmak gerekmez. `whitenote-guncelle.timer` üç dakikada bir
GitHub'daki `main` dalına bakar (değişiklik yoksa tek küçük istek; GitHub bunu istek sınırına saymaz). Yeni
sürüm varsa `whitenote-guncelle.sh`:

1. arşivi indirir ve denetler: her şey tek klasörün altında mı, `..` ya da bağlantı (link) var mı, gerekli
   dosyalar yerinde mi, sunucu kodunda söz dizimi hatası var mı (`node --check`, `whitenote` kullanıcısıyla);
2. veritabanının **anlık yedeğini** alır (`yedek/once-ZAMAN-ESKİ-YENİ.db`, denetlenir; son 10'u kalır). Yedek
   alınamazsa (disk dolu gibi) bu sefer kurmaz, sonra yeniden dener;
3. yeni sürümü bu yedeğin kopyasıyla ayrı bir bağlantı noktasında (8081) açıp **duman testinden** geçirir
   (`duman-testi.js`): sayfa ve içindeki her betiğin güvenlik politikasında (CSP) yeri, `/api/durum`, `sw.js`,
   geçici bir kullanıcıyla bulmaca + giriş, ekip kurma, çıkış. Geçmezse kurmaz; o sürüm bir daha denenmez;
4. uygulama klasörünü yenisiyle değiştirir ve hizmeti yeniden başlatır;
5. sunucu 30 saniyede cevap vermezse eski sürüme geri döner; o sürüm bir daha denenmez, daha yenisi beklenir.

Duman testi ve anlık yedek, `wn-ortak.sh` kuruluysa yapılır (`pi-guvence-kur.sh` kurar, aşağıda). Test elle de
çalışır: `node sunucu/duman-testi.js http://127.0.0.1:PORT VERI_KLASÖRÜ` (geçici kullanıcıyı o klasöre ekler; canlı
veritabanında çalıştırma).

### Bir güncellemeyi geri almak

Yeni sürüm açıldı ama veriyi bozdu ya da bir şey ters gitti: önceki sürüm ve kurulumdan hemen önceki veri birlikte
geri gelir.

```bash
ls -1t /var/lib/whitenote/yedek/once-*.db | head        # ad: once-ZAMAN-ESKİSÜRÜM-YENİSÜRÜM.db
sudo systemctl disable --now whitenote-guncelle.timer    # düzeltme gelene kadar kendiliğinden güncelleme dursun
sudo systemctl stop whitenote
sudo -u whitenote env WN_VERI=/var/lib/whitenote node /opt/whitenote/white_not/sunucu/whitenote-sunucu.js geri-yukle /var/lib/whitenote/yedek/once-....db
```

Sonra GitHub'da `main`'i eski sürüme döndür (ya da düzeltmeyi gönder) ve zamanlayıcıyı aç
(`sudo systemctl enable --now whitenote-guncelle.timer`): Pi `main`'deki sürümü kurup sunucuyu başlatır. Arada
site kapalı kalır (istersen `sudo systemctl start whitenote` ile şimdiki sürümle aç). Anlık yedekten sonra
yazılanlar kaybolur.

Yalnız uygulama dosyaları değişir: veriler (`/var/lib/whitenote`), hizmet ayarları ve betiğin kurulu kopyası
(`/usr/local/lib/whitenote/`) olduğu gibi kalır; GitHub'dan inen hiçbir şey yönetici olarak çalıştırılmaz.
Sunucu sayfaya sürümünü yazar (`<meta name="wn-surum">`); açık sayfalar sunucudaki sürümün değiştiğini görünce
uygun anda kendiliğinden yenilenir (arka plandan dönülünce ya da bir dakikadır dokunulmuyorken; yazı yazarken
ya da pencere açıkken beklenir).

```bash
journalctl -u whitenote-guncelle                 # kayıtlar
cat /var/lib/whitenote-guncelle/durum.json       # son durum (ayrıca /api/durum → "guncelleme")
sudo systemctl start whitenote-guncelle          # hemen dene
sudo systemctl disable --now whitenote-guncelle.timer   # kapat
```

Kurulum (Pi'deki kurulum betiği bunu yapar):

```bash
sudo install -d /usr/local/lib/whitenote
sudo install -m 755 sunucu/whitenote-guncelle.sh /usr/local/lib/whitenote/
sudo cp sunucu/whitenote-guncelle.service sunucu/whitenote-guncelle.timer /etc/systemd/system/
sudo systemctl daemon-reload && sudo systemctl enable --now whitenote-guncelle.timer
```

Hizmet dosyası (`whitenote.service`) ya da betiğin kendisi değişirse bunlar kendiliğinden kurulmaz (bilerek:
yönetici yetkisi isteyen değişiklikler elle yapılır); kurulum betiğini bir kez yeniden çalıştırmak yeter.

## Güvence kurulumu (bir kez)

Aşağıdaki gözcü, uyarı, bileşen ve şifreli yedek parçaları tek betikle kurulur. Depodaki `sunucu/` klasörünü Pi'ye
kopyala ve çalıştır (tekrar çalıştırmak güvenlidir; betikler GitHub'dan değil bu kopyadan kurulur):

```bash
sudo bash sunucu/pi-guvence-kur.sh
```

Yaptığı: `age`'i kurar; betikleri `/usr/local/lib/whitenote/`'a, zamanlayıcıları systemd'ye koyar; sunucuya bellek
sınırı (`MemoryMax=768M`: sızıntıda süreç öldürülür, systemd yeniden başlatır) ve cloudflared'e kendiliğinden
güncelleme ekler; kayıtları (`journalctl`) diske yazdırır (Raspberry Pi OS onları yalnız bellekte tutar, yeniden
başlatmada kaybolurdu; en çok 200 MB); yedek şifreleme anahtarını üretir (özel anahtar ev klasörüne düşer: bilgisayarına al, Pi'den sil);
hizmeti yeniden başlatıp gözcüyü, Drive yedeğini ve bileşen denetimini bir kez dener.

## Gözetim ve uyarılar

**Yönetici uyarı e-postaları.** E-posta kuruluysa sunucu saatte bir kendini denetler ve bir sorun başlayınca
e-postası doğrulanmış bütün yöneticilere tek bir e-posta gönderir ("White Note uyarısı: …"); sorun bitince
"düzeldi" e-postası gelir. Süren bir sorun en çok günde bir hatırlatılır (ayrıntısı değişirse hemen). Bakılanlar:

| Uyarı | Ne zaman |
| --- | --- |
| Gece yedeği | yedek alınamadı ya da son yedek 30 saatten eski |
| Drive yedeği | Drive'a gidemedi, bir sorunla gitti (ör. ikinci disk takılı değil) ya da 50 saattir gitmedi |
| Kendiliğinden güncelleme | bir sürüm kurulamadı (duman testi dahil) ya da 2 saattir GitHub'a bakılamadı |
| Disk | veri diskinin %85'inden fazlası dolu |
| Yeniden başlama | sunucu bir saatte 3'ten çok yeniden başladı |
| Sunucu hataları | bir saatte 10 ya da daha çok sunucu hatası |
| Gözcü | gözcü takılan sunucuyu yeniden başlattı |
| Bot / saldırı | bir saatte `WN_UYARI_BOT` (300) ya da daha çok bot / hız / kilit engeli |
| Bileşenler | Node / cloudflared / çekirdek uyarısı (aşağıda) |

Pazartesi 09:00'dan sonra bir de **haftalık özet** gider (girişler, yeni hesaplar, engeller, yedekler, disk,
sürüm). **Yönetim → E-posta → Uyarılar**'da süren sorunlar görünür, uyarılar ve haftalık özet açılıp kapatılır,
deneme uyarısı ve özet hemen gönderilir. Uyarılar **Kayıtlar → Sistem**'de de görünür.

**Gözcü (`whitenote-gozcu.timer`, dakikada bir).** Sunucu süreci ayakta ama takılmışsa systemd bunu anlamaz.
Gözcü `/api/durum`'a 5 saniyelik bir istek atar; art arda 3 kez cevap gelmezse hizmeti yeniden başlatır ve
`/var/lib/whitenote-gozcu/durum.json`'a yazar (sunucu bunu görünce yöneticilere e-posta gönderir). Güncelleme ya
da bileşen kurulumu sürerken bekler. Kayıtlar: `journalctl -t WN-GOZCU`.

**Dış nabız (isteğe bağlı).** Pi'nin tamamen kapandığını (elektrik, internet, kart) Pi'nin kendisi bildiremez.
[healthchecks.io](https://healthchecks.io) (ücretsiz) gibi bir serviste iki kontrol aç: "White Note" (süre 10 dk,
tolerans 5 dk) ve "White Note yedek" (süre 1 gün, tolerans 2 saat). Verdikleri `https://hc-ping.com/…` adreslerini
Pi'ye yaz:

```bash
sudo bash /usr/local/lib/whitenote/whitenote-nabiz-ayarla.sh
```

Gözcü sağlıklıyken ~5 dakikada bir ilk adrese, Drive yedeği bitince ikincisine sinyal gönderir; sinyal kesilince
servis sana e-posta (istersen Telegram / SMS) atar. Hizmet durmuşsa ya da gözcünün yeniden başlatması 15 dakika içinde
işe yaramadıysa hemen `/fail` gönderilir.

## Bileşenler (Node, cloudflared, çekirdek)

Kendiliğinden güncelleme yalnız uygulamayı yeniler. `whitenote-bilesen.timer` her gün 05:30'da gerisine bakar:

- **Node.js:** aynı ana sürümde (22.x) yenisi çıktıysa nodejs.org'dan indirir, SHA-256 özetini doğrular,
  `/usr/local/lib/nodejs/`'a açar, uygulamayı yeni Node ile veritabanının kopyasında duman testinden geçirir, sonra
  geçer; sunucu 30 saniyede cevap vermezse eski Node'a döner. 22 → 24 gibi ana sürüm geçişi kendiliğinden yapılmaz.
  (Node NodeSource'tan apt ile kurulduysa bu adım atlanır; apt günceller.)
- **cloudflared:** Cloudflare deposu gece kendiliğinden güncellenir; paket yenilendiyse tünel yeniden başlatılır.
  Tünel çalışmıyorsa uyarı olur.
- **Çekirdek:** yeni bir çekirdek kurulu ama Pi yeniden başlatılmadıysa uyarı olur (`sudo reboot`, site 1-2 dakika
  kapanır).

Sonuç `/var/lib/whitenote-bilesen/durum.json`'da. Elle: `sudo systemctl start whitenote-bilesen` · yalnız denetim:
`sudo WN_BILESEN_KURMA=1 /usr/local/lib/whitenote/whitenote-bilesen.sh`.

## Yedekler

Her gece 03:30'da `/var/lib/whitenote/yedek/whitenote-YYYY-MM-DD.db` dosyasına yedek alınır. Yedek açılıp
denetlenir (`PRAGMA quick_check`); bozuksa yerine konmaz ve eski yedekler silinmez, `olaylar` komutunda
`yedek-hatasi` görünür. Son 14 günün her biri, son 8 haftanın ve son 12 ayın birer yedeği saklanır: bir şeyin
haftalar sonra fark edilen silinmesi de geri getirilebilir.

### Şifreli dış kopya (Google Drive ve ikinci disk)

Her gece 04:00'te `whitenote-drive-yedek.timer` en yeni yedeği **age** ile şifreleyip Google Drive'daki
`whitenote_yedek_kayit` klasörüne gönderir (`whitenote-GÜN.db.age`) ve Drive'daki kopyanın md5 özetini
denetler. Drive'da son 30 günün ve son 12 ayın birer yedeği kalır. Ayrıca veritabanında olmayan ama siteyi
ayakta tutan dosyalar (Cloudflare tünel kimliği, Drive erişimi, `eposta.json`, systemd birimleri, Pi betikleri,
ağ ayarı …) şifreli tek bir **ayar paketi** olarak `ayar/ayar-GÜN.tar.gz.age`'e gider (son 10). Rclone'un Drive
izni `drive.file`'dır: yalnız kendi oluşturduğu dosyaları görür.

- **Anahtar.** Pi'de yalnız AÇIK anahtar durur (`/etc/whitenote-yedek/age.pub`): Pi ya da Drive hesabı ele geçse
  de yedekler çözülemez. ÖZEL anahtar yalnız sendedir (`pi-guvence-kur.sh` üretir). Bir parola yöneticisinde ve
  kâğıt üzerinde (ya da şifreli bir USB'de) sakla; **kaybolursa şifreli yedekler açılamaz.** Anahtarı değiştirmek
  için `age.pub`'ı silip `pi-guvence-kur.sh`'yi yeniden çalıştır; eski yedekler eski anahtarla açılır.
- Eski şifresiz Drive yedekleri ilk çalışmada şifrelenmiş kopyalarıyla değiştirilir, düz hâlleri Drive'ın çöp
  kutusuna gider (30 günde silinir).
- Sonuç `/var/lib/whitenote-yedek/durum.json`'a yazılır; yedek gitmezse ya da 50 saattir gitmediyse yöneticilere
  uyarı e-postası gider (aşağıda).
- Elle: `sudo systemctl start whitenote-drive-yedek` · kayıtlar: `journalctl -u whitenote-drive-yedek`.

**İkinci disk (USB bellek / disk).** Aynı şifreli dosyalar evde ikinci bir diske de kopyalanabilir (son 60 gün +
20 ayar paketi). Bir kez kurulur:

```bash
lsblk -f                                         # takılan diskin adı, ör. sda1 (YANLIŞ diski seçme: biçimlendirme siler)
sudo mkfs.ext4 -L wn-yedek /dev/sda1             # yalnız yeni / boş disk için
sudo mkdir -p /mnt/wn-yedek
echo 'LABEL=wn-yedek /mnt/wn-yedek ext4 defaults,nofail,x-systemd.device-timeout=10s 0 2' | sudo tee -a /etc/fstab
sudo systemctl daemon-reload && sudo mount /mnt/wn-yedek
echo /mnt/wn-yedek | sudo tee /etc/whitenote-yedek/ikinci-disk
sudo systemctl start whitenote-drive-yedek       # dene: /mnt/wn-yedek/whitenote-yedek altında dosyalar olmalı
```

`nofail` disk takılı değilken Pi'nin açılmasını engellemez. Dosyada yazan disk takılı değilse yedek yine Drive'a
gider ama durum "uyarı" olur ve yöneticilere e-posta gelir.

### Geri yüklemek

Pi'deki gece yedeğinden:

```bash
sudo systemctl stop whitenote
sudo -u whitenote env WN_VERI=/var/lib/whitenote node /opt/whitenote/white_not/sunucu/whitenote-sunucu.js geri-yukle /var/lib/whitenote/yedek/whitenote-2026-11-05.db
sudo systemctl start whitenote
```

Etkinlik geçmişi ve kartların eski sürümleri 180 gün tutulur; gece yedeğiyle birlikte temizlenir.

Geri yüklemeden sonra herkesin uygulaması ekibin verilerini baştan alır. Yedekten sonra yapılan
değişiklikler kaybolur; cihazlarda gönderilmeyi bekleyen değişiklikler ise gönderilir.

Drive'daki şifreli bir yedeği çözmek için (özel anahtarın olduğu bir bilgisayarda ya da Pi'de, `age` kurulu):

```bash
age -d -i ozel-anahtar.txt -o whitenote-2026-11-05.db whitenote-2026-11-05.db.age
```

### Felaket kurtarma (Pi ya da kartı öldü)

Yeni bir Pi, eskisinin yerine `kurtar.sh` ile kurulur. Gereken: Drive'daki (ya da ikinci diskteki) en yeni
`whitenote-GÜN.db.age` ve `ayar/ayar-GÜN.tar.gz.age`, bir de özel anahtar.

1. Raspberry Pi Imager ile **Raspberry Pi OS Lite (64-bit)** yaz; kullanıcı adı eskisiyle aynı olsun (`san`),
   SSH'yi aç. Pi'yi ağa bağla. **Eski Pi'yi kapalı tut** (aynı tüneli kullanırlar).
2. Bilgisayarda Drive'dan iki dosyayı indir, `kurtar.sh`'yi depodan al ve Pi'ye kopyala:
   ```bash
   scp kurtar.sh ozel-anahtar.txt whitenote-GÜN.db.age ayar-GÜN.tar.gz.age san@PI-ADRESI:
   ```
3. Pi'de: `sudo bash kurtar.sh ozel-anahtar.txt whitenote-GÜN.db.age ayar-GÜN.tar.gz.age`
   (eski Pi'nin sabit adresini, Wi-Fi'sını ve adını da geri koymak için sona `--ag` ekle; sonra `sudo reboot`).

Betik paketleri kurar; ayar paketini çözüp Cloudflare tünelini, Drive erişimini, e-posta ayarını, systemd
birimlerini ve Pi betiklerini yerine koyar; Node.js 22'yi (nodejs.org, SHA-256 denetimli) ve uygulamanın GitHub'daki
son sürümünü kurar; veritabanını geri yükler; hizmetleri açar ve siteyi içeriden ve dışarıdan dener. Bitince özel
anahtarı Pi'den siler. Alan adı ve tünel aynı kaldığı için ziyaretçiler bir şey fark etmez; yedekten sonra yazılanlar
kaybolur.

**Bir kez prova et:** betik gerçek bir felakette ilk kez çalışmasın. Yedek bir SD kartla ikinci bir Pi'de (ya da
eski Pi kapalıyken) sona `--tunelsiz` ekleyerek çalıştır: tünel, Drive yedeği, nabız ve kendiliğinden güncelleme
açılmaz, site eski Pi'de kalır; yeni Pi'de `curl http://127.0.0.1:8080/api/durum` cevap veriyorsa prova tamam.
Sonra o kartı sil (Drive erişimini ve tünel kimliğini taşır).

## Güvenlik

**Bağlantı**
- Sunucu yalnız `127.0.0.1`'i dinler; dışarıdan yalnız tünelden ulaşılır. Modemde port açma.
- Değiştiren her istekte uygulamanın özel başlığı ve aynı site kökeni aranır (CSRF).

**Giriş ve oturum**
- Şifreler scrypt ile saklanır. Çok kullanılan şifreler (ör. `galatasaray`, `qwertyuiop`), tekrar eden
  kalıplar, kısa rakam dizileri ve kullanıcı adını içeren şifreler kabul edilmez.
- Oturum çerezi `HttpOnly`, `Secure` ve `SameSite=Strict`'tir; JavaScript göremez. `https` adreste adı
  `__Host-wn_oturum` olur: yalnız bu site, güvenli bağlantıyla yazabilir (alt alan adları dokunamaz).
- Oturum kullanıldıkça 30 gün uzar (çerez de yenilenir), ama açıldığı günden en fazla 180 gün geçerlidir.
- Giriş formuna gelen çok uzun ad / şifreler kırpılır; güvenlik günlüğü dışarıdan şişirilemez, kontrol
  karakterleri atılır (`olaylar` çıktısı uçbirimi bozamaz).
- Şifre değişince, çıkış yapınca ya da biri ekipten çıkarılınca o kişinin açık canlı bağlantısı hemen kesilir.
- Sohbet alanlarının sesli kanallarında ses sunucudan geçmez (tarayıcıdan tarayıcıya, WebRTC). Sunucu yalnız
  kanaldakilerin listesini tutar ve bağlantı teklifini / cevabını yalnız hedef sekmeye iletir. Bir sekme ancak kendi
  açık canlı bağlantısı adına kanala girer ya da sinyal gönderir; canlı bağlantısı kapanınca kanaldan çıkar. Kanal en
  fazla 6 kişi, bir sinyal en fazla 30 KB. Ekiplerin ayrı bir sesli odası yoktur.
- Art arda yanlış şifre ya da kod girilirse 15 dakika beklenir. İki adımlı doğrulamada aynı kod iki kez
  kullanılamaz.

**Hesap ve ekip**
- Bir ekibe ancak ekibin sahibinin ya da yöneticisinin verdiği davet koduyla katılınır. Kodun kendisi
  saklanmaz, yalnız özeti tutulur; açık davetler iptal edilebilir. Davetsiz hesap açma (aşağıda) yalnız hesap
  açar, hiçbir ekibe sokmaz; e-posta doğrulaması ister ve yönetici kapatabilir.
- Okur rolündeki kişinin yazma istekleri sunucuda reddedilir.
- Her ekibin bir depolama sınırı vardır; bir hesap ele geçse bile diski dolduramaz.

**Sayfa ve veri**
- Sayfa sıkı bir İçerik Güvenlik Politikası (CSP) ile sunulur: yalnız uygulamanın kendi betikleri çalışır.
  Firebase adreslerine izin verilmez (ekip bu sunucuda).
- `sunucu/` klasörü, gizli dosyalar ve veritabanı internete sunulmaz.
- Veri klasörü yalnız `whitenote` kullanıcısına açıktır; servis sistemin geri kalanını salt okunur görür.
- Uygulama, ekip sunucuya ulaşılamazken de açılabilsin diye cihazda bir kopya tutar (IndexedDB). Bu kopya
  çıkış yapınca, ekipten ayrılınca ya da çıkarılınca silinir.

**Verimlilik**
- Sayfa, betik ve stil dosyaları bir kez brotli ve gzip ile sıkıştırılıp bellekte tutulur (sayfa 1,6 MB → 0,36 MB);
  16 KB'tan büyük API cevapları da sıkıştırılır. Sıkıştırma iş parçacığında yapılır, sunucu beklemez.
- ETag'ler Cloudflare'in zayıflattığı biçimde (`W/"..."`) de tanınır: değişmeyen dosya için yalnız `304` gider.

**Pi**
- Pi'ye SSH ile yalnız anahtarla gir (`PasswordAuthentication no`).
