-- White Note örnek veritabanı: E-ticaret
-- Tablolar: kategori, urun, musteri, siparis, siparis_kalemi
-- Müşteriler ve siparişler kurmacadır; fiyatlar TL, KDV dahil. Eylülde fiyatlar yaklaşık %8 arttı.
-- SQLite içindir. White Note'ta: Şema → Dosya → Örnek veritabanı aç.
-- Bölümler: tablolar; "-- @veri" altında örnek satırlar; "-- @sorgular" altında denenecek sorgular.

-- Ürün kategorileri. ust_kategori_id doluysa alt kategoridir (tablo kendine bağlı).
CREATE TABLE kategori (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ad TEXT NOT NULL UNIQUE,
  ust_kategori_id INTEGER REFERENCES kategori (id)
);

-- Satılan ürünler. fiyat = bugünkü satış fiyatı (TL).
CREATE TABLE urun (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ad TEXT NOT NULL,
  kategori_id INTEGER NOT NULL REFERENCES kategori (id),
  fiyat DECIMAL(10,2) NOT NULL CHECK (fiyat > 0),
  stok INTEGER NOT NULL DEFAULT 0 CHECK (stok >= 0),
  eklenme_tarihi TEXT NOT NULL
);

-- Müşteriler (kurmaca).
CREATE TABLE musteri (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ad TEXT NOT NULL,
  soyad TEXT NOT NULL,
  eposta TEXT NOT NULL UNIQUE,
  il TEXT NOT NULL,
  kayit_tarihi TEXT NOT NULL
);

-- Siparişler. 1000 TL altındaki siparişlerden 49,90 TL kargo ücreti alınır.
CREATE TABLE siparis (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  musteri_id INTEGER NOT NULL REFERENCES musteri (id),
  tarih TEXT NOT NULL,
  durum TEXT NOT NULL DEFAULT 'hazırlanıyor' CHECK (durum IN ('hazırlanıyor', 'kargoda', 'teslim edildi', 'iptal')),
  kargo_ucreti DECIMAL(10,2) NOT NULL DEFAULT 0
);

-- Siparişteki ürünler. birim_fiyat = sipariş anındaki fiyat (ürünün fiyatı sonradan değişebilir).
CREATE TABLE siparis_kalemi (
  siparis_id INTEGER NOT NULL REFERENCES siparis (id) ON DELETE CASCADE,
  urun_id INTEGER NOT NULL REFERENCES urun (id),
  adet INTEGER NOT NULL CHECK (adet > 0),
  birim_fiyat DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (siparis_id, urun_id)
);

CREATE INDEX ix_siparis_musteri ON siparis (musteri_id);
CREATE INDEX ix_siparis_tarih ON siparis (tarih);

CREATE VIEW siparis_ozeti AS
SELECT s.id, s.tarih, m.ad || ' ' || m.soyad AS musteri, m.il, s.durum,
       ROUND(SUM(k.adet * k.birim_fiyat), 2) AS urun_tutari, s.kargo_ucreti,
       ROUND(SUM(k.adet * k.birim_fiyat) + s.kargo_ucreti, 2) AS toplam
FROM siparis s
JOIN musteri m ON m.id = s.musteri_id
JOIN siparis_kalemi k ON k.siparis_id = s.id
GROUP BY s.id;

-- @veri
INSERT INTO kategori (id, ad, ust_kategori_id) VALUES
  (1, 'Elektronik', NULL),
  (2, 'Telefon ve Aksesuar', 1),
  (3, 'Bilgisayar', 1),
  (4, 'Ses ve Görüntü', 1),
  (5, 'Ev ve Yaşam', NULL),
  (6, 'Mutfak', 5),
  (7, 'Ev Tekstili', 5),
  (8, 'Aydınlatma ve Dekorasyon', 5),
  (9, 'Spor ve Outdoor', NULL),
  (10, 'Fitness', 9),
  (11, 'Kamp', 9),
  (12, 'Kitap', NULL),
  (13, 'Oyuncak', NULL);

