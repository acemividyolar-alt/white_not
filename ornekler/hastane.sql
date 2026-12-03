-- White Note örnek veritabanı: Hastane
-- Tablolar: bolum, doktor, hasta, randevu, recete
-- Doktorlar, hastalar ve kayıtlar kurmacadır. Reçeteler örnektir, tıbbi bilgi değildir.
-- SQLite içindir. White Note'ta: Şema → Dosya → Örnek veritabanı aç.
-- Bölümler: tablolar; "-- @veri" altında örnek satırlar; "-- @sorgular" altında denenecek sorgular.

-- Hastane bölümleri (poliklinikler). kat = bölümün bulunduğu kat.
CREATE TABLE bolum (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ad TEXT NOT NULL UNIQUE,
  kat INTEGER NOT NULL
);

-- Doktorlar ve çalıştıkları bölüm.
CREATE TABLE doktor (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  unvan TEXT NOT NULL CHECK (unvan IN ('Uzm. Dr.', 'Op. Dr.', 'Doç. Dr.', 'Prof. Dr.')),
  ad TEXT NOT NULL,
  soyad TEXT NOT NULL,
  bolum_id INTEGER NOT NULL REFERENCES bolum (id)
);

-- Hastalar (kurmaca kişiler).
CREATE TABLE hasta (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ad TEXT NOT NULL,
  soyad TEXT NOT NULL,
  cinsiyet TEXT NOT NULL CHECK (cinsiyet IN ('K', 'E')),
  dogum_tarihi TEXT NOT NULL,
  kan_grubu TEXT CHECK (kan_grubu IN ('0+', '0-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-')),
  il TEXT NOT NULL
);

-- Randevular (20 dakikalık). durum: bekliyor (ileri tarihli), geldi, gelmedi, iptal.
CREATE TABLE randevu (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  hasta_id INTEGER NOT NULL REFERENCES hasta (id),
  doktor_id INTEGER NOT NULL REFERENCES doktor (id),
  zaman TEXT NOT NULL,
  durum TEXT NOT NULL DEFAULT 'bekliyor' CHECK (durum IN ('bekliyor', 'geldi', 'gelmedi', 'iptal')),
  sikayet TEXT,
  UNIQUE (doktor_id, zaman)
);

-- Muayenede yazılan ilaçlar; bir randevuda birden çok ilaç olabilir. Örnektir, tıbbi bilgi değildir.
CREATE TABLE recete (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  randevu_id INTEGER NOT NULL REFERENCES randevu (id) ON DELETE CASCADE,
  ilac TEXT NOT NULL,
  kullanim TEXT NOT NULL,
  gun INTEGER NOT NULL CHECK (gun > 0)
);

CREATE INDEX ix_randevu_hasta ON randevu (hasta_id);

-- @veri
INSERT INTO bolum (id, ad, kat) VALUES
  (1, 'Dahiliye', 1),
  (2, 'Çocuk Sağlığı ve Hastalıkları', 1),
  (3, 'Kulak Burun Boğaz', 2),
  (4, 'Göz Hastalıkları', 2),
  (5, 'Ortopedi', 3),
  (6, 'Kardiyoloji', 3),
  (7, 'Dermatoloji', 4),
  (8, 'Nöroloji', 4);

INSERT INTO doktor (id, unvan, ad, soyad, bolum_id) VALUES
  (1, 'Uzm. Dr.', 'Nihan', 'Duman', 1),
  (2, 'Uzm. Dr.', 'Can', 'Erdem', 1),
  (3, 'Doç. Dr.', 'Tolga', 'Tok', 1),
  (4, 'Uzm. Dr.', 'Eren', 'Tunç', 2),
  (5, 'Prof. Dr.', 'İlker', 'Korkmaz', 2),
  (6, 'Op. Dr.', 'Dilara', 'Yıldız', 3),
  (7, 'Uzm. Dr.', 'Pınar', 'Çetin', 3),
  (8, 'Op. Dr.', 'Hande', 'Özkan', 4),
  (9, 'Op. Dr.', 'Dilara', 'Koç', 5),
  (10, 'Doç. Dr.', 'Kemal', 'Şimşek', 5),
  (11, 'Prof. Dr.', 'Fatma', 'Şimşek', 6),
  (12, 'Uzm. Dr.', 'Alper', 'Kalkan', 7);

