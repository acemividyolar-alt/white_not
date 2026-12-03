-- White Note örnek veritabanı: Kütüphane
-- Tablolar: yazar, kategori, kitap, uye, odunc
-- Üyeler ve ödünç kayıtları kurmacadır. Yazarlar ve kitaplar gerçektir; sayfa sayıları baskıya göre değişir.
-- SQLite içindir. White Note'ta: Şema → Dosya → Örnek veritabanı aç.
-- Bölümler: tablolar; "-- @veri" altında örnek satırlar; "-- @sorgular" altında denenecek sorgular.

-- Kitapların yazarları. ulke = yazarın ülkesi.
CREATE TABLE yazar (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ad TEXT NOT NULL,
  soyad TEXT NOT NULL,
  dogum_yili INTEGER,
  ulke TEXT NOT NULL DEFAULT 'Türkiye'
);

-- Kitap türleri (roman, öykü, şiir…).
CREATE TABLE kategori (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ad TEXT NOT NULL UNIQUE
);

-- Kütüphanedeki kitaplar. demirbas_no = kütüphanenin kitaba verdiği numara, adet = rafta kaç kopyası olduğu.
CREATE TABLE kitap (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  demirbas_no TEXT NOT NULL UNIQUE,
  baslik TEXT NOT NULL,
  yazar_id INTEGER NOT NULL REFERENCES yazar (id),
  kategori_id INTEGER NOT NULL REFERENCES kategori (id),
  yayin_yili INTEGER,
  sayfa INTEGER CHECK (sayfa > 0),
  adet INTEGER NOT NULL DEFAULT 1 CHECK (adet >= 0)
);

-- Kütüphaneye kayıtlı üyeler (kurmaca kişiler).
CREATE TABLE uye (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ad TEXT NOT NULL,
  soyad TEXT NOT NULL,
  eposta TEXT UNIQUE,
  il TEXT NOT NULL,
  kayit_tarihi TEXT NOT NULL
);

-- Ödünç kayıtları. Kitap 15 gün için verilir (son_tarih); iade_tarihi boşsa (NULL) kitap hâlâ üyededir.
CREATE TABLE odunc (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  kitap_id INTEGER NOT NULL REFERENCES kitap (id),
  uye_id INTEGER NOT NULL REFERENCES uye (id) ON DELETE CASCADE,
  alis_tarihi TEXT NOT NULL,
  son_tarih TEXT NOT NULL,
  iade_tarihi TEXT,
  CHECK (son_tarih >= alis_tarihi)
);

CREATE INDEX ix_odunc_uye ON odunc (uye_id);
CREATE INDEX ix_odunc_kitap ON odunc (kitap_id);

CREATE VIEW geciken_oduncler AS
SELECT o.id, u.ad || ' ' || u.soyad AS uye, k.baslik, o.alis_tarihi, o.son_tarih,
       CAST(julianday('now') - julianday(o.son_tarih) AS INTEGER) AS gecikme_gun
FROM odunc o
JOIN uye u ON u.id = o.uye_id
JOIN kitap k ON k.id = o.kitap_id
WHERE o.iade_tarihi IS NULL AND o.son_tarih < date('now');