INSERT INTO urun (id, ad, kategori_id, fiyat, stok, eklenme_tarihi) VALUES
  (1, 'Telefon Kılıfı', 2, 249.90, 43, '2026-01-19'),
  (2, 'Ekran Koruyucu Cam', 2, 149.90, 82, '2026-01-11'),
  (3, 'Powerbank 20000 mAh', 2, 899, 120, '2025-07-05'),
  (4, 'USB-C Şarj Aleti 65 W', 2, 749.90, 146, '2025-09-14'),
  (5, 'Araç Telefon Tutucu', 2, 329.90, 0, '2025-03-09'),
  (6, 'Dizüstü Bilgisayar 15,6"', 3, 32999, 145, '2026-01-04'),
  (7, 'Kablosuz Mouse', 3, 449.90, 120, '2025-02-25'),
  (8, 'Mekanik Klavye', 3, 1899, 87, '2025-08-05'),
  (9, '27" Monitör', 3, 8499, 34, '2026-05-12'),
  (10, 'Dizüstü Soğutucu', 3, 599.90, 85, '2025-01-27'),
  (11, 'USB Bellek 128 GB', 3, 379.90, 42, '2026-03-07'),
  (12, 'Kablosuz Kulak İçi Kulaklık', 4, 1299.90, 23, '2025-07-18'),
  (13, 'Kulak Üstü Kulaklık', 4, 2499, 150, '2025-04-21'),
  (14, 'Bluetooth Hoparlör', 4, 1599, 3, '2026-04-12'),
  (15, 'Akıllı Saat', 4, 3999, 91, '2025-06-01'),
  (16, 'Çaydanlık Takımı', 6, 1149, 102, '2025-10-03'),
  (17, 'Döküm Tava 28 cm', 6, 899.90, 38, '2025-08-25'),
  (18, 'Filtre Kahve Makinesi', 6, 2299, 158, '2025-09-09'),
  (19, 'El Blenderı', 6, 1199, 83, '2026-04-10'),
  (20, 'Yemek Takımı 24 Parça', 6, 2799, 132, '2025-01-31'),
  (21, 'Türk Kahvesi Makinesi', 6, 1699, 147, '2026-02-18'),
  (22, 'Nevresim Takımı Çift Kişilik', 7, 1499, 25, '2026-02-08'),
  (23, 'Pamuklu Havlu Seti', 7, 699.90, 1, '2025-08-30'),
  (24, 'Polar Battaniye', 7, 549.90, 99, '2026-01-02'),
  (25, 'Masa Lambası', 8, 649.90, 85, '2025-01-30'),
  (26, 'Duvar Saati', 8, 399.90, 13, '2025-04-17'),
  (27, 'Halı 160x230', 8, 2999, 46, '2025-06-22'),
  (28, 'Saksı Seti 3''lü', 8, 299.90, 96, '2026-02-25'),
  (29, 'Yoga Matı', 10, 449.90, 18, '2026-03-23'),
  (30, 'Dambıl Seti 10 kg', 10, 1199, 143, '2025-07-13'),
  (31, 'Direnç Bandı Seti', 10, 299.90, 102, '2026-05-13'),
  (32, 'Atlama İpi', 10, 149.90, 6, '2025-09-03'),
  (33, 'Kamp Çadırı 3 Kişilik', 11, 3499, 38, '2026-02-18'),
  (34, 'Uyku Tulumu', 11, 1799, 152, '2025-12-28'),
  (35, 'Termos 1 L', 11, 799.90, 92, '2025-01-20'),
  (36, 'Sırt Çantası 40 L', 11, 1399, 46, '2025-09-02'),
  (37, 'Kamp Sandalyesi', 11, 699, 63, '2025-08-03'),
  (38, 'Kürk Mantolu Madonna', 12, 120, 61, '2025-01-21'),
  (39, 'Küçük Prens', 12, 95, 104, '2025-03-21'),
  (40, '1984', 12, 145, 137, '2025-06-11'),
  (41, 'Suç ve Ceza', 12, 210, 4, '2025-09-07'),
  (42, 'Saatleri Ayarlama Enstitüsü', 12, 185, 54, '2025-12-01');

