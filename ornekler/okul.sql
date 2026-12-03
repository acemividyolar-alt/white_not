-- White Note örnek veritabanı: Okul
-- Tablolar: sube, ogretmen, ders, ogrenci, notlar, devamsizlik
-- Öğrenciler, öğretmenler ve notlar kurmacadır. 2026-2027 birinci dönem.
-- SQLite içindir. White Note'ta: Şema → Dosya → Örnek veritabanı aç.
-- Bölümler: tablolar; "-- @veri" altında örnek satırlar; "-- @sorgular" altında denenecek sorgular.

-- Sınıf şubeleri (9-A gibi). seviye = sınıf (9–12).
CREATE TABLE sube (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ad TEXT NOT NULL UNIQUE,
  seviye INTEGER NOT NULL CHECK (seviye BETWEEN 9 AND 12)
);

-- Öğretmenler. brans = öğretmenin alanı; rehber öğretmenin dersi yoktur.
CREATE TABLE ogretmen (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ad TEXT NOT NULL,
  soyad TEXT NOT NULL,
  brans TEXT NOT NULL
);

-- Dersler ve dersi okutan öğretmen. Bir öğretmen birden çok derse girebilir.
CREATE TABLE ders (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ad TEXT NOT NULL UNIQUE,
  haftalik_saat INTEGER NOT NULL CHECK (haftalik_saat BETWEEN 1 AND 10),
  ogretmen_id INTEGER REFERENCES ogretmen (id) ON DELETE SET NULL
);

-- Öğrenciler (kurmaca). okul_no = okulun verdiği numara.
CREATE TABLE ogrenci (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  okul_no INTEGER NOT NULL UNIQUE,
  ad TEXT NOT NULL,
  soyad TEXT NOT NULL,
  cinsiyet TEXT NOT NULL CHECK (cinsiyet IN ('K', 'E')),
  dogum_tarihi TEXT NOT NULL,
  sube_id INTEGER NOT NULL REFERENCES sube (id)
);

-- Dönem notları: iki yazılı ve bir performans notu (0–100). Ders puanı üçünün ortalaması; 50'nin altı zayıftır.
CREATE TABLE notlar (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ogrenci_id INTEGER NOT NULL REFERENCES ogrenci (id) ON DELETE CASCADE,
  ders_id INTEGER NOT NULL REFERENCES ders (id),
  donem INTEGER NOT NULL DEFAULT 1 CHECK (donem IN (1, 2)),
  yazili1 INTEGER CHECK (yazili1 BETWEEN 0 AND 100),
  yazili2 INTEGER CHECK (yazili2 BETWEEN 0 AND 100),
  performans INTEGER CHECK (performans BETWEEN 0 AND 100),
  UNIQUE (ogrenci_id, ders_id, donem)
);

-- Devamsızlık günleri. ozurlu = 1 ise raporlu ya da izinli.
CREATE TABLE devamsizlik (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ogrenci_id INTEGER NOT NULL REFERENCES ogrenci (id) ON DELETE CASCADE,
  tarih TEXT NOT NULL,
  ozurlu INTEGER NOT NULL DEFAULT 0 CHECK (ozurlu IN (0, 1)),
  UNIQUE (ogrenci_id, tarih)
);

CREATE INDEX ix_notlar_ders ON notlar (ders_id);
CREATE INDEX ix_ogrenci_sube ON ogrenci (sube_id);

CREATE VIEW karne AS
SELECT o.okul_no, o.ad || ' ' || o.soyad AS ogrenci, s.ad AS sube, d.ad AS ders,
       n.yazili1, n.yazili2, n.performans,
       ROUND((n.yazili1 + n.yazili2 + n.performans) / 3.0, 2) AS puan
FROM notlar n
JOIN ogrenci o ON o.id = n.ogrenci_id
JOIN sube s ON s.id = o.sube_id
JOIN ders d ON d.id = n.ders_id;