-- @veri
INSERT INTO yazar (id, ad, soyad, dogum_yili, ulke) VALUES
  (1, 'Sabahattin', 'Ali', 1907, 'Türkiye'),
  (2, 'Orhan', 'Pamuk', 1952, 'Türkiye'),
  (3, 'Oğuz', 'Atay', 1934, 'Türkiye'),
  (4, 'Ahmet Hamdi', 'Tanpınar', 1901, 'Türkiye'),
  (5, 'Yaşar', 'Kemal', 1923, 'Türkiye'),
  (6, 'Reşat Nuri', 'Güntekin', 1889, 'Türkiye'),
  (7, 'Halide Edib', 'Adıvar', 1884, 'Türkiye'),
  (8, 'Sait Faik', 'Abasıyanık', 1906, 'Türkiye'),
  (9, 'Aziz', 'Nesin', 1915, 'Türkiye'),
  (10, 'Peyami', 'Safa', 1899, 'Türkiye'),
  (11, 'Halit Ziya', 'Uşaklıgil', 1866, 'Türkiye'),
  (12, 'Yakup Kadri', 'Karaosmanoğlu', 1889, 'Türkiye'),
  (13, 'Orhan', 'Kemal', 1914, 'Türkiye'),
  (14, 'Cahit Sıtkı', 'Tarancı', 1910, 'Türkiye'),
  (15, 'George', 'Orwell', 1903, 'İngiltere'),
  (16, 'Fyodor', 'Dostoyevski', 1821, 'Rusya'),
  (17, 'Lev', 'Tolstoy', 1828, 'Rusya'),
  (18, 'Victor', 'Hugo', 1802, 'Fransa'),
  (19, 'Franz', 'Kafka', 1883, 'Çekya'),
  (20, 'Antoine', 'de Saint-Exupéry', 1900, 'Fransa'),
  (21, 'Jules', 'Verne', 1828, 'Fransa'),
  (22, 'Agatha', 'Christie', 1890, 'İngiltere'),
  (23, 'J. R. R.', 'Tolkien', 1892, 'İngiltere'),
  (24, 'Gabriel', 'García Márquez', 1927, 'Kolombiya'),
  (25, 'Stefan', 'Zweig', 1881, 'Avusturya'),
  (26, 'John', 'Steinbeck', 1902, 'ABD'),
  (27, 'Jack', 'London', 1876, 'ABD'),
  (28, 'Mary', 'Shelley', 1797, 'İngiltere'),
  (29, 'Isaac', 'Asimov', 1920, 'ABD'),
  (30, 'Ömer', 'Seyfettin', 1884, 'Türkiye');

INSERT INTO kategori (id, ad) VALUES
  (1, 'Türk Romanı'),
  (2, 'Dünya Klasikleri'),
  (3, 'Öykü'),
  (4, 'Şiir'),
  (5, 'Polisiye'),
  (6, 'Bilim Kurgu ve Fantastik'),
  (7, 'Çocuk ve Gençlik'),
  (8, 'Deneme');