INSERT INTO musteri (id, ad, soyad, eposta, il, kayit_tarihi) VALUES
  (1, 'Efe', 'Duman', 'efe.duman@ornek.test', 'Bursa', '2026-07-31'),
  (2, 'Erkan', 'Karaca', 'erkan.karaca@ornek.test', 'Trabzon', '2025-10-01'),
  (3, 'Tuana', 'Özdemir', 'tuana.ozdemir@ornek.test', 'Ankara', '2024-11-27'),
  (4, 'Pınar', 'Uysal', 'pinar.uysal@ornek.test', 'İstanbul', '2024-02-14'),
  (5, 'İrem', 'Koç', 'irem.koc@ornek.test', 'İzmir', '2024-12-09'),
  (6, 'Ece', 'Korkmaz', 'ece.korkmaz@ornek.test', 'İstanbul', '2025-12-10'),
  (7, 'Can', 'Özkan', 'can.ozkan@ornek.test', 'Erzurum', '2026-03-06'),
  (8, 'Yasin', 'Gündoğdu', 'yasin.gundogdu@ornek.test', 'Kayseri', '2024-08-11'),
  (9, 'Gül', 'Güler', 'gul.guler@ornek.test', 'Ankara', '2025-02-02'),
  (10, 'Elif', 'Duman', 'elif.duman@ornek.test', 'Gaziantep', '2025-02-25'),
  (11, 'Yusuf', 'Yavuz', 'yusuf.yavuz@ornek.test', 'Samsun', '2025-10-21'),
  (12, 'Nur', 'Aydın', 'nur.aydin@ornek.test', 'Bursa', '2024-01-07'),
  (13, 'Koray', 'Yıldırım', 'koray.yildirim@ornek.test', 'Ankara', '2024-06-13'),
  (14, 'Murat', 'Akın', 'murat.akin@ornek.test', 'Ankara', '2024-01-20'),
  (15, 'Selim', 'Güler', 'selim.guler@ornek.test', 'Sakarya', '2025-09-28'),
  (16, 'Yasemin', 'Güneş', 'yasemin.gunes@ornek.test', 'İstanbul', '2024-09-13'),
  (17, 'İbrahim', 'Yıldırım', 'ibrahim.yildirim@ornek.test', 'Adana', '2026-07-19'),
  (18, 'Eylül', 'Uçar', 'eylul.ucar@ornek.test', 'Samsun', '2025-11-24'),
  (19, 'Selim', 'Şimşek', 'selim.simsek@ornek.test', 'Bursa', '2025-04-04'),
  (20, 'Sinan', 'Duman', 'sinan.duman@ornek.test', 'Trabzon', '2026-02-06'),
  (21, 'Kemal', 'Erol', 'kemal.erol@ornek.test', 'İstanbul', '2024-02-12'),
  (22, 'İlker', 'Yavuz', 'ilker.yavuz@ornek.test', 'Eskişehir', '2024-11-12'),
  (23, 'Gamze', 'Arslan', 'gamze.arslan@ornek.test', 'İzmir', '2026-03-17'),
  (24, 'Derya', 'Yıldırım', 'derya.yildirim@ornek.test', 'Eskişehir', '2025-10-21'),
  (25, 'Ozan', 'Turan', 'ozan.turan@ornek.test', 'Antalya', '2025-11-19'),
  (26, 'İlker', 'Güler', 'ilker.guler@ornek.test', 'Adana', '2026-06-25'),
  (27, 'Selin', 'Kılıç', 'selin.kilic@ornek.test', 'İstanbul', '2025-05-31'),
  (28, 'Mert', 'Kara', 'mert.kara@ornek.test', 'İstanbul', '2025-10-23'),
  (29, 'Selim', 'Tunç', 'selim.tunc@ornek.test', 'İstanbul', '2025-05-15'),
  (30, 'Deniz', 'Sezer', 'deniz.sezer@ornek.test', 'Bursa', '2024-02-15'),
  (31, 'Emine', 'Şimşek', 'emine.simsek@ornek.test', 'İstanbul', '2024-08-22'),
  (32, 'Leyla', 'Çelik', 'leyla.celik@ornek.test', 'İstanbul', '2024-02-01'),
  (33, 'Meltem', 'Altun', 'meltem.altun@ornek.test', 'İzmir', '2024-06-20'),
  (34, 'Gül', 'Bulut', 'gul.bulut@ornek.test', 'Konya', '2025-09-14'),
  (35, 'Zafer', 'Ünal', 'zafer.unal@ornek.test', 'Mersin', '2024-05-03'),
  (36, 'Esra', 'Duman', 'esra.duman@ornek.test', 'Eskişehir', '2025-08-02'),
  (37, 'Zehra', 'Duman', 'zehra.duman@ornek.test', 'Sakarya', '2025-02-23'),
  (38, 'Yiğit', 'Güneş', 'yigit.gunes@ornek.test', 'Bursa', '2025-06-14'),
  (39, 'Serkan', 'Özkan', 'serkan.ozkan@ornek.test', 'İstanbul', '2025-08-02'),
  (40, 'Esra', 'Çetin', 'esra.cetin@ornek.test', 'Ankara', '2026-03-10'),
  (41, 'Duygu', 'Tunç', 'duygu.tunc@ornek.test', 'İstanbul', '2024-07-28'),
  (42, 'Umut', 'Demir', 'umut.demir@ornek.test', 'İstanbul', '2025-02-27'),
  (43, 'Sertaç', 'Akın', 'sertac.akin@ornek.test', 'Eskişehir', '2024-09-13'),
  (44, 'Kübra', 'Aslan', 'kubra.aslan@ornek.test', 'İstanbul', '2024-11-30'),
  (45, 'Hande', 'Coşkun', 'hande.coskun@ornek.test', 'Denizli', '2025-10-31');