-- @veri
INSERT INTO sube (id, ad, seviye) VALUES
  (1, '9-A', 9),
  (2, '9-B', 9),
  (3, '10-A', 10);

INSERT INTO ogretmen (id, ad, soyad, brans) VALUES
  (1, 'Batuhan', 'Demir', 'Matematik'),
  (2, 'Barış', 'Güneş', 'Türk Dili ve Edebiyatı'),
  (3, 'Ebru', 'Avcı', 'Fizik ve Kimya'),
  (4, 'Gökhan', 'Yavuz', 'Tarih'),
  (5, 'Burak', 'Aksoy', 'İngilizce'),
  (6, 'Enes', 'Uçar', 'Rehberlik');

INSERT INTO ders (id, ad, haftalik_saat, ogretmen_id) VALUES
  (1, 'Matematik', 6, 1),
  (2, 'Türk Dili ve Edebiyatı', 5, 2),
  (3, 'Fizik', 2, 3),
  (4, 'Kimya', 2, 3),
  (5, 'Tarih', 2, 4),
  (6, 'İngilizce', 4, 5);

INSERT INTO ogrenci (id, okul_no, ad, soyad, cinsiyet, dogum_tarihi, sube_id) VALUES
  (1, 234, 'Ali', 'Duman', 'E', '2011-12-12', 1),
  (2, 243, 'Alper', 'Duman', 'E', '2012-07-23', 1),
  (3, 248, 'Hasan', 'Keskin', 'E', '2012-01-12', 1),
  (4, 251, 'Elif', 'Erdem', 'K', '2012-04-18', 1),
  (5, 260, 'Deniz', 'Aksoy', 'E', '2012-02-10', 1),
  (6, 295, 'Ebru', 'Keskin', 'K', '2011-12-28', 1),
  (7, 305, 'Hilal', 'Yıldız', 'K', '2012-07-22', 1),
  (8, 309, 'Kübra', 'Aksoy', 'K', '2012-04-15', 1),
  (9, 332, 'Hasan', 'Polat', 'E', '2012-07-22', 1),
  (10, 338, 'Selim', 'Özer', 'E', '2012-08-07', 1),
  (11, 355, 'Nur', 'Avcı', 'K', '2012-04-04', 1),
  (12, 362, 'Sena', 'Duman', 'K', '2011-09-15', 1),
  (13, 374, 'Eren', 'Bayram', 'E', '2012-04-21', 2),
  (14, 378, 'Selin', 'Özkan', 'K', '2012-04-03', 2),
  (15, 414, 'Metin', 'Korkmaz', 'E', '2012-06-12', 2),
  (16, 416, 'Cem', 'Çetin', 'E', '2011-10-24', 2),
  (17, 420, 'Begüm', 'Erol', 'K', '2012-02-09', 2),
  (18, 421, 'Sertaç', 'Bozkurt', 'E', '2011-11-24', 2),
  (19, 437, 'Metin', 'Erdem', 'E', '2012-03-07', 2),
  (20, 441, 'Alper', 'Özdemir', 'E', '2012-08-21', 2),
  (21, 445, 'Zeynep', 'Turan', 'K', '2011-10-20', 2),
  (22, 458, 'Enes', 'Erdem', 'E', '2012-07-17', 2),
  (23, 476, 'Kerem', 'Korkmaz', 'E', '2012-02-13', 2),
  (24, 487, 'Zafer', 'Ateş', 'E', '2012-08-03', 2),
  (25, 104, 'Hatice', 'Yavuz', 'K', '2011-07-13', 3),
  (26, 128, 'Ece', 'Ekinci', 'K', '2011-07-25', 3),
  (27, 132, 'Elif', 'Yavuz', 'K', '2011-06-11', 3),
  (28, 148, 'Batuhan', 'Avcı', 'E', '2011-04-30', 3),
  (29, 153, 'Ece', 'Ateş', 'K', '2011-01-23', 3),
  (30, 154, 'Zehra', 'Tok', 'K', '2011-05-03', 3),
  (31, 166, 'Sinan', 'Turan', 'E', '2011-07-04', 3),
  (32, 178, 'Halil', 'Duman', 'E', '2010-10-27', 3),
  (33, 197, 'Volkan', 'Yıldız', 'E', '2011-04-17', 3),
  (34, 204, 'Sertaç', 'Kılıç', 'E', '2010-12-29', 3),
  (35, 218, 'Barış', 'Çetin', 'E', '2011-01-07', 3),
  (36, 233, 'Meltem', 'Duman', 'K', '2011-03-21', 3);