INSERT INTO hasta (id, ad, soyad, cinsiyet, dogum_tarihi, kan_grubu, il) VALUES
  (1, 'Zeynep', 'Ateş', 'K', '2021-11-22', '0+', 'Ankara'),
  (2, 'Tolga', 'Bozkurt', 'E', '2023-10-25', 'A+', 'Ankara'),
  (3, 'Hande', 'Erol', 'K', '2015-07-02', 'A+', 'Ankara'),
  (4, 'Ozan', 'Yılmaz', 'E', '2020-03-14', 'A+', 'Ankara'),
  (5, 'Halil', 'Tekin', 'E', '2021-10-21', 'A+', 'İstanbul'),
  (6, 'Damla', 'Aydın', 'K', '2018-09-05', 'A+', 'Ankara'),
  (7, 'Begüm', 'Tok', 'K', '2022-01-07', 'A+', 'Ankara'),
  (8, 'Erkan', 'Bulut', 'E', '2013-11-11', 'A+', 'Ankara'),
  (9, 'Levent', 'Tunç', 'E', '2014-11-29', 'A+', 'İstanbul'),
  (10, 'Fatma', 'Sarı', 'K', '2018-10-05', '0+', 'Ankara'),
  (11, 'Yusuf', 'Kurt', 'E', '1993-07-02', '0+', 'İstanbul'),
  (12, 'Erkan', 'Çetin', 'E', '1963-07-08', '0+', 'Ankara'),
  (13, 'Sertaç', 'Tekin', 'E', '1960-12-12', 'A+', 'Ankara'),
  (14, 'Yasin', 'Polat', 'E', '1958-04-17', 'A+', 'Ankara'),
  (15, 'Oğuz', 'Bozkurt', 'E', '2002-04-02', '0+', 'Ankara'),
  (16, 'Nur', 'Şahin', 'K', '1980-03-07', 'A+', 'Ankara'),
  (17, 'Cansu', 'Yavuz', 'K', '1952-08-26', 'A+', 'Ankara'),
  (18, 'Büşra', 'Şimşek', 'K', '1974-07-22', 'A+', 'Ankara'),
  (19, 'Selim', 'Aydın', 'E', '1993-06-17', 'A+', 'Ankara'),
  (20, 'Enes', 'Kalkan', 'E', '1989-12-31', 'A+', 'Ankara'),
  (21, 'Tuana', 'Çetin', 'K', '2004-04-04', 'A+', 'Ankara'),
  (22, 'Selim', 'Gündoğdu', 'E', '1972-03-10', '0+', 'Ankara'),
  (23, 'Alper', 'Öztürk', 'E', '1963-12-02', '0+', 'Bursa'),
  (24, 'Onur', 'Şimşek', 'E', '1979-07-08', 'A+', 'Bursa'),
  (25, 'Ömer', 'Tunç', 'E', '1948-01-23', 'AB+', 'Ankara'),
  (26, 'Alper', 'Ateş', 'E', '1955-07-30', '0-', 'Ankara'),
  (27, 'Deniz', 'Ekinci', 'E', '2002-02-20', 'A+', 'Ankara'),
  (28, 'Ilgın', 'Doğan', 'K', '1992-06-04', 'A+', 'Erzurum'),
  (29, 'Ömer', 'Şahin', 'E', '1979-11-17', 'A+', 'Ankara'),
  (30, 'Ayşe', 'Karaca', 'K', '1998-01-07', 'B+', 'Ankara'),
  (31, 'Emir', 'Sarı', 'E', '1978-06-29', '0+', 'Ankara'),
  (32, 'Ebru', 'Şahin', 'K', '1981-01-05', '0+', 'Bursa'),
  (33, 'Hatice', 'Çetin', 'K', '1999-11-28', 'A+', 'Ankara'),
  (34, 'Ebru', 'Güneş', 'K', '1978-02-05', 'A+', 'Ankara'),
  (35, 'Barış', 'Bayram', 'E', '1987-10-12', 'B+', 'Ankara'),
  (36, 'Vedat', 'Yıldız', 'E', '1960-08-03', '0+', 'Ankara'),
  (37, 'Duygu', 'Kurt', 'K', '1961-01-14', 'A+', 'Eskişehir'),
  (38, 'Koray', 'Yıldırım', 'E', '1993-05-19', 'A+', 'Ankara'),
  (39, 'Seda', 'Aksoy', 'K', '1982-02-02', '0+', 'Ankara'),
  (40, 'Arda', 'Şahin', 'E', '1968-06-10', 'A+', 'Ankara'),
  (41, 'Tuncay', 'Çelik', 'E', '1984-08-01', 'A-', 'Ankara'),
  (42, 'Ece', 'Tunç', 'K', '1979-12-13', 'AB+', 'Ankara'),
  (43, 'Erkan', 'Güneş', 'E', '1956-08-21', '0+', 'Erzurum'),
  (44, 'Kemal', 'Akın', 'E', '1993-06-05', 'A+', 'Ankara'),
  (45, 'Enes', 'Şahin', 'E', '2000-11-28', '0+', 'Ankara'),
  (46, 'Mehmet', 'Güler', 'E', '1951-01-23', 'A-', 'Eskişehir');