INSERT INTO siparis (id, musteri_id, tarih, durum, kargo_ucreti) VALUES
  (1, 45, '2026-06-06 18:47', 'teslim edildi', 49.90),
  (2, 4, '2026-06-06 11:57', 'teslim edildi', 0),
  (3, 7, '2026-06-07 11:47', 'teslim edildi', 49.90),
  (4, 11, '2026-06-08 20:20', 'teslim edildi', 0),
  (5, 39, '2026-06-09 21:21', 'iptal', 49.90),
  (6, 21, '2026-06-12 12:00', 'teslim edildi', 49.90),
  (7, 44, '2026-06-12 14:42', 'teslim edildi', 0),
  (8, 28, '2026-06-14 14:49', 'teslim edildi', 0),
  (9, 20, '2026-06-14 10:33', 'teslim edildi', 49.90),
  (10, 35, '2026-06-15 13:52', 'iptal', 49.90),
  (11, 16, '2026-06-19 17:14', 'teslim edildi', 49.90),
  (12, 39, '2026-06-19 10:12', 'teslim edildi', 0),
  (13, 45, '2026-06-20 21:33', 'teslim edildi', 0),
  (14, 20, '2026-06-21 18:43', 'teslim edildi', 0),
  (15, 28, '2026-06-22 11:02', 'teslim edildi', 0),
  (16, 7, '2026-06-23 19:06', 'teslim edildi', 49.90),
  (17, 36, '2026-06-23 19:52', 'iptal', 0),
  (18, 36, '2026-06-25 21:29', 'teslim edildi', 49.90),
  (19, 44, '2026-06-28 08:48', 'teslim edildi', 49.90),
  (20, 26, '2026-06-29 23:35', 'teslim edildi', 0),
  (21, 28, '2026-06-30 18:16', 'teslim edildi', 0),
  (22, 20, '2026-07-05 18:06', 'teslim edildi', 0),
  (23, 24, '2026-07-05 22:14', 'teslim edildi', 49.90),
  (24, 2, '2026-07-07 16:14', 'teslim edildi', 0),
  (25, 34, '2026-07-13 12:27', 'teslim edildi', 49.90),
  (26, 36, '2026-07-15 12:53', 'iptal', 0),
  (27, 40, '2026-07-17 17:38', 'teslim edildi', 49.90),
  (28, 12, '2026-07-18 18:13', 'teslim edildi', 49.90),
  (29, 36, '2026-07-22 07:05', 'teslim edildi', 0),
  (30, 12, '2026-07-23 14:49', 'teslim edildi', 49.90),
  (31, 30, '2026-07-26 09:58', 'teslim edildi', 0),
  (32, 16, '2026-07-29 20:07', 'teslim edildi', 0),
  (33, 44, '2026-08-01 21:16', 'teslim edildi', 0),
  (34, 28, '2026-08-06 10:11', 'teslim edildi', 49.90),
  (35, 37, '2026-08-09 16:33', 'teslim edildi', 0),
  (36, 28, '2026-08-10 16:00', 'teslim edildi', 49.90),
  (37, 20, '2026-08-11 11:33', 'teslim edildi', 49.90),
  (38, 16, '2026-08-13 10:07', 'teslim edildi', 0),
  (39, 2, '2026-08-13 13:59', 'teslim edildi', 0),
  (40, 12, '2026-08-14 15:51', 'teslim edildi', 0),
  (41, 33, '2026-08-16 07:22', 'teslim edildi', 49.90),
  (42, 19, '2026-08-16 09:48', 'teslim edildi', 0),
  (43, 32, '2026-08-16 22:05', 'teslim edildi', 0),
  (44, 28, '2026-08-17 18:02', 'teslim edildi', 0),
  (45, 44, '2026-08-18 16:06', 'teslim edildi', 0),
  (46, 12, '2026-08-19 08:36', 'teslim edildi', 49.90),
  (47, 14, '2026-08-22 15:55', 'iptal', 0),
  (48, 17, '2026-08-26 13:34', 'teslim edildi', 0),
  (49, 15, '2026-08-28 19:51', 'teslim edildi', 49.90),
  (50, 12, '2026-08-28 13:06', 'teslim edildi', 0),
  (51, 21, '2026-08-28 07:57', 'teslim edildi', 0),
  (52, 26, '2026-09-01 16:00', 'teslim edildi', 0),
  (53, 29, '2026-09-02 16:54', 'teslim edildi', 49.90),
  (54, 6, '2026-09-04 07:06', 'teslim edildi', 49.90),
  (55, 4, '2026-09-06 20:52', 'teslim edildi', 0),
  (56, 8, '2026-09-07 09:51', 'teslim edildi', 49.90),
  (57, 39, '2026-09-08 07:27', 'teslim edildi', 49.90),
  (58, 25, '2026-09-12 10:29', 'teslim edildi', 49.90),
  (59, 12, '2026-09-13 11:29', 'teslim edildi', 49.90),
  (60, 17, '2026-09-14 10:03', 'teslim edildi', 49.90),
  (61, 2, '2026-09-15 13:50', 'teslim edildi', 0),
  (62, 12, '2026-09-16 19:45', 'teslim edildi', 49.90),
  (63, 33, '2026-09-17 08:00', 'teslim edildi', 49.90),
  (64, 40, '2026-09-17 08:52', 'teslim edildi', 0),
  (65, 7, '2026-09-19 12:27', 'teslim edildi', 0),
  (66, 40, '2026-09-20 10:46', 'teslim edildi', 49.90),
  (67, 4, '2026-09-20 14:09', 'teslim edildi', 0),
  (68, 15, '2026-09-22 12:02', 'teslim edildi', 49.90),
  (69, 37, '2026-09-24 19:35', 'teslim edildi', 0),
  (70, 4, '2026-09-29 12:44', 'teslim edildi', 49.90),
  (71, 4, '2026-10-02 22:17', 'teslim edildi', 0),
  (72, 17, '2026-10-03 11:10', 'teslim edildi', 0),
  (73, 37, '2026-10-04 07:38', 'teslim edildi', 49.90),
  (74, 36, '2026-10-08 16:16', 'teslim edildi', 49.90),
  (75, 28, '2026-10-08 08:27', 'teslim edildi', 0),
  (76, 40, '2026-10-09 07:56', 'teslim edildi', 0),
  (77, 7, '2026-10-23 14:32', 'iptal', 49.90),
  (78, 44, '2026-10-25 16:48', 'teslim edildi', 0),
  (79, 44, '2026-11-02 16:25', 'teslim edildi', 49.90),
  (80, 20, '2026-11-03 15:18', 'teslim edildi', 49.90),
  (81, 44, '2026-11-05 07:52', 'teslim edildi', 0),
  (82, 37, '2026-11-06 10:04', 'teslim edildi', 0),
  (83, 12, '2026-11-08 16:37', 'teslim edildi', 0),
  (84, 8, '2026-11-12 09:38', 'teslim edildi', 0),
  (85, 1, '2026-11-13 10:07', 'teslim edildi', 0),
  (86, 6, '2026-11-14 19:16', 'teslim edildi', 0),
  (87, 14, '2026-11-15 17:47', 'teslim edildi', 0),
  (88, 32, '2026-11-20 12:46', 'teslim edildi', 0),
  (89, 4, '2026-11-20 14:00', 'teslim edildi', 49.90),
  (90, 26, '2026-11-21 16:22', 'teslim edildi', 49.90),
  (91, 20, '2026-11-21 09:13', 'teslim edildi', 0),
  (92, 20, '2026-11-22 12:12', 'teslim edildi', 0),
  (93, 40, '2026-11-23 12:09', 'teslim edildi', 0),
  (94, 36, '2026-11-24 12:52', 'iptal', 0),
  (95, 16, '2026-11-24 07:02', 'teslim edildi', 49.90),
  (96, 4, '2026-11-24 19:55', 'teslim edildi', 49.90),
  (97, 40, '2026-11-26 08:59', 'kargoda', 0),
  (98, 44, '2026-11-26 14:56', 'teslim edildi', 0),
  (99, 29, '2026-11-26 21:26', 'teslim edildi', 0),
  (100, 7, '2026-11-27 11:22', 'kargoda', 49.90),
  (101, 12, '2026-11-27 14:34', 'teslim edildi', 0),
  (102, 12, '2026-11-27 22:32', 'teslim edildi', 0),
  (103, 36, '2026-11-28 17:37', 'teslim edildi', 0),
  (104, 32, '2026-11-28 07:10', 'teslim edildi', 49.90),
  (105, 44, '2026-11-28 09:34', 'teslim edildi', 49.90),
  (106, 45, '2026-11-29 15:40', 'teslim edildi', 49.90),
  (107, 27, '2026-11-29 16:29', 'teslim edildi', 49.90),
  (108, 36, '2026-11-30 21:54', 'kargoda', 0),
  (109, 36, '2026-11-30 19:45', 'kargoda', 0);