INSERT INTO notlar (id, ogrenci_id, ders_id, donem, yazili1, yazili2, performans) VALUES
  (1, 1, 1, 1, 53, 55, 80),
  (2, 1, 2, 1, 63, 77, 75),
  (3, 1, 3, 1, 68, 48, 85),
  (4, 1, 4, 1, 44, 57, 64),
  (5, 1, 5, 1, 91, 77, 85),
  (6, 1, 6, 1, 55, 73, 69),
  (7, 2, 1, 1, 27, 45, 57),
  (8, 2, 2, 1, 65, 29, 57),
  (9, 2, 3, 1, 32, 34, 59),
  (10, 2, 4, 1, 49, 36, 62),
  (11, 2, 5, 1, 53, 35, 53),
  (12, 2, 6, 1, 46, 43, 51),
  (13, 3, 1, 1, 33, 58, 97),
  (14, 3, 2, 1, 73, 66, 84),
  (15, 3, 3, 1, 65, 60, 83),
  (16, 3, 4, 1, 57, 45, 75),
  (17, 3, 5, 1, 61, 58, 76),
  (18, 3, 6, 1, 77, 63, 76),
  (19, 4, 1, 1, 73, 74, 95),
  (20, 4, 2, 1, 86, 87, 91),
  (21, 4, 3, 1, 73, 59, 87),
  (22, 4, 4, 1, 79, 93, 89),
  (23, 4, 5, 1, 80, 80, 89),
  (24, 4, 6, 1, 79, 77, 96),
  (25, 5, 1, 1, 30, 56, 53),
  (26, 5, 2, 1, 48, 52, 69),
  (27, 5, 3, 1, 44, 34, 48),
  (28, 5, 4, 1, 40, 54, 58),
  (29, 5, 5, 1, 50, 36, 63),
  (30, 5, 6, 1, 41, 44, 54),
  (31, 6, 1, 1, 72, 79, 96),
  (32, 6, 2, 1, 91, 100, 96),
  (33, 6, 3, 1, 59, 88, 89),
  (34, 6, 4, 1, 74, 67, 88),
  (35, 6, 5, 1, 85, 76, 81),
  (36, 6, 6, 1, 75, 100, 68),
  (37, 7, 1, 1, 42, 36, 66),
  (38, 7, 2, 1, 45, 51, 77),
  (39, 7, 3, 1, 40, 35, 65),
  (40, 7, 4, 1, 45, 30, 66),
  (41, 7, 5, 1, 51, 53, 61),
  (42, 7, 6, 1, 60, 31, 56),
  (43, 8, 1, 1, 51, 30, 64),
  (44, 8, 2, 1, 53, 46, 62),
  (45, 8, 3, 1, 15, 41, 68),
  (46, 8, 4, 1, 23, 33, 51),
  (47, 8, 5, 1, 33, 33, 60),
  (48, 8, 6, 1, 26, 43, 50),
  (49, 9, 1, 1, 83, 100, 100),
  (50, 9, 2, 1, 85, 84, 100),
  (51, 9, 3, 1, 73, 87, 100),
  (52, 9, 4, 1, 83, 100, 100),
  (53, 9, 5, 1, 96, 100, 100),
  (54, 9, 6, 1, 100, 91, 100),
  (55, 10, 1, 1, 34, 27, 66),
  (56, 10, 2, 1, 56, 57, 71),
  (57, 10, 3, 1, 44, 44, 60),
  (58, 10, 4, 1, 38, 58, 68),
  (59, 10, 5, 1, 60, 38, 63),
  (60, 10, 6, 1, 68, 43, 70),
  (61, 11, 1, 1, 70, 55, 100),
  (62, 11, 2, 1, 91, 98, 79),
  (63, 11, 3, 1, 67, 77, 93),
  (64, 11, 4, 1, 72, 75, 96),
  (65, 11, 5, 1, 94, 79, 100),
  (66, 11, 6, 1, 81, 59, 100),
  (67, 12, 1, 1, 64, 60, 80),
  (68, 12, 2, 1, 86, 77, 72),
  (69, 12, 3, 1, 56, 51, 73),
  (70, 12, 4, 1, 69, 100, 75),
  (71, 12, 5, 1, 72, 67, 80),
  (72, 12, 6, 1, 50, 58, 83),
  (73, 13, 1, 1, 55, 28, 54),
  (74, 13, 2, 1, 62, 52, 64),
  (75, 13, 3, 1, 30, 34, 47),
  (76, 13, 4, 1, 37, 32, 50),
  (77, 13, 5, 1, 63, 48, 38),
  (78, 13, 6, 1, 41, 54, 55),
  (79, 14, 1, 1, 76, 63, 89),
  (80, 14, 2, 1, 88, 59, 85),
  (81, 14, 3, 1, 49, 73, 74),
  (82, 14, 4, 1, 94, 69, 73),
  (83, 14, 5, 1, 100, 65, 79),
  (84, 14, 6, 1, 54, 75, 92),
  (85, 15, 1, 1, 55, 67, 78),
  (86, 15, 2, 1, 58, 77, 92),
  (87, 15, 3, 1, 44, 51, 76),
  (88, 15, 4, 1, 76, 52, 71),
  (89, 15, 5, 1, 60, 80, 81),
  (90, 15, 6, 1, 54, 77, 67),
  (91, 16, 1, 1, 62, 46, 82),
  (92, 16, 2, 1, 96, 77, 83),
  (93, 16, 3, 1, 63, 55, 65),
  (94, 16, 4, 1, 60, 55, 65),
  (95, 16, 5, 1, 65, 92, 86),
  (96, 16, 6, 1, 80, 55, 89),
  (97, 17, 1, 1, 69, 72, 93),
  (98, 17, 2, 1, 93, 90, 82),
  (99, 17, 3, 1, 63, 79, 98),
  (100, 17, 4, 1, 65, 59, 95),
  (101, 17, 5, 1, 81, 75, 93),
  (102, 17, 6, 1, 86, 98, 78),
  (103, 18, 1, 1, 51, 74, 93),
  (104, 18, 2, 1, 55, 99, 85),
  (105, 18, 3, 1, 59, 85, 82),
  (106, 18, 4, 1, 67, 56, 83),
  (107, 18, 5, 1, 67, 66, 92),
  (108, 18, 6, 1, 59, 64, 85),
  (109, 19, 1, 1, 63, 40, 77),
  (110, 19, 2, 1, 39, 51, 59),
  (111, 19, 3, 1, 55, 59, 75),
  (112, 19, 4, 1, 37, 43, 73),
  (113, 19, 5, 1, 44, 62, 66),
  (114, 19, 6, 1, 59, 51, 79),
  (115, 20, 1, 1, 75, 67, 76),
  (116, 20, 2, 1, 78, 84, 83),
  (117, 20, 3, 1, 64, 52, 99),
  (118, 20, 4, 1, 78, 65, 73),
  (119, 20, 5, 1, 78, 69, 99),
  (120, 20, 6, 1, 62, 73, 88),
  (121, 21, 1, 1, 59, 72, 77),
  (122, 21, 2, 1, 80, 77, 80),
  (123, 21, 3, 1, 77, 90, 82),
  (124, 21, 4, 1, 50, 53, 93),
  (125, 21, 5, 1, 76, 66, 84),
  (126, 21, 6, 1, 74, 66, 87),
  (127, 22, 1, 1, 59, 49, 64),
  (128, 22, 2, 1, 67, 53, 71),
  (129, 22, 3, 1, 75, 56, 67),
  (130, 22, 4, 1, 54, 29, 72),
  (131, 22, 5, 1, 71, 41, 66),
  (132, 22, 6, 1, 50, 62, 75),
  (133, 23, 1, 1, 26, 35, 69),
  (134, 23, 2, 1, 50, 82, 66),
  (135, 23, 3, 1, 34, 40, 53),
  (136, 23, 4, 1, 58, 48, 71),
  (137, 23, 5, 1, 68, 60, 57),
  (138, 23, 6, 1, 71, 55, 50),
  (139, 24, 1, 1, 36, 63, 84),
  (140, 24, 2, 1, 86, 74, 67),
  (141, 24, 3, 1, 39, 61, 70),
  (142, 24, 4, 1, 54, 57, 80),
  (143, 24, 5, 1, 60, 66, 76),
  (144, 24, 6, 1, 59, 76, 85),
  (145, 25, 1, 1, 29, 34, 58),
  (146, 25, 2, 1, 44, 60, 57),
  (147, 25, 3, 1, 52, 55, 63),
  (148, 25, 4, 1, 66, 49, 74),
  (149, 25, 5, 1, 51, 59, 63),
  (150, 25, 6, 1, 42, 43, 80);