INSERT INTO kitap (id, demirbas_no, baslik, yazar_id, kategori_id, yayin_yili, sayfa, adet) VALUES
  (1, 'KT-001', 'Kürk Mantolu Madonna', 1, 1, 1943, 160, 3),
  (2, 'KT-002', 'İçimizdeki Şeytan', 1, 1, 1940, 290, 2),
  (3, 'KT-003', 'Kuyucaklı Yusuf', 1, 1, 1937, 230, 2),
  (4, 'KT-004', 'Kar', 2, 1, 2002, 430, 2),
  (5, 'KT-005', 'Benim Adım Kırmızı', 2, 1, 1998, 470, 2),
  (6, 'KT-006', 'Masumiyet Müzesi', 2, 1, 2008, 590, 1),
  (7, 'KT-007', 'Cevdet Bey ve Oğulları', 2, 1, 1982, 600, 1),
  (8, 'KT-008', 'Tutunamayanlar', 3, 1, 1972, 724, 2),
  (9, 'KT-009', 'Tehlikeli Oyunlar', 3, 1, 1973, 480, 1),
  (10, 'KT-010', 'Korkuyu Beklerken', 3, 3, 1975, 180, 1),
  (11, 'KT-011', 'Saatleri Ayarlama Enstitüsü', 4, 1, 1961, 380, 2),
  (12, 'KT-012', 'Huzur', 4, 1, 1949, 420, 1),
  (13, 'KT-013', 'İnce Memed', 5, 1, 1955, 440, 2),
  (14, 'KT-014', 'Ağrıdağı Efsanesi', 5, 1, 1970, 150, 1),
  (15, 'KT-015', 'Çalıkuşu', 6, 1, 1922, 540, 2),
  (16, 'KT-016', 'Yaprak Dökümü', 6, 1, 1930, 250, 1),
  (17, 'KT-017', 'Sinekli Bakkal', 7, 1, 1936, 400, 1),
  (18, 'KT-018', 'Ateşten Gömlek', 7, 1, 1922, 200, 1),
  (19, 'KT-019', 'Semaver', 8, 3, 1936, 120, 1),
  (20, 'KT-020', 'Son Kuşlar', 8, 3, 1952, 130, 1),
  (21, 'KT-021', 'Zübük', 9, 1, 1961, 250, 1),
  (22, 'KT-022', 'Şimdiki Çocuklar Harika', 9, 7, 1967, 270, 2),
  (23, 'KT-023', 'Dokuzuncu Hariciye Koğuşu', 10, 1, 1930, 120, 2),
  (24, 'KT-024', 'Aşk-ı Memnu', 11, 1, 1900, 470, 1),
  (25, 'KT-025', 'Mai ve Siyah', 11, 1, 1897, 330, 1),
  (26, 'KT-026', 'Yaban', 12, 1, 1932, 220, 1),
  (27, 'KT-027', 'Kiralık Konak', 12, 1, 1922, 230, 1),
  (28, 'KT-028', 'Bereketli Topraklar Üzerinde', 13, 1, 1954, 380, 1),
  (29, 'KT-029', 'Murtaza', 13, 1, 1952, 200, 1),
  (30, 'KT-030', 'Otuz Beş Yaş', 14, 4, 1946, 110, 1),
  (31, 'KT-031', '1984', 15, 2, 1949, 350, 3),
  (32, 'KT-032', 'Hayvan Çiftliği', 15, 2, 1945, 150, 3),
  (33, 'KT-033', 'Suç ve Ceza', 16, 2, 1866, 690, 3),
  (34, 'KT-034', 'Karamazov Kardeşler', 16, 2, 1880, 1000, 1),
  (35, 'KT-035', 'Savaş ve Barış', 17, 2, 1869, 1400, 1),
  (36, 'KT-036', 'Anna Karenina', 17, 2, 1878, 900, 1),
  (37, 'KT-037', 'Sefiller', 18, 2, 1862, 1100, 2),
  (38, 'KT-038', 'Dönüşüm', 19, 2, 1915, 90, 3),
  (39, 'KT-039', 'Dava', 19, 2, 1925, 260, 1),
  (40, 'KT-040', 'Küçük Prens', 20, 7, 1943, 110, 3),
  (41, 'KT-041', 'Seksen Günde Devrialem', 21, 6, 1873, 280, 2),
  (42, 'KT-042', 'Denizler Altında Yirmi Bin Fersah', 21, 6, 1870, 460, 1),
  (43, 'KT-043', 'Doğu Ekspresinde Cinayet', 22, 5, 1934, 260, 2),
  (44, 'KT-044', 'Ve Sonra Hiç Kimse Kalmadı', 22, 5, 1939, 250, 2),
  (45, 'KT-045', 'Hobbit', 23, 6, 1937, 330, 2),
  (46, 'KT-046', 'Yüzüklerin Efendisi', 23, 6, 1954, 1200, 2),
  (47, 'KT-047', 'Yüzyıllık Yalnızlık', 24, 2, 1967, 470, 2),
  (48, 'KT-048', 'Satranç', 25, 2, 1942, 80, 3),
  (49, 'KT-049', 'Bilinmeyen Bir Kadının Mektubu', 25, 2, 1922, 70, 2),
  (50, 'KT-050', 'Fareler ve İnsanlar', 26, 2, 1937, 120, 2),
  (51, 'KT-051', 'Gazap Üzümleri', 26, 2, 1939, 600, 1),
  (52, 'KT-052', 'Beyaz Diş', 27, 7, 1906, 250, 2),
  (53, 'KT-053', 'Frankenstein', 28, 6, 1818, 280, 1),
  (54, 'KT-054', 'Vakıf', 29, 6, 1951, 260, 1);