INSERT INTO siparis_kalemi (siparis_id, urun_id, adet, birim_fiyat) VALUES
  (1, 7, 1, 409.90),
  (2, 6, 1, 30359.90),
  (3, 38, 1, 109.90),
  (4, 3, 1, 829.90),
  (4, 11, 1, 349.90),
  (5, 28, 1, 279.90),
  (6, 7, 1, 409.90),
  (6, 24, 1, 509.90),
  (7, 20, 1, 2579.90),
  (8, 35, 1, 739.90),
  (8, 12, 1, 1199.90),
  (9, 38, 1, 109.90),
  (10, 32, 3, 139.90),
  (11, 32, 1, 139.90),
  (12, 35, 1, 739.90),
  (12, 1, 1, 229.90),
  (12, 10, 1, 549.90),
  (13, 3, 1, 829.90),
  (13, 34, 1, 1659.90),
  (14, 34, 1, 1659.90),
  (15, 23, 1, 639.90),
  (15, 4, 1, 689.90),
  (16, 31, 2, 279.90),
  (17, 40, 1, 129.90),
  (17, 14, 1, 1469.90),
  (18, 4, 1, 689.90),
  (19, 25, 1, 599.90),
  (20, 39, 1, 89.90),
  (20, 14, 1, 1469.90),
  (21, 7, 1, 409.90),
  (21, 25, 1, 599.90),
  (22, 34, 1, 1659.90),
  (23, 32, 1, 139.90),
  (24, 4, 1, 689.90),
  (24, 11, 1, 349.90),
  (25, 4, 1, 689.90),
  (26, 25, 1, 599.90),
  (26, 33, 1, 3219.90),
  (27, 2, 1, 139.90),
  (28, 38, 1, 109.90),
  (29, 21, 1, 1559.90),
  (29, 2, 1, 139.90),
  (29, 17, 1, 829.90),
  (30, 2, 1, 139.90),
  (30, 42, 2, 169.90),
  (31, 11, 2, 349.90),
  (31, 37, 1, 639.90),
  (32, 28, 2, 279.90),
  (32, 1, 2, 229.90),
  (33, 4, 1, 689.90),
  (33, 37, 1, 639.90),
  (33, 1, 1, 229.90),
  (34, 11, 1, 349.90),
  (34, 29, 1, 409.90),
  (35, 9, 1, 7819.90),
  (36, 35, 1, 739.90),
  (37, 3, 1, 829.90),
  (38, 30, 1, 1099.90),
  (39, 30, 1, 1099.90),
  (40, 22, 1, 1379.90),
  (41, 35, 1, 739.90),
  (42, 8, 1, 1749.90),
  (42, 38, 3, 109.90),
  (43, 12, 1, 1199.90),
  (44, 2, 1, 139.90),
  (44, 36, 1, 1289.90),
  (45, 22, 1, 1379.90),
  (46, 1, 3, 229.90),
  (47, 7, 1, 409.90),
  (47, 16, 1, 1059.90),
  (47, 25, 1, 599.90),
  (48, 3, 1, 829.90),
  (48, 1, 1, 229.90),
  (49, 29, 1, 409.90),
  (50, 12, 1, 1199.90),
  (51, 38, 1, 109.90),
  (51, 23, 1, 639.90),
  (51, 17, 1, 829.90),
  (52, 33, 1, 3499),
  (53, 40, 2, 145),
  (54, 38, 1, 120),
  (55, 16, 1, 1149),
  (55, 25, 1, 649.90),
  (56, 35, 1, 799.90),
  (56, 39, 2, 95),
  (57, 23, 1, 699.90),
  (58, 35, 1, 799.90),
  (59, 37, 1, 699),
  (60, 28, 1, 299.90),
  (61, 16, 1, 1149),
  (61, 11, 2, 379.90),
  (61, 10, 1, 599.90),
  (61, 1, 1, 249.90),
  (62, 2, 1, 149.90),
  (63, 40, 1, 145),
  (64, 14, 1, 1599),
  (64, 25, 1, 649.90),
  (65, 18, 1, 2299),
  (65, 39, 1, 95),
  (65, 4, 1, 749.90),
  (65, 14, 1, 1599),
  (66, 1, 1, 249.90),
  (67, 18, 1, 2299),
  (68, 38, 1, 120),
  (69, 8, 1, 1899),
  (69, 24, 1, 549.90),
  (69, 31, 1, 299.90),
  (70, 38, 1, 120),
  (71, 35, 1, 799.90),
  (71, 16, 1, 1149),
  (72, 17, 1, 899.90),
  (72, 12, 1, 1299.90),
  (73, 23, 1, 699.90),
  (74, 4, 1, 749.90),
  (75, 30, 1, 1199),
  (76, 38, 2, 120),
  (76, 17, 1, 899.90),
  (76, 35, 1, 799.90),
  (77, 38, 1, 120),
  (78, 8, 1, 1899),
  (78, 5, 1, 329.90),
  (79, 41, 1, 210),
  (80, 24, 1, 549.90),
  (81, 24, 1, 549.90),
  (81, 29, 1, 449.90),
  (81, 2, 2, 149.90),
  (82, 8, 1, 1899),
  (82, 7, 1, 449.90),
  (83, 12, 1, 1299.90),
  (83, 8, 1, 1899),
  (83, 1, 2, 249.90),
  (84, 16, 1, 1149),
  (84, 41, 1, 210),
  (84, 9, 1, 8499),
  (85, 9, 1, 8499),
  (86, 4, 1, 749.90),
  (86, 24, 1, 549.90),
  (86, 15, 1, 3999),
  (87, 42, 1, 185),
  (87, 38, 1, 120),
  (87, 18, 1, 2299),
  (87, 25, 1, 649.90),
  (88, 4, 1, 749.90),
  (88, 23, 1, 699.90),
  (89, 38, 2, 120),
  (89, 2, 2, 149.90),
  (90, 2, 1, 149.90),
  (91, 35, 1, 799.90),
  (91, 11, 3, 379.90),
  (92, 16, 1, 1149);