INSERT INTO notlar (id, ogrenci_id, ders_id, donem, yazili1, yazili2, performans) VALUES
  (151, 26, 1, 1, 67, 69, 92),
  (152, 26, 2, 1, 97, 78, 79),
  (153, 26, 3, 1, 73, 58, 89),
  (154, 26, 4, 1, 80, 61, 90),
  (155, 26, 5, 1, 84, 90, 85),
  (156, 26, 6, 1, 71, 71, 76),
  (157, 27, 1, 1, 61, 58, 73),
  (158, 27, 2, 1, 81, 62, 76),
  (159, 27, 3, 1, 52, 65, 63),
  (160, 27, 4, 1, 64, 68, 71),
  (161, 27, 5, 1, 87, 68, 59),
  (162, 27, 6, 1, 48, 71, 74),
  (163, 28, 1, 1, 81, 84, 88),
  (164, 28, 2, 1, 91, 86, 100),
  (165, 28, 3, 1, 80, 81, 98),
  (166, 28, 4, 1, 77, 93, 95),
  (167, 28, 5, 1, 63, 87, 98),
  (168, 28, 6, 1, 85, 78, 100),
  (169, 29, 1, 1, 53, 56, 74),
  (170, 29, 2, 1, 42, 58, 74),
  (171, 29, 3, 1, 42, 59, 67),
  (172, 29, 4, 1, 53, 64, 63),
  (173, 29, 5, 1, 56, 54, 78),
  (174, 29, 6, 1, 55, 37, 74),
  (175, 30, 1, 1, 83, 56, 79),
  (176, 30, 2, 1, 83, 63, 78),
  (177, 30, 3, 1, 60, 79, 88),
  (178, 30, 4, 1, 73, 96, 80),
  (179, 30, 5, 1, 80, 68, 85),
  (180, 30, 6, 1, 65, 78, 70),
  (181, 31, 1, 1, 44, 30, 54),
  (182, 31, 2, 1, 44, 47, 51),
  (183, 31, 3, 1, 24, 36, 65),
  (184, 31, 4, 1, 32, 43, 57),
  (185, 31, 5, 1, 47, 34, 61),
  (186, 31, 6, 1, 52, 46, 54),
  (187, 32, 1, 1, 73, 60, 93),
  (188, 32, 2, 1, 72, 95, 90),
  (189, 32, 3, 1, 51, 78, 84),
  (190, 32, 4, 1, 64, 82, 97),
  (191, 32, 5, 1, 92, 78, 94),
  (192, 32, 6, 1, 83, 67, 90),
  (193, 33, 1, 1, 36, 61, 76),
  (194, 33, 2, 1, 65, 49, 74),
  (195, 33, 3, 1, 43, 59, 67),
  (196, 33, 4, 1, 38, 66, 70),
  (197, 33, 5, 1, 71, 67, 59),
  (198, 33, 6, 1, 52, 73, 71),
  (199, 34, 1, 1, 40, 69, 81),
  (200, 34, 2, 1, 80, 72, 80),
  (201, 34, 3, 1, 69, 70, 74),
  (202, 34, 4, 1, 62, 69, 85),
  (203, 34, 5, 1, 69, 58, 71),
  (204, 34, 6, 1, 62, 56, 53),
  (205, 35, 1, 1, 80, 59, 91),
  (206, 35, 2, 1, 69, 78, 89),
  (207, 35, 3, 1, 65, 71, 93),
  (208, 35, 4, 1, 80, 75, 100),
  (209, 35, 5, 1, 48, 87, 86),
  (210, 35, 6, 1, 75, 78, 87),
  (211, 36, 1, 1, 36, 35, 43),
  (212, 36, 2, 1, 54, 39, 54),
  (213, 36, 3, 1, 29, 42, 55),
  (214, 36, 4, 1, 30, 32, 46),
  (215, 36, 5, 1, 55, 42, 57),
  (216, 36, 6, 1, 50, 41, 60);