INSERT INTO uye (id, ad, soyad, eposta, il, kayit_tarihi) VALUES
  (1, 'Burak', 'Polat', 'burak.polat@ornek.test', 'İzmir', '2025-01-15'),
  (2, 'Melis', 'Yıldız', 'melis.yildiz@ornek.test', 'İstanbul', '2024-06-09'),
  (3, 'Nihan', 'Özer', 'nihan.ozer@ornek.test', 'Ankara', '2024-10-03'),
  (4, 'Özge', 'Işık', 'ozge.isik@ornek.test', 'Konya', '2025-03-14'),
  (5, 'Ece', 'Çelik', 'ece.celik@ornek.test', 'İstanbul', '2026-05-11'),
  (6, 'Merve', 'Arslan', 'merve.arslan@ornek.test', 'Adana', '2025-08-31'),
  (7, 'Hilal', 'Bulut', 'hilal.bulut@ornek.test', 'Denizli', '2024-07-18'),
  (8, 'Ece', 'Turan', 'ece.turan@ornek.test', 'İstanbul', '2024-01-28'),
  (9, 'Ebru', 'Korkmaz', 'ebru.korkmaz@ornek.test', 'İstanbul', '2026-08-12'),
  (10, 'Arda', 'Sarı', 'arda.sari@ornek.test', 'Konya', '2024-08-23'),
  (11, 'Defne', 'Korkmaz', 'defne.korkmaz@ornek.test', 'Kocaeli', '2024-03-15'),
  (12, 'Çağlar', 'Yavuz', 'caglar.yavuz@ornek.test', 'İstanbul', '2026-05-12'),
  (13, 'Kaan', 'Kılıç', 'kaan.kilic@ornek.test', 'İstanbul', '2025-10-22'),
  (14, 'Özge', 'Öztürk', 'ozge.ozturk@ornek.test', 'Konya', '2025-02-19'),
  (15, 'Deniz', 'Ateş', 'deniz.ates@ornek.test', 'Trabzon', '2025-08-08'),
  (16, 'Ömer', 'Korkmaz', 'omer.korkmaz@ornek.test', 'Bursa', '2026-07-31'),
  (17, 'Furkan', 'Sezer', 'furkan.sezer@ornek.test', 'Sakarya', '2024-05-19'),
  (18, 'Meltem', 'Ünal', 'meltem.unal@ornek.test', 'Antalya', '2024-07-17'),
  (19, 'Pınar', 'Avcı', 'pinar.avci@ornek.test', 'Eskişehir', '2025-07-02'),
  (20, 'Nihan', 'Sezer', 'nihan.sezer@ornek.test', 'Ankara', '2025-09-12'),
  (21, 'Sibel', 'Akbaş', 'sibel.akbas@ornek.test', 'Eskişehir', '2024-06-06'),
  (22, 'Deniz', 'Kılıç', 'deniz.kilic@ornek.test', 'İzmir', '2026-07-18'),
  (23, 'Zehra', 'Güler', 'zehra.guler@ornek.test', 'Eskişehir', '2025-11-07'),
  (24, 'Umut', 'Kalkan', 'umut.kalkan@ornek.test', 'İzmir', '2025-01-15'),
  (25, 'Begüm', 'Bulut', 'begum.bulut@ornek.test', 'Ankara', '2024-02-29'),
  (26, 'Bora', 'Acar', 'bora.acar@ornek.test', 'İzmir', '2025-05-27'),
  (27, 'Yasin', 'Sarı', 'yasin.sari@ornek.test', 'İzmir', '2026-03-02'),
  (28, 'Melis', 'Çetin', 'melis.cetin@ornek.test', 'Antalya', '2026-01-03'),
  (29, 'Yusuf', 'Güler', 'yusuf.guler@ornek.test', 'İstanbul', '2024-07-04'),
  (30, 'Çağlar', 'Sezer', 'caglar.sezer@ornek.test', 'Eskişehir', '2026-06-23'),
  (31, 'Cansu', 'Aslan', 'cansu.aslan@ornek.test', 'İstanbul', '2025-04-20'),
  (32, 'Derya', 'Akın', 'derya.akin@ornek.test', 'Ankara', '2026-07-07'),
  (33, 'İrem', 'Yıldırım', 'irem.yildirim@ornek.test', 'Adana', '2025-02-18'),
  (34, 'Hande', 'Güneş', 'hande.gunes@ornek.test', 'Malatya', '2026-02-25'),
  (35, 'Bora', 'Ateş', 'bora.ates@ornek.test', 'İstanbul', '2025-09-17'),
  (36, 'Yasemin', 'Ünal', 'yasemin.unal@ornek.test', 'İstanbul', '2025-08-27'),
  (37, 'Selim', 'Acar', 'selim.acar@ornek.test', 'İstanbul', '2025-12-29'),
  (38, 'Can', 'Arslan', 'can.arslan@ornek.test', 'İstanbul', '2023-10-29'),
  (39, 'Tolga', 'Kurt', 'tolga.kurt@ornek.test', 'Van', '2025-07-25'),
  (40, 'Şeyma', 'Şimşek', 'seyma.simsek@ornek.test', 'İstanbul', '2025-09-22');