INSERT INTO siparis_kalemi (siparis_id, urun_id, adet, birim_fiyat) VALUES
  (93, 31, 1, 299.90),
  (93, 24, 1, 549.90),
  (93, 13, 1, 2499),
  (94, 30, 1, 1199),
  (94, 15, 1, 3999),
  (95, 1, 3, 249.90),
  (96, 31, 1, 299.90),
  (96, 32, 1, 149.90),
  (97, 7, 1, 449.90),
  (97, 13, 1, 2499),
  (98, 13, 1, 2499),
  (99, 12, 1, 1299.90),
  (100, 2, 1, 149.90),
  (100, 38, 2, 120),
  (101, 12, 1, 1299.90),
  (102, 34, 1, 1799),
  (102, 18, 1, 2299),
  (103, 4, 1, 749.90),
  (103, 36, 1, 1399),
  (103, 11, 1, 379.90),
  (103, 22, 1, 1499),
  (104, 2, 1, 149.90),
  (105, 38, 2, 120),
  (105, 10, 1, 599.90),
  (106, 40, 1, 145),
  (106, 29, 1, 449.90),
  (107, 42, 1, 185),
  (107, 1, 1, 249.90),
  (108, 19, 1, 1199),
  (108, 42, 3, 185),
  (108, 41, 1, 210),
  (109, 3, 1, 899),
  (109, 40, 1, 145);