INSERT INTO randevu (id, hasta_id, doktor_id, zaman, durum, sikayet) VALUES
  (1, 27, 8, '2026-10-01 09:20', 'geldi', 'Göz kuruluğu'),
  (2, 45, 8, '2026-10-02 10:20', 'geldi', 'Göz kuruluğu'),
  (3, 9, 5, '2026-10-02 12:40', 'geldi', 'Kontrol'),
  (4, 28, 1, '2026-10-05 10:00', 'geldi', 'Grip'),
  (5, 41, 3, '2026-10-05 10:40', 'geldi', 'Tansiyon kontrolü'),
  (6, 7, 4, '2026-10-05 11:20', 'iptal', 'Ateş'),
  (7, 6, 5, '2026-10-07 12:40', 'geldi', 'Kontrol'),
  (8, 13, 6, '2026-10-07 13:40', 'geldi', 'Boğaz ağrısı'),
  (9, 25, 1, '2026-10-08 09:00', 'gelmedi', 'Grip'),
  (10, 37, 2, '2026-10-08 10:00', 'geldi', 'Mide ağrısı'),
  (11, 23, 10, '2026-10-08 10:00', 'gelmedi', 'Bel ağrısı'),
  (12, 27, 8, '2026-10-08 15:20', 'geldi', 'Göz kuruluğu'),
  (13, 40, 3, '2026-10-08 15:40', 'gelmedi', 'Tansiyon kontrolü'),
  (14, 42, 2, '2026-10-08 16:20', 'geldi', 'Grip'),
  (15, 40, 7, '2026-10-09 11:40', 'geldi', 'Boğaz ağrısı'),
  (16, 3, 5, '2026-10-09 12:40', 'geldi', 'Ateş'),
  (17, 12, 12, '2026-10-09 16:00', 'iptal', 'Sivilce'),
  (18, 10, 5, '2026-10-12 09:00', 'geldi', 'Öksürük'),
  (19, 43, 8, '2026-10-12 10:20', 'geldi', 'Görme bozukluğu'),
  (20, 29, 12, '2026-10-12 13:00', 'geldi', 'Kaşıntı'),
  (21, 4, 5, '2026-10-12 14:00', 'geldi', 'Öksürük'),
  (22, 4, 5, '2026-10-13 12:00', 'geldi', 'Kontrol'),
  (23, 29, 6, '2026-10-13 13:20', 'geldi', 'Boğaz ağrısı'),
  (24, 34, 9, '2026-10-13 14:40', 'geldi', 'Diz ağrısı'),
  (25, 17, 12, '2026-10-13 16:20', 'geldi', 'Sivilce'),
  (26, 13, 11, '2026-10-14 10:40', 'gelmedi', 'Çarpıntı'),
  (27, 21, 10, '2026-10-14 14:00', 'gelmedi', 'Kontrol'),
  (28, 33, 11, '2026-10-15 09:20', 'geldi', 'Tansiyon kontrolü'),
  (29, 27, 11, '2026-10-15 12:00', 'geldi', 'Göğüs ağrısı'),
  (30, 23, 1, '2026-10-15 12:40', 'geldi', 'Grip'),
  (31, 37, 1, '2026-10-16 16:00', 'geldi', 'Tansiyon kontrolü'),
  (32, 15, 3, '2026-10-19 12:20', 'geldi', 'Mide ağrısı'),
  (33, 27, 6, '2026-10-19 13:40', 'geldi', 'Kulak ağrısı'),
  (34, 37, 7, '2026-10-20 10:00', 'geldi', 'Kulak ağrısı'),
  (35, 16, 8, '2026-10-20 10:40', 'geldi', 'Görme bozukluğu'),
  (36, 7, 5, '2026-10-20 12:20', 'geldi', 'Ateş'),
  (37, 39, 6, '2026-10-22 12:40', 'geldi', 'Boğaz ağrısı'),
  (38, 23, 1, '2026-10-23 10:40', 'iptal', 'Halsizlik'),
  (39, 28, 12, '2026-10-23 12:40', 'geldi', 'Sivilce'),
  (40, 16, 12, '2026-10-26 10:40', 'geldi', 'Kaşıntı'),
  (41, 12, 3, '2026-10-26 13:00', 'gelmedi', 'Tansiyon kontrolü'),
  (42, 38, 1, '2026-10-26 15:40', 'geldi', 'Halsizlik'),
  (43, 43, 3, '2026-10-27 10:40', 'geldi', 'Grip'),
  (44, 12, 6, '2026-10-27 14:00', 'geldi', 'Burun tıkanıklığı'),
  (45, 10, 4, '2026-10-27 14:40', 'gelmedi', 'Ateş'),
  (46, 34, 11, '2026-10-28 11:20', 'geldi', 'Çarpıntı'),
  (47, 44, 7, '2026-10-29 15:00', 'geldi', 'Boğaz ağrısı'),
  (48, 12, 7, '2026-10-29 15:40', 'geldi', 'Burun tıkanıklığı'),
  (49, 34, 3, '2026-10-30 12:00', 'geldi', 'Grip'),
  (50, 43, 6, '2026-10-30 14:00', 'geldi', 'Burun tıkanıklığı'),
  (51, 4, 4, '2026-11-02 12:40', 'geldi', 'Öksürük'),
  (52, 32, 6, '2026-11-02 13:00', 'geldi', 'Burun tıkanıklığı'),
  (53, 25, 11, '2026-11-02 15:20', 'geldi', 'Göğüs ağrısı'),
  (54, 43, 10, '2026-11-02 16:20', 'geldi', 'Kontrol'),
  (55, 35, 6, '2026-11-04 09:00', 'geldi', 'Kulak ağrısı'),
  (56, 32, 10, '2026-11-04 10:00', 'iptal', 'Diz ağrısı'),
  (57, 30, 11, '2026-11-04 14:20', 'geldi', 'Göğüs ağrısı'),
  (58, 19, 12, '2026-11-04 14:40', 'geldi', 'Sivilce'),
  (59, 19, 3, '2026-11-04 16:00', 'geldi', 'Mide ağrısı'),
  (60, 2, 5, '2026-11-05 09:40', 'geldi', 'Ateş'),
  (61, 28, 8, '2026-11-05 11:40', 'geldi', 'Görme bozukluğu'),
  (62, 3, 5, '2026-11-05 12:00', 'gelmedi', 'Öksürük'),
  (63, 8, 5, '2026-11-05 15:00', 'geldi', 'Kontrol'),
  (64, 37, 2, '2026-11-06 11:40', 'geldi', 'Grip'),
  (65, 1, 4, '2026-11-06 12:20', 'iptal', 'Öksürük'),
  (66, 33, 10, '2026-11-06 12:20', 'geldi', 'Diz ağrısı'),
  (67, 10, 4, '2026-11-06 13:40', 'geldi', 'Kontrol'),
  (68, 23, 11, '2026-11-09 14:00', 'geldi', 'Göğüs ağrısı'),
  (69, 43, 9, '2026-11-10 10:20', 'geldi', 'Diz ağrısı'),
  (70, 38, 1, '2026-11-10 12:00', 'geldi', 'Halsizlik'),
  (71, 44, 8, '2026-11-10 15:00', 'geldi', 'Görme bozukluğu'),
  (72, 42, 11, '2026-11-12 16:20', 'iptal', 'Tansiyon kontrolü'),
  (73, 25, 9, '2026-11-13 10:20', 'geldi', 'Bel ağrısı'),
  (74, 19, 3, '2026-11-13 14:40', 'geldi', 'Mide ağrısı'),
  (75, 20, 2, '2026-11-16 11:20', 'iptal', 'Halsizlik'),
  (76, 41, 9, '2026-11-16 13:20', 'geldi', 'Kontrol'),
  (77, 39, 8, '2026-11-17 14:00', 'geldi', 'Göz kuruluğu'),
  (78, 2, 5, '2026-11-17 14:20', 'geldi', 'Ateş'),
  (79, 21, 8, '2026-11-17 14:40', 'geldi', 'Göz kuruluğu'),
  (80, 17, 10, '2026-11-18 15:20', 'geldi', 'Diz ağrısı'),
  (81, 27, 9, '2026-11-19 12:00', 'geldi', 'Kontrol'),
  (82, 19, 2, '2026-11-19 12:40', 'geldi', 'Mide ağrısı'),
  (83, 21, 11, '2026-11-19 16:00', 'geldi', 'Tansiyon kontrolü'),
  (84, 22, 1, '2026-11-23 13:40', 'geldi', 'Halsizlik'),
  (85, 40, 12, '2026-11-23 15:00', 'geldi', 'Kaşıntı'),
  (86, 30, 12, '2026-11-24 13:20', 'geldi', 'Kaşıntı'),
  (87, 14, 9, '2026-11-25 12:20', 'geldi', 'Bel ağrısı'),
  (88, 40, 10, '2026-11-25 12:20', 'geldi', 'Bel ağrısı'),
  (89, 42, 8, '2026-11-26 14:40', 'geldi', 'Göz kuruluğu'),
  (90, 30, 6, '2026-11-26 16:20', 'iptal', 'Burun tıkanıklığı'),
  (91, 28, 9, '2026-11-27 09:00', 'gelmedi', 'Kontrol'),
  (92, 4, 4, '2026-11-27 10:40', 'geldi', 'Kontrol'),
  (93, 36, 8, '2026-11-27 11:40', 'iptal', 'Görme bozukluğu'),
  (94, 11, 1, '2026-11-27 13:20', 'geldi', 'Mide ağrısı'),
  (95, 12, 2, '2026-11-27 16:00', 'geldi', 'Halsizlik'),
  (96, 32, 11, '2026-11-30 09:40', 'geldi', 'Çarpıntı'),
  (97, 1, 4, '2026-11-30 16:00', 'geldi', 'Kontrol'),
  (98, 37, 8, '2026-11-30 16:00', 'geldi', 'Görme bozukluğu'),
  (99, 23, 2, '2026-12-01 10:40', 'geldi', 'Halsizlik'),
  (100, 19, 12, '2026-12-01 10:40', 'geldi', 'Kaşıntı'),
  (101, 39, 9, '2026-12-01 14:00', 'geldi', 'Diz ağrısı'),
  (102, 10, 4, '2026-12-01 14:20', 'geldi', 'Kontrol'),
  (103, 3, 5, '2026-12-01 14:20', 'gelmedi', 'Ateş'),
  (104, 38, 10, '2026-12-01 14:20', 'geldi', 'Diz ağrısı'),
  (105, 19, 11, '2026-12-02 11:40', 'iptal', 'Göğüs ağrısı'),
  (106, 37, 7, '2026-12-03 09:00', 'iptal', 'Kulak ağrısı'),
  (107, 30, 11, '2026-12-03 12:00', 'bekliyor', 'Tansiyon kontrolü'),
  (108, 32, 9, '2026-12-03 15:20', 'bekliyor', 'Diz ağrısı'),
  (109, 46, 12, '2026-12-03 16:00', 'bekliyor', 'Kaşıntı'),
  (110, 32, 2, '2026-12-04 14:20', 'iptal', 'Halsizlik'),
  (111, 23, 11, '2026-12-04 16:00', 'bekliyor', 'Göğüs ağrısı'),
  (112, 42, 7, '2026-12-07 12:40', 'bekliyor', 'Kulak ağrısı'),
  (113, 15, 8, '2026-12-07 14:00', 'bekliyor', 'Görme bozukluğu'),
  (114, 7, 5, '2026-12-08 10:00', 'bekliyor', 'Öksürük'),
  (115, 25, 12, '2026-12-08 13:40', 'bekliyor', 'Sivilce'),
  (116, 12, 12, '2026-12-09 14:00', 'iptal', 'Sivilce'),
  (117, 39, 11, '2026-12-11 09:20', 'bekliyor', 'Çarpıntı'),
  (118, 12, 3, '2026-12-14 10:00', 'bekliyor', 'Halsizlik'),
  (119, 8, 5, '2026-12-14 13:40', 'bekliyor', 'Öksürük'),
  (120, 23, 10, '2026-12-17 10:00', 'bekliyor', 'Diz ağrısı'),
  (121, 10, 4, '2026-12-17 11:20', 'bekliyor', 'Ateş'),
  (122, 24, 7, '2026-12-17 14:00', 'iptal', 'Burun tıkanıklığı'),
  (123, 6, 5, '2026-12-18 10:40', 'bekliyor', 'Kontrol'),
  (124, 2, 4, '2026-12-18 12:40', 'bekliyor', 'Ateş'),
  (125, 37, 9, '2026-12-18 15:40', 'bekliyor', 'Bel ağrısı'),
  (126, 18, 11, '2026-12-21 09:20', 'bekliyor', 'Tansiyon kontrolü'),
  (127, 1, 5, '2026-12-21 11:40', 'iptal', 'Öksürük'),
  (128, 21, 9, '2026-12-21 12:20', 'bekliyor', 'Bel ağrısı'),
  (129, 44, 2, '2026-12-21 15:00', 'bekliyor', 'Grip'),
  (130, 23, 2, '2026-12-21 15:40', 'bekliyor', 'Grip'),
  (131, 23, 8, '2026-12-22 13:00', 'bekliyor', 'Göz kuruluğu'),
  (132, 28, 7, '2026-12-22 15:40', 'bekliyor', 'Boğaz ağrısı'),
  (133, 42, 1, '2026-12-23 09:00', 'bekliyor', 'Mide ağrısı'),
  (134, 5, 5, '2026-12-23 09:40', 'bekliyor', 'Kontrol'),
  (135, 26, 9, '2026-12-23 12:00', 'bekliyor', 'Diz ağrısı'),
  (136, 23, 1, '2026-12-23 12:40', 'bekliyor', 'Grip'),
  (137, 21, 11, '2026-12-23 15:40', 'bekliyor', 'Tansiyon kontrolü'),
  (138, 24, 8, '2026-12-24 11:00', 'bekliyor', 'Görme bozukluğu'),
  (139, 39, 2, '2026-12-24 11:40', 'bekliyor', 'Grip'),
  (140, 25, 3, '2026-12-25 10:40', 'bekliyor', 'Halsizlik'),
  (141, 27, 8, '2026-12-25 13:00', 'bekliyor', 'Görme bozukluğu'),
  (142, 25, 8, '2026-12-25 13:40', 'iptal', 'Görme bozukluğu'),
  (143, 37, 7, '2026-12-28 10:00', 'bekliyor', 'Burun tıkanıklığı'),
  (144, 2, 4, '2026-12-28 11:40', 'iptal', 'Kontrol'),
  (145, 44, 3, '2026-12-28 13:40', 'bekliyor', 'Halsizlik'),
  (146, 43, 10, '2026-12-28 15:20', 'bekliyor', 'Bel ağrısı'),
  (147, 13, 1, '2026-12-30 12:20', 'bekliyor', 'Halsizlik'),
  (148, 36, 3, '2026-12-30 15:20', 'bekliyor', 'Mide ağrısı'),
  (149, 32, 10, '2026-12-31 13:40', 'bekliyor', 'Kontrol'),
  (150, 45, 9, '2026-12-31 15:00', 'bekliyor', 'Kontrol');