INSERT INTO devamsizlik (id, ogrenci_id, tarih, ozurlu) VALUES
  (1, 1, '2026-09-30', 1),
  (2, 3, '2026-09-16', 0),
  (3, 3, '2026-10-20', 1),
  (4, 4, '2026-10-02', 1),
  (5, 5, '2026-09-09', 0),
  (6, 5, '2026-10-09', 0),
  (7, 5, '2026-10-14', 0),
  (8, 5, '2026-10-28', 0),
  (9, 5, '2026-11-03', 1),
  (10, 5, '2026-11-04', 0),
  (11, 5, '2026-11-06', 1),
  (12, 5, '2026-11-12', 0),
  (13, 5, '2026-11-24', 0),
  (14, 5, '2026-11-25', 0),
  (15, 5, '2026-11-26', 0),
  (16, 6, '2026-10-06', 0),
  (17, 6, '2026-10-27', 1),
  (18, 6, '2026-12-02', 0),
  (19, 7, '2026-09-18', 0),
  (20, 8, '2026-10-23', 0),
  (21, 9, '2026-09-10', 0),
  (22, 9, '2026-10-27', 0),
  (23, 10, '2026-09-23', 0),
  (24, 11, '2026-10-30', 1),
  (25, 11, '2026-11-24', 0),
  (26, 12, '2026-09-15', 0),
  (27, 12, '2026-10-16', 1),
  (28, 12, '2026-11-25', 0),
  (29, 14, '2026-09-15', 0),
  (30, 15, '2026-11-06', 0),
  (31, 16, '2026-09-22', 1),
  (32, 16, '2026-10-20', 0),
  (33, 16, '2026-10-21', 0),
  (34, 16, '2026-10-22', 0),
  (35, 16, '2026-10-23', 1),
  (36, 16, '2026-10-26', 0),
  (37, 16, '2026-10-30', 1),
  (38, 16, '2026-11-06', 0),
  (39, 16, '2026-11-20', 0),
  (40, 16, '2026-11-24', 0),
  (41, 16, '2026-12-02', 0),
  (42, 17, '2026-09-29', 0),
  (43, 17, '2026-11-02', 0),
  (44, 17, '2026-11-20', 1),
  (45, 18, '2026-10-15', 1),
  (46, 18, '2026-10-20', 1),
  (47, 22, '2026-09-30', 0),
  (48, 23, '2026-12-02', 1),
  (49, 26, '2026-09-23', 1),
  (50, 26, '2026-09-25', 0),
  (51, 27, '2026-09-08', 1),
  (52, 27, '2026-09-09', 0),
  (53, 27, '2026-09-10', 0),
  (54, 27, '2026-09-11', 1),
  (55, 27, '2026-10-02', 1),
  (56, 27, '2026-10-08', 0),
  (57, 27, '2026-10-20', 0),
  (58, 27, '2026-11-24', 1),
  (59, 27, '2026-12-01', 1),
  (60, 27, '2026-12-02', 1),
  (61, 28, '2026-10-12', 1),
  (62, 29, '2026-09-25', 0),
  (63, 29, '2026-10-07', 0),
  (64, 30, '2026-11-03', 1),
  (65, 32, '2026-10-09', 0),
  (66, 32, '2026-10-14', 1),
  (67, 34, '2026-10-09', 1),
  (68, 34, '2026-10-13', 1),
  (69, 34, '2026-10-28', 0),
  (70, 35, '2026-10-23', 0),
  (71, 36, '2026-09-14', 0),
  (72, 36, '2026-10-05', 0),
  (73, 36, '2026-10-30', 0),
  (74, 36, '2026-11-18', 0);