-- @sorgular
-- @sorgu Aylık ciro (iptaller hariç)
SELECT strftime('%Y-%m', tarih) AS ay, COUNT(*) AS siparis, ROUND(SUM(toplam), 2) AS ciro
FROM siparis_ozeti
WHERE durum <> 'iptal'
GROUP BY ay
ORDER BY ay;

-- @sorgu En çok satan 10 ürün
SELECT u.ad, SUM(k.adet) AS satilan, ROUND(SUM(k.adet * k.birim_fiyat), 2) AS tutar
FROM siparis_kalemi k
JOIN urun u ON u.id = k.urun_id
JOIN siparis s ON s.id = k.siparis_id
WHERE s.durum <> 'iptal'
GROUP BY u.id
ORDER BY satilan DESC
LIMIT 10;

-- @sorgu Hiç sipariş vermemiş müşteriler
SELECT m.ad, m.soyad, m.eposta, m.kayit_tarihi
FROM musteri m
WHERE NOT EXISTS (SELECT 1 FROM siparis s WHERE s.musteri_id = m.id);

-- @sorgu Kategori ağacı (WITH RECURSIVE)
WITH RECURSIVE agac (id, ad, seviye, yol) AS (
  SELECT id, ad, 0, ad FROM kategori WHERE ust_kategori_id IS NULL
  UNION ALL
  SELECT k.id, k.ad, a.seviye + 1, a.yol || ' > ' || k.ad
  FROM kategori k JOIN agac a ON k.ust_kategori_id = a.id
)
SELECT substr('        ', 1, seviye * 4) || ad AS kategori, yol
FROM agac
ORDER BY yol;