INSERT INTO recete (id, randevu_id, ilac, kullanim, gun) VALUES
  (1, 1, 'Suni gözyaşı damlası', 'Günde 4 kez', 30),
  (2, 2, 'Suni gözyaşı damlası', 'Günde 4 kez', 30),
  (3, 4, 'Parasetamol 500 mg', 'Günde 3 kez, tok karnına', 5),
  (4, 5, 'Amlodipin 5 mg', 'Günde 1 kez', 30),
  (5, 8, 'Amoksisilin 1000 mg', 'Günde 2 kez', 7),
  (6, 8, 'Boğaz spreyi', 'Günde 3 kez', 7),
  (7, 10, 'Pantoprazol 40 mg', 'Günde 1 kez, kahvaltıdan önce', 28),
  (8, 12, 'Suni gözyaşı damlası', 'Günde 4 kez', 30),
  (9, 14, 'Parasetamol 500 mg', 'Günde 3 kez, tok karnına', 5),
  (10, 15, 'Amoksisilin 1000 mg', 'Günde 2 kez', 7),
  (11, 15, 'Boğaz spreyi', 'Günde 3 kez', 7),
  (12, 16, 'Parasetamol şurup', 'Kiloya göre, günde 3 kez', 5),
  (13, 18, 'Öksürük şurubu', 'Günde 2 kez', 7),
  (14, 20, 'Setirizin 10 mg', 'Günde 1 kez, akşam', 10),
  (15, 21, 'Öksürük şurubu', 'Günde 2 kez', 7),
  (16, 23, 'Amoksisilin 1000 mg', 'Günde 2 kez', 7),
  (17, 23, 'Boğaz spreyi', 'Günde 3 kez', 7),
  (18, 24, 'İbuprofen 400 mg', 'Günde 2 kez, tok karnına', 7),
  (19, 25, 'Sivilce kremi', 'Günde 1 kez, akşam', 30),
  (20, 28, 'Amlodipin 5 mg', 'Günde 1 kez', 30),
  (21, 30, 'Parasetamol 500 mg', 'Günde 3 kez, tok karnına', 5),
  (22, 31, 'Amlodipin 5 mg', 'Günde 1 kez', 30),
  (23, 32, 'Pantoprazol 40 mg', 'Günde 1 kez, kahvaltıdan önce', 28),
  (24, 33, 'Kulak damlası', 'Günde 3 kez, 3 damla', 7),
  (25, 34, 'Kulak damlası', 'Günde 3 kez, 3 damla', 7),
  (26, 36, 'Parasetamol şurup', 'Kiloya göre, günde 3 kez', 5),
  (27, 37, 'Amoksisilin 1000 mg', 'Günde 2 kez', 7),
  (28, 37, 'Boğaz spreyi', 'Günde 3 kez', 7),
  (29, 39, 'Sivilce kremi', 'Günde 1 kez, akşam', 30),
  (30, 40, 'Setirizin 10 mg', 'Günde 1 kez, akşam', 10),
  (31, 43, 'Parasetamol 500 mg', 'Günde 3 kez, tok karnına', 5),
  (32, 44, 'Burun spreyi', 'Günde 2 kez', 5),
  (33, 47, 'Amoksisilin 1000 mg', 'Günde 2 kez', 7),
  (34, 47, 'Boğaz spreyi', 'Günde 3 kez', 7),
  (35, 48, 'Burun spreyi', 'Günde 2 kez', 5),
  (36, 49, 'Parasetamol 500 mg', 'Günde 3 kez, tok karnına', 5),
  (37, 50, 'Burun spreyi', 'Günde 2 kez', 5),
  (38, 51, 'Öksürük şurubu', 'Günde 2 kez', 7),
  (39, 52, 'Burun spreyi', 'Günde 2 kez', 5),
  (40, 55, 'Kulak damlası', 'Günde 3 kez, 3 damla', 7),
  (41, 58, 'Sivilce kremi', 'Günde 1 kez, akşam', 30),
  (42, 59, 'Pantoprazol 40 mg', 'Günde 1 kez, kahvaltıdan önce', 28),
  (43, 60, 'Parasetamol şurup', 'Kiloya göre, günde 3 kez', 5),
  (44, 64, 'Parasetamol 500 mg', 'Günde 3 kez, tok karnına', 5),
  (45, 66, 'İbuprofen 400 mg', 'Günde 2 kez, tok karnına', 7),
  (46, 69, 'İbuprofen 400 mg', 'Günde 2 kez, tok karnına', 7),
  (47, 73, 'İbuprofen 400 mg', 'Günde 2 kez, tok karnına', 7),
  (48, 73, 'Kas gevşetici', 'Günde 2 kez', 5),
  (49, 74, 'Pantoprazol 40 mg', 'Günde 1 kez, kahvaltıdan önce', 28),
  (50, 77, 'Suni gözyaşı damlası', 'Günde 4 kez', 30),
  (51, 78, 'Parasetamol şurup', 'Kiloya göre, günde 3 kez', 5),
  (52, 79, 'Suni gözyaşı damlası', 'Günde 4 kez', 30),
  (53, 80, 'İbuprofen 400 mg', 'Günde 2 kez, tok karnına', 7),
  (54, 82, 'Pantoprazol 40 mg', 'Günde 1 kez, kahvaltıdan önce', 28),
  (55, 83, 'Amlodipin 5 mg', 'Günde 1 kez', 30),
  (56, 85, 'Setirizin 10 mg', 'Günde 1 kez, akşam', 10),
  (57, 86, 'Setirizin 10 mg', 'Günde 1 kez, akşam', 10),
  (58, 87, 'İbuprofen 400 mg', 'Günde 2 kez, tok karnına', 7),
  (59, 87, 'Kas gevşetici', 'Günde 2 kez', 5),
  (60, 88, 'İbuprofen 400 mg', 'Günde 2 kez, tok karnına', 7),
  (61, 88, 'Kas gevşetici', 'Günde 2 kez', 5),
  (62, 89, 'Suni gözyaşı damlası', 'Günde 4 kez', 30),
  (63, 94, 'Pantoprazol 40 mg', 'Günde 1 kez, kahvaltıdan önce', 28),
  (64, 100, 'Setirizin 10 mg', 'Günde 1 kez, akşam', 10),
  (65, 101, 'İbuprofen 400 mg', 'Günde 2 kez, tok karnına', 7),
  (66, 104, 'İbuprofen 400 mg', 'Günde 2 kez, tok karnına', 7);