INSERT INTO odunc (id, kitap_id, uye_id, alis_tarihi, son_tarih, iade_tarihi) VALUES
  (1, 31, 33, '2026-09-01', '2026-09-16', '2026-09-10'),
  (2, 38, 14, '2026-09-01', '2026-09-16', '2026-09-12'),
  (3, 35, 24, '2026-09-01', '2026-09-16', '2026-09-15'),
  (4, 18, 26, '2026-09-02', '2026-09-17', '2026-09-06'),
  (5, 41, 9, '2026-09-03', '2026-09-18', '2026-09-07'),
  (6, 40, 26, '2026-09-04', '2026-09-19', '2026-09-10'),
  (7, 43, 6, '2026-09-05', '2026-09-20', '2026-09-20'),
  (8, 12, 23, '2026-09-05', '2026-09-20', '2026-09-10'),
  (9, 44, 6, '2026-09-05', '2026-09-20', '2026-09-11'),
  (10, 10, 26, '2026-09-05', '2026-09-20', '2026-09-14'),
  (11, 40, 20, '2026-09-05', '2026-09-20', '2026-09-19'),
  (12, 5, 23, '2026-09-08', '2026-09-23', '2026-09-15'),
  (13, 40, 33, '2026-09-08', '2026-09-23', '2026-09-20'),
  (14, 33, 26, '2026-09-09', '2026-09-24', '2026-09-19'),
  (15, 9, 1, '2026-09-09', '2026-09-24', '2026-09-19'),
  (16, 33, 33, '2026-09-10', '2026-09-25', '2026-09-21'),
  (17, 43, 39, '2026-09-10', '2026-09-25', '2026-10-10'),
  (18, 5, 22, '2026-09-10', '2026-09-25', '2026-09-23'),
  (19, 47, 15, '2026-09-11', '2026-09-26', '2026-09-23'),
  (20, 38, 39, '2026-09-11', '2026-09-26', '2026-09-25'),
  (21, 45, 4, '2026-09-12', '2026-09-27', '2026-09-28'),
  (22, 33, 36, '2026-09-12', '2026-09-27', '2026-09-20'),
  (23, 8, 6, '2026-09-14', '2026-09-29', NULL),
  (24, 11, 21, '2026-09-14', '2026-09-29', '2026-09-21'),
  (25, 15, 38, '2026-09-16', '2026-10-01', '2026-09-26'),
  (26, 32, 6, '2026-09-16', '2026-10-01', '2026-10-02'),
  (27, 13, 33, '2026-09-16', '2026-10-01', '2026-10-01'),
  (28, 8, 22, '2026-09-16', '2026-10-01', '2026-09-23'),
  (29, 17, 35, '2026-09-17', '2026-10-02', '2026-09-28'),
  (30, 1, 26, '2026-09-17', '2026-10-02', NULL),
  (31, 1, 1, '2026-09-18', '2026-10-03', '2026-10-03'),
  (32, 36, 35, '2026-09-18', '2026-10-03', '2026-09-24'),
  (33, 50, 26, '2026-09-18', '2026-10-03', '2026-10-04'),
  (34, 48, 22, '2026-09-21', '2026-10-06', '2026-10-07'),
  (35, 40, 33, '2026-09-21', '2026-10-06', '2026-09-28'),
  (36, 46, 4, '2026-09-21', '2026-10-06', '2026-10-10'),
  (37, 54, 39, '2026-09-21', '2026-10-06', '2026-10-11'),
  (38, 24, 8, '2026-09-21', '2026-10-06', '2026-10-18'),
  (39, 11, 1, '2026-09-21', '2026-10-06', '2026-09-25'),
  (40, 31, 6, '2026-09-21', '2026-10-06', '2026-09-29'),
  (41, 47, 10, '2026-09-22', '2026-10-07', '2026-10-02'),
  (42, 45, 24, '2026-09-22', '2026-10-07', '2026-10-07'),
  (43, 31, 1, '2026-09-23', '2026-10-08', '2026-10-06'),
  (44, 48, 36, '2026-09-23', '2026-10-08', '2026-10-03'),
  (45, 49, 7, '2026-09-24', '2026-10-09', '2026-09-28'),
  (46, 26, 3, '2026-09-24', '2026-10-09', '2026-10-06'),
  (47, 19, 33, '2026-09-25', '2026-10-10', '2026-10-09'),
  (48, 35, 26, '2026-09-26', '2026-10-11', '2026-09-30'),
  (49, 2, 33, '2026-09-26', '2026-10-11', '2026-10-03'),
  (50, 25, 31, '2026-09-28', '2026-10-13', '2026-10-10'),
  (51, 3, 6, '2026-09-28', '2026-10-13', '2026-10-02'),
  (52, 17, 6, '2026-09-29', '2026-10-14', '2026-10-05'),
  (53, 15, 17, '2026-09-29', '2026-10-14', '2026-10-10'),
  (54, 42, 33, '2026-09-30', '2026-10-15', '2026-10-07'),
  (55, 18, 6, '2026-09-30', '2026-10-15', '2026-10-15'),
  (56, 46, 6, '2026-10-01', '2026-10-16', '2026-10-16'),
  (57, 48, 13, '2026-10-01', '2026-10-16', '2026-10-17'),
  (58, 29, 21, '2026-10-01', '2026-10-16', '2026-10-16'),
  (59, 7, 26, '2026-10-02', '2026-10-17', '2026-10-09'),
  (60, 15, 30, '2026-10-02', '2026-10-17', '2026-10-21'),
  (61, 8, 27, '2026-10-05', '2026-10-20', '2026-10-09'),
  (62, 11, 6, '2026-10-05', '2026-10-20', '2026-10-16'),
  (63, 30, 27, '2026-10-06', '2026-10-21', '2026-10-14'),
  (64, 47, 6, '2026-10-07', '2026-10-22', '2026-10-18'),
  (65, 17, 11, '2026-10-08', '2026-10-23', '2026-10-17'),
  (66, 9, 30, '2026-10-09', '2026-10-24', '2026-10-24'),
  (67, 10, 8, '2026-10-09', '2026-10-24', '2026-11-04'),
  (68, 37, 38, '2026-10-09', '2026-10-24', '2026-10-25'),
  (69, 1, 39, '2026-10-09', '2026-10-24', '2026-10-29'),
  (70, 2, 24, '2026-10-10', '2026-10-25', '2026-10-22'),
  (71, 1, 33, '2026-10-10', '2026-10-25', '2026-10-16'),
  (72, 3, 23, '2026-10-10', '2026-10-25', '2026-10-19'),
  (73, 48, 21, '2026-10-10', '2026-10-25', '2026-10-23'),
  (74, 50, 3, '2026-10-12', '2026-10-27', '2026-10-27'),
  (75, 34, 9, '2026-10-13', '2026-10-28', '2026-10-28'),
  (76, 48, 6, '2026-10-13', '2026-10-28', '2026-10-22'),
  (77, 15, 15, '2026-10-14', '2026-10-29', '2026-10-26'),
  (78, 2, 35, '2026-10-14', '2026-10-29', '2026-10-25'),
  (79, 38, 33, '2026-10-15', '2026-10-30', '2026-10-23'),
  (80, 38, 35, '2026-10-15', '2026-10-30', '2026-10-25'),
  (81, 36, 11, '2026-10-15', '2026-10-30', '2026-10-23'),
  (82, 21, 26, '2026-10-15', '2026-10-30', '2026-10-26'),
  (83, 1, 35, '2026-10-16', '2026-10-31', '2026-10-27'),
  (84, 40, 30, '2026-10-17', '2026-11-01', '2026-11-14'),
  (85, 42, 22, '2026-10-17', '2026-11-01', '2026-10-29'),
  (86, 40, 14, '2026-10-19', '2026-11-03', '2026-11-03'),
  (87, 32, 36, '2026-10-20', '2026-11-04', '2026-11-01'),
  (88, 31, 30, '2026-10-22', '2026-11-06', '2026-11-15'),
  (89, 40, 26, '2026-10-23', '2026-11-07', '2026-11-02'),
  (90, 43, 6, '2026-10-24', '2026-11-08', '2026-11-06'),
  (91, 13, 6, '2026-10-24', '2026-11-08', NULL),
  (92, 22, 22, '2026-10-27', '2026-11-11', '2026-11-06'),
  (93, 12, 31, '2026-10-28', '2026-11-12', '2026-11-11'),
  (94, 15, 6, '2026-10-28', '2026-11-12', '2026-11-13'),
  (95, 26, 15, '2026-10-30', '2026-11-14', '2026-11-05'),
  (96, 31, 28, '2026-10-31', '2026-11-15', '2026-11-06'),
  (97, 48, 7, '2026-10-31', '2026-11-15', '2026-11-15'),
  (98, 1, 11, '2026-10-31', '2026-11-15', '2026-11-13'),
  (99, 11, 26, '2026-10-31', '2026-11-15', '2026-11-15'),
  (100, 22, 36, '2026-11-05', '2026-11-20', '2026-11-12'),
  (101, 3, 39, '2026-11-05', '2026-11-20', '2026-12-02'),
  (102, 2, 35, '2026-11-06', '2026-11-21', '2026-11-14'),
  (103, 1, 37, '2026-11-07', '2026-11-22', '2026-11-16'),
  (104, 3, 30, '2026-11-07', '2026-11-22', '2026-11-28'),
  (105, 45, 27, '2026-11-07', '2026-11-22', '2026-11-18'),
  (106, 23, 20, '2026-11-10', '2026-11-25', '2026-11-19'),
  (107, 38, 30, '2026-11-10', '2026-11-25', NULL),
  (108, 38, 8, '2026-11-10', '2026-11-25', NULL),
  (109, 40, 17, '2026-11-11', '2026-11-26', '2026-11-21'),
  (110, 33, 15, '2026-11-12', '2026-11-27', '2026-11-22'),
  (111, 40, 6, '2026-11-14', '2026-11-29', '2026-11-22'),
  (112, 40, 14, '2026-11-16', '2026-12-01', '2026-11-20'),
  (113, 42, 26, '2026-11-16', '2026-12-01', '2026-11-30'),
  (114, 48, 12, '2026-11-17', '2026-12-02', '2026-11-23'),
  (115, 50, 33, '2026-11-17', '2026-12-02', '2026-12-01'),
  (116, 24, 3, '2026-11-17', '2026-12-02', '2026-12-01'),
  (117, 41, 8, '2026-11-17', '2026-12-02', NULL),
  (118, 19, 35, '2026-11-17', '2026-12-02', '2026-11-27'),
  (119, 13, 10, '2026-11-18', '2026-12-03', '2026-11-25'),
  (120, 1, 3, '2026-11-18', '2026-12-03', '2026-11-30'),
  (121, 33, 26, '2026-11-18', '2026-12-03', '2026-11-22'),
  (122, 16, 20, '2026-11-20', '2026-12-05', '2026-11-25'),
  (123, 22, 6, '2026-11-21', '2026-12-06', '2026-11-27'),
  (124, 5, 22, '2026-11-21', '2026-12-06', NULL),
  (125, 47, 35, '2026-11-23', '2026-12-08', NULL),
  (126, 45, 22, '2026-11-24', '2026-12-09', NULL),
  (127, 2, 22, '2026-11-25', '2026-12-10', NULL),
  (128, 15, 6, '2026-11-26', '2026-12-11', NULL),
  (129, 32, 6, '2026-11-26', '2026-12-11', NULL),
  (130, 31, 3, '2026-11-26', '2026-12-11', NULL),
  (131, 30, 9, '2026-11-27', '2026-12-12', NULL),
  (132, 1, 36, '2026-11-28', '2026-12-13', NULL);