-- @sorgular
-- @sorgu Karne (görünüm)
SELECT * FROM karne ORDER BY sube, ogrenci, ders;

-- @sorgu Şubelere göre ders ortalamaları
SELECT ders, sube, ROUND(AVG(puan), 1) AS ortalama, SUM(puan < 50) AS zayif
FROM karne
GROUP BY ders, sube
ORDER BY ders, sube;

-- @sorgu Matematikten zayıf alanlar
SELECT okul_no, ogrenci, sube, yazili1, yazili2, performans, puan
FROM karne
WHERE ders = 'Matematik' AND puan < 50
ORDER BY puan;

-- @sorgu Her şubenin ilk 3 öğrencisi
WITH genel AS (
  SELECT sube, ogrenci, ROUND(AVG(puan), 2) AS ortalama
  FROM karne
  GROUP BY sube, ogrenci
)
SELECT * FROM (
  SELECT genel.*, RANK() OVER (PARTITION BY sube ORDER BY ortalama DESC) AS sira
  FROM genel
)
WHERE sira <= 3
ORDER BY sube, sira;

-- @sorgu Öğretmenler ve dersleri (dersi olmayan dahil)
SELECT t.ad || ' ' || t.soyad AS ogretmen, t.brans,
       COUNT(d.id) AS ders_sayisi, COALESCE(SUM(d.haftalik_saat), 0) AS haftalik_saat,
       GROUP_CONCAT(d.ad, ', ') AS dersler
FROM ogretmen t
LEFT JOIN ders d ON d.ogretmen_id = t.id
GROUP BY t.id;

-- @sorgu En çok devamsızlık yapan 5 öğrenci
SELECT o.okul_no, o.ad || ' ' || o.soyad AS ogrenci, s.ad AS sube,
       COUNT(*) AS toplam, SUM(d.ozurlu) AS ozurlu, SUM(1 - d.ozurlu) AS ozursuz
FROM devamsizlik d
JOIN ogrenci o ON o.id = d.ogrenci_id
JOIN sube s ON s.id = o.sube_id
GROUP BY o.id
ORDER BY toplam DESC
LIMIT 5;

-- @sorgu Öğrencilerin yaşı
SELECT ad, soyad, dogum_tarihi,
       CAST((julianday('now') - julianday(dogum_tarihi)) / 365.25 AS INTEGER) AS yas
FROM ogrenci
ORDER BY dogum_tarihi;