-- @sorgular
-- @sorgu Bir günün randevuları (tarihi değiştir)
SELECT r.zaman, d.unvan || ' ' || d.ad || ' ' || d.soyad AS doktor, b.ad AS bolum,
       h.ad || ' ' || h.soyad AS hasta, r.durum, r.sikayet
FROM randevu r
JOIN doktor d ON d.id = r.doktor_id
JOIN bolum b ON b.id = d.bolum_id
JOIN hasta h ON h.id = r.hasta_id
WHERE date(r.zaman) = '2026-10-08'
ORDER BY r.zaman;

-- @sorgu Doktorlara göre randevu ve gelmeme oranı
SELECT d.unvan || ' ' || d.ad || ' ' || d.soyad AS doktor, b.ad AS bolum,
       COUNT(r.id) AS randevu,
       SUM(r.durum = 'gelmedi') AS gelmeyen,
       ROUND(100.0 * SUM(r.durum = 'gelmedi') / NULLIF(SUM(r.durum IN ('geldi', 'gelmedi')), 0), 1) AS gelmeme_yuzde
FROM doktor d
JOIN bolum b ON b.id = d.bolum_id
LEFT JOIN randevu r ON r.doktor_id = d.id
GROUP BY d.id
ORDER BY randevu DESC;

-- @sorgu En çok yazılan ilaçlar
SELECT ilac, COUNT(*) AS kez, COUNT(DISTINCT r.hasta_id) AS hasta
FROM recete rc
JOIN randevu r ON r.id = rc.randevu_id
GROUP BY ilac
ORDER BY kez DESC;