-- @sorgular
-- @sorgu Kitaplar, yazarı ve türüyle
SELECT k.demirbas_no, k.baslik, y.ad || ' ' || y.soyad AS yazar, c.ad AS kategori, k.yayin_yili
FROM kitap k
JOIN yazar y ON y.id = k.yazar_id
JOIN kategori c ON c.id = k.kategori_id
ORDER BY k.baslik;

-- @sorgu En çok ödünç alınan 5 kitap
SELECT k.baslik, y.ad || ' ' || y.soyad AS yazar, COUNT(*) AS kez
FROM odunc o
JOIN kitap k ON k.id = o.kitap_id
JOIN yazar y ON y.id = k.yazar_id
GROUP BY k.id
ORDER BY kez DESC
LIMIT 5;

-- @sorgu Şu an üyelerde olan kitaplar
SELECT u.ad || ' ' || u.soyad AS uye, k.baslik, o.alis_tarihi, o.son_tarih
FROM odunc o
JOIN uye u ON u.id = o.uye_id
JOIN kitap k ON k.id = o.kitap_id
WHERE o.iade_tarihi IS NULL
ORDER BY o.son_tarih;

-- @sorgu Hiç kitap almamış üyeler
SELECT u.id, u.ad, u.soyad, u.kayit_tarihi
FROM uye u
LEFT JOIN odunc o ON o.uye_id = u.id
WHERE o.id IS NULL;