-- @sorgu Ana kategorilere göre satış
SELECT COALESCE(ust.ad, c.ad) AS ana_kategori, SUM(k.adet) AS adet, ROUND(SUM(k.adet * k.birim_fiyat), 2) AS tutar
FROM siparis_kalemi k
JOIN siparis s ON s.id = k.siparis_id AND s.durum <> 'iptal'
JOIN urun u ON u.id = k.urun_id
JOIN kategori c ON c.id = u.kategori_id
LEFT JOIN kategori ust ON ust.id = c.ust_kategori_id
GROUP BY ana_kategori
ORDER BY tutar DESC;

-- @sorgu Stoku azalan ürünler
SELECT id, ad, stok FROM urun WHERE stok < 10 ORDER BY stok;

-- @sorgu En çok harcayan 5 müşteri
SELECT musteri, il, COUNT(*) AS siparis, ROUND(SUM(toplam), 2) AS harcama
FROM siparis_ozeti
WHERE durum <> 'iptal'
GROUP BY musteri
ORDER BY harcama DESC
LIMIT 5;

-- @sorgu Fiyatı değişen ürünler (eski ve yeni fiyat)
SELECT u.ad, MIN(k.birim_fiyat) AS eski_fiyat, u.fiyat AS bugunku_fiyat
FROM siparis_kalemi k
JOIN urun u ON u.id = k.urun_id
GROUP BY u.id
HAVING MIN(k.birim_fiyat) < u.fiyat
ORDER BY u.ad;