-- @sorgu Kan grubu dağılımı
SELECT kan_grubu, COUNT(*) AS hasta, ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM hasta), 1) AS yuzde
FROM hasta
GROUP BY kan_grubu
ORDER BY hasta DESC;

-- @sorgu Hastaların yaş grupları
SELECT CASE
         WHEN yas < 18 THEN '0-17'
         WHEN yas < 40 THEN '18-39'
         WHEN yas < 65 THEN '40-64'
         ELSE '65+'
       END AS yas_grubu, COUNT(*) AS hasta
FROM (SELECT CAST((julianday('now') - julianday(dogum_tarihi)) / 365.25 AS INTEGER) AS yas FROM hasta)
GROUP BY yas_grubu
ORDER BY yas_grubu;

-- @sorgu Doktoru olmayan bölümler
SELECT b.ad, b.kat
FROM bolum b
LEFT JOIN doktor d ON d.bolum_id = b.id
WHERE d.id IS NULL;

-- @sorgu Bir hastanın geçmişi (hasta numarasını değiştir)
SELECT r.zaman, b.ad AS bolum, r.durum, r.sikayet, GROUP_CONCAT(rc.ilac, ', ') AS ilaclar
FROM randevu r
JOIN doktor d ON d.id = r.doktor_id
JOIN bolum b ON b.id = d.bolum_id
LEFT JOIN recete rc ON rc.randevu_id = r.id
WHERE r.hasta_id = 12
GROUP BY r.id
ORDER BY r.zaman;