-- @sorgu Geç getirilenler (kaç gün geç)
SELECT u.ad || ' ' || u.soyad AS uye, k.baslik, o.son_tarih, o.iade_tarihi,
       CAST(julianday(o.iade_tarihi) - julianday(o.son_tarih) AS INTEGER) AS gec_gun
FROM odunc o
JOIN uye u ON u.id = o.uye_id
JOIN kitap k ON k.id = o.kitap_id
WHERE o.iade_tarihi > o.son_tarih
ORDER BY gec_gun DESC;

-- @sorgu Türlere göre ödünç (boş türler dahil)
SELECT c.ad AS kategori, COUNT(DISTINCT k.id) AS kitap, COUNT(o.id) AS odunc
FROM kategori c
LEFT JOIN kitap k ON k.kategori_id = c.id
LEFT JOIN odunc o ON o.kitap_id = k.id
GROUP BY c.id
ORDER BY odunc DESC;

-- @sorgu Aylara göre ödünç sayısı
SELECT strftime('%Y-%m', alis_tarihi) AS ay, COUNT(*) AS odunc, COUNT(DISTINCT uye_id) AS uye
FROM odunc
GROUP BY ay
ORDER BY ay;

-- @sorgu Geciken ödünçler (görünüm)
SELECT * FROM geciken_oduncler ORDER BY gecikme_gun DESC;
