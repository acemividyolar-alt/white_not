-- White Note örnek veritabanı: Futbol ligi
-- Tablolar: takim, oyuncu, mac, gol
-- Takımlar, oyuncular ve sonuçlar kurmacadır. 2026-2027 sezonu, 8 takım, çift devre; son hafta henüz oynanmadı.
-- SQLite içindir. White Note'ta: Şema → Dosya → Örnek veritabanı aç.
-- Bölümler: tablolar; "-- @veri" altında örnek satırlar; "-- @sorgular" altında denenecek sorgular.

-- Ligdeki takımlar (kurmaca).
CREATE TABLE takim (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ad TEXT NOT NULL UNIQUE,
  sehir TEXT NOT NULL,
  kurulus_yili INTEGER,
  stadyum TEXT
);

-- Oyuncular. Aynı takımda bir forma numarasını yalnız bir oyuncu giyer.
CREATE TABLE oyuncu (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  takim_id INTEGER NOT NULL REFERENCES takim (id),
  ad TEXT NOT NULL,
  soyad TEXT NOT NULL,
  mevki TEXT NOT NULL CHECK (mevki IN ('kaleci', 'defans', 'orta saha', 'forvet')),
  forma_no INTEGER NOT NULL CHECK (forma_no BETWEEN 1 AND 99),
  dogum_tarihi TEXT,
  UNIQUE (takim_id, forma_no)
);

-- Maçlar. ev_gol ve dep_gol boşsa (NULL) maç henüz oynanmadı.
CREATE TABLE mac (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  hafta INTEGER NOT NULL,
  tarih TEXT NOT NULL,
  ev_takim_id INTEGER NOT NULL REFERENCES takim (id),
  dep_takim_id INTEGER NOT NULL REFERENCES takim (id),
  ev_gol INTEGER CHECK (ev_gol >= 0),
  dep_gol INTEGER CHECK (dep_gol >= 0),
  CHECK (ev_takim_id <> dep_takim_id)
);

-- Atılan goller: hangi maçta, kim, kaçıncı dakikada. penalti = 1 ise penaltıdan.
CREATE TABLE gol (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  mac_id INTEGER NOT NULL REFERENCES mac (id) ON DELETE CASCADE,
  oyuncu_id INTEGER NOT NULL REFERENCES oyuncu (id),
  dakika INTEGER NOT NULL CHECK (dakika BETWEEN 1 AND 120),
  penalti INTEGER NOT NULL DEFAULT 0 CHECK (penalti IN (0, 1))
);

CREATE INDEX ix_gol_mac ON gol (mac_id);
CREATE INDEX ix_gol_oyuncu ON gol (oyuncu_id);

CREATE VIEW puan_durumu AS
WITH sonuc AS (
  SELECT ev_takim_id AS takim_id, ev_gol AS atilan, dep_gol AS yenen FROM mac WHERE ev_gol IS NOT NULL
  UNION ALL
  SELECT dep_takim_id, dep_gol, ev_gol FROM mac WHERE ev_gol IS NOT NULL
)
SELECT t.ad AS takim, COUNT(s.takim_id) AS o,
       SUM(s.atilan > s.yenen) AS g, SUM(s.atilan = s.yenen) AS b, SUM(s.atilan < s.yenen) AS m,
       SUM(s.atilan) AS ag, SUM(s.yenen) AS yg, SUM(s.atilan) - SUM(s.yenen) AS av,
       SUM(CASE WHEN s.atilan > s.yenen THEN 3 WHEN s.atilan = s.yenen THEN 1 ELSE 0 END) AS puan
FROM takim t
LEFT JOIN sonuc s ON s.takim_id = t.id
GROUP BY t.id
ORDER BY puan DESC, av DESC, ag DESC;

-- @veri
INSERT INTO takim (id, ad, sehir, kurulus_yili, stadyum) VALUES
  (1, 'Boğaziçi FK', 'İstanbul', 1921, 'Boğaziçi Stadı'),
  (2, 'Başkent Gücü', 'Ankara', 1934, 'Başkent Arena'),
  (3, 'Körfez SK', 'İzmir', 1946, 'Körfez Stadı'),
  (4, 'Uludağ Spor', 'Bursa', 1963, 'Uludağ Stadı'),
  (5, 'Akdeniz Yıldızları', 'Antalya', 1966, 'Sahil Stadı'),
  (6, 'Karadeniz Fırtınası', 'Trabzon', 1967, 'Fırtına Stadı'),
  (7, 'Kapadokya SK', 'Nevşehir', 1988, 'Peribacası Stadı'),
  (8, 'Fırat Gençlik', 'Elazığ', 1975, 'Fırat Stadı');

INSERT INTO oyuncu (id, takim_id, ad, soyad, mevki, forma_no, dogum_tarihi) VALUES
  (1, 1, 'Oğuz', 'Aydın', 'kaleci', 1, '2003-08-09'),
  (2, 1, 'Batuhan', 'Aksoy', 'kaleci', 12, '2004-08-11'),
  (3, 1, 'Çağlar', 'Arslan', 'defans', 2, '1991-01-20'),
  (4, 1, 'Yasin', 'Karaca', 'defans', 3, '1999-12-29'),
  (5, 1, 'Furkan', 'Yavuz', 'defans', 4, '1995-01-11'),
  (6, 1, 'Sertaç', 'Koç', 'defans', 5, '1993-02-28'),
  (7, 1, 'Sinan', 'Coşkun', 'defans', 22, '2001-03-04'),
  (8, 1, 'Doğan', 'Akın', 'orta saha', 6, '1994-09-04'),
  (9, 1, 'Levent', 'Tunç', 'orta saha', 8, '1995-04-26'),
  (10, 1, 'Hakan', 'Keskin', 'orta saha', 10, '1995-09-10'),
  (11, 1, 'Levent', 'Sezer', 'orta saha', 14, '1992-03-31'),
  (12, 1, 'Kemal', 'Gündoğdu', 'orta saha', 17, '1997-01-09'),
  (13, 1, 'Emre', 'Ekinci', 'forvet', 7, '2003-08-22'),
  (14, 1, 'Can', 'Doğan', 'forvet', 9, '1996-12-31'),
  (15, 1, 'Kerem', 'Kalkan', 'forvet', 11, '2007-04-12'),
  (16, 1, 'Erkan', 'Polat', 'forvet', 19, '1991-06-23'),
  (17, 2, 'Sinan', 'Bulut', 'kaleci', 1, '2003-02-26'),
  (18, 2, 'Yiğit', 'Bayram', 'kaleci', 12, '2005-06-05'),
  (19, 2, 'Can', 'Aslan', 'defans', 2, '2005-07-27'),
  (20, 2, 'Tarık', 'Yılmaz', 'defans', 3, '1997-01-06'),
  (21, 2, 'Çağlar', 'Erdem', 'defans', 4, '2004-06-14'),
  (22, 2, 'Ömer', 'Özkan', 'defans', 5, '2005-12-09'),
  (23, 2, 'Alper', 'Acar', 'defans', 22, '2005-10-10'),
  (24, 2, 'Serkan', 'Kılıç', 'orta saha', 6, '2001-09-06'),
  (25, 2, 'Oğuz', 'Tekin', 'orta saha', 8, '1992-11-14'),
  (26, 2, 'Tolga', 'Güneş', 'orta saha', 10, '2006-08-24'),
  (27, 2, 'Fatih', 'Özkan', 'orta saha', 14, '1993-01-14'),
  (28, 2, 'Uğur', 'Tekin', 'orta saha', 17, '1996-08-28'),
  (29, 2, 'Koray', 'Tekin', 'forvet', 7, '1997-03-01'),
  (30, 2, 'Zafer', 'Güler', 'forvet', 9, '2003-12-20'),
  (31, 2, 'Onur', 'Kurt', 'forvet', 11, '1999-01-08'),
  (32, 2, 'Halil', 'Ekinci', 'forvet', 19, '2001-11-12'),
  (33, 3, 'Halil', 'Arslan', 'kaleci', 1, '1991-11-29'),
  (34, 3, 'Can', 'Duman', 'kaleci', 12, '2001-11-29'),
  (35, 3, 'Batuhan', 'Kılıç', 'defans', 2, '1999-04-30'),
  (36, 3, 'Sertaç', 'Akın', 'defans', 3, '2002-07-19'),
  (37, 3, 'Yasin', 'Gündoğdu', 'defans', 4, '2004-09-12'),
  (38, 3, 'Hakan', 'Uysal', 'defans', 5, '1998-08-21'),
  (39, 3, 'Sinan', 'Akbaş', 'defans', 22, '2006-01-07'),
  (40, 3, 'Sertaç', 'Turan', 'orta saha', 6, '2001-05-22'),
  (41, 3, 'Erkan', 'Uçar', 'orta saha', 8, '1996-01-05'),
  (42, 3, 'Deniz', 'Aksoy', 'orta saha', 10, '1995-03-26'),
  (43, 3, 'Rıza', 'Sezer', 'orta saha', 14, '1994-07-08'),
  (44, 3, 'Levent', 'Arslan', 'orta saha', 17, '1998-07-09'),
  (45, 3, 'Onur', 'Özer', 'forvet', 7, '1996-12-10'),
  (46, 3, 'Barış', 'Öztürk', 'forvet', 9, '1992-05-22'),
  (47, 3, 'Gökhan', 'Aslan', 'forvet', 11, '1998-10-28'),
  (48, 3, 'Cem', 'Aslan', 'forvet', 19, '2000-11-24'),
  (49, 4, 'Erkan', 'Altun', 'kaleci', 1, '2000-12-30'),
  (50, 4, 'Ahmet', 'Gündoğdu', 'kaleci', 12, '2006-06-28'),
  (51, 4, 'Volkan', 'Duman', 'defans', 2, '2003-10-16'),
  (52, 4, 'İbrahim', 'Duman', 'defans', 3, '2003-09-25'),
  (53, 4, 'Okan', 'Kalkan', 'defans', 4, '1997-06-07'),
  (54, 4, 'Gökhan', 'Uysal', 'defans', 5, '1998-12-07'),
  (55, 4, 'Mert', 'Sezer', 'defans', 22, '2001-10-31'),
  (56, 4, 'Mert', 'Arslan', 'orta saha', 6, '1994-06-15'),
  (57, 4, 'Levent', 'Akın', 'orta saha', 8, '1996-05-01'),
  (58, 4, 'Emre', 'Altun', 'orta saha', 10, '1998-10-16'),
  (59, 4, 'Ali', 'Yılmaz', 'orta saha', 14, '1998-03-16'),
  (60, 4, 'Zafer', 'Uçar', 'orta saha', 17, '1997-11-30'),
  (61, 4, 'Ali', 'Sezer', 'forvet', 7, '2001-02-09'),
  (62, 4, 'Emre', 'Güneş', 'forvet', 9, '1998-04-06'),
  (63, 4, 'Deniz', 'Ekinci', 'forvet', 11, '1994-12-02'),
  (64, 4, 'Rıza', 'Akın', 'forvet', 19, '1997-11-02'),
  (65, 5, 'Barış', 'Ünal', 'kaleci', 1, '2001-11-22'),
  (66, 5, 'Alper', 'Kaya', 'kaleci', 12, '2007-03-06'),
  (67, 5, 'Fatih', 'Ünal', 'defans', 2, '2001-08-26'),
  (68, 5, 'Ozan', 'Coşkun', 'defans', 3, '1991-05-04'),
  (69, 5, 'Bora', 'Coşkun', 'defans', 4, '2003-09-01'),
  (70, 5, 'Volkan', 'Erol', 'defans', 5, '1992-09-11'),
  (71, 5, 'Sertaç', 'Avcı', 'defans', 22, '2003-02-20'),
  (72, 5, 'Mert', 'Aksoy', 'orta saha', 6, '1998-01-21'),
  (73, 5, 'Çağlar', 'Şahin', 'orta saha', 8, '1991-08-06'),
  (74, 5, 'Deniz', 'Erdem', 'orta saha', 10, '2006-04-26'),
  (75, 5, 'Uğur', 'Kara', 'orta saha', 14, '1995-01-08'),
  (76, 5, 'Ali', 'Yavuz', 'orta saha', 17, '2003-02-23'),
  (77, 5, 'Berk', 'Coşkun', 'forvet', 7, '1997-10-19'),
  (78, 5, 'Deniz', 'Sarı', 'forvet', 9, '1997-04-21'),
  (79, 5, 'Bora', 'Çelik', 'forvet', 11, '1995-02-06'),
  (80, 5, 'Batuhan', 'Kaya', 'forvet', 19, '1994-09-19'),
  (81, 6, 'Emir', 'Arslan', 'kaleci', 1, '2002-09-22'),
  (82, 6, 'Çağlar', 'Sarı', 'kaleci', 12, '2000-08-10'),
  (83, 6, 'Onur', 'Acar', 'defans', 2, '2003-08-25'),
  (84, 6, 'Uğur', 'Güler', 'defans', 3, '2003-08-20'),
  (85, 6, 'Halil', 'Yılmaz', 'defans', 4, '1993-10-16'),
  (86, 6, 'Sinan', 'Sarı', 'defans', 5, '1995-07-21'),
  (87, 6, 'Selim', 'Şimşek', 'defans', 22, '2006-04-11'),
  (88, 6, 'Oğuz', 'Kurt', 'orta saha', 6, '1996-09-10'),
  (89, 6, 'Yiğit', 'Şimşek', 'orta saha', 8, '1997-06-30'),
  (90, 6, 'Selim', 'Özdemir', 'orta saha', 10, '2004-06-16'),
  (91, 6, 'Tolga', 'Çelik', 'orta saha', 14, '1999-06-08'),
  (92, 6, 'Mert', 'Kılıç', 'orta saha', 17, '1995-09-29'),
  (93, 6, 'Doğan', 'Öztürk', 'forvet', 7, '1993-05-20'),
  (94, 6, 'Onur', 'Sarı', 'forvet', 9, '1999-11-27'),
  (95, 6, 'Kaan', 'Şahin', 'forvet', 11, '1993-03-16'),
  (96, 6, 'Levent', 'Erdem', 'forvet', 19, '2007-04-21'),
  (97, 7, 'Doğan', 'Yıldırım', 'kaleci', 1, '2006-04-18'),
  (98, 7, 'Rıza', 'Korkmaz', 'kaleci', 12, '1993-05-08'),
  (99, 7, 'Kemal', 'Tunç', 'defans', 2, '2001-11-04'),
  (100, 7, 'Çağlar', 'Erol', 'defans', 3, '1995-12-19'),
  (101, 7, 'Cem', 'Kılıç', 'defans', 4, '2000-07-10'),
  (102, 7, 'Umut', 'Gündoğdu', 'defans', 5, '2002-01-10'),
  (103, 7, 'Furkan', 'Ateş', 'defans', 22, '1999-10-17'),
  (104, 7, 'Oğuz', 'Şimşek', 'orta saha', 6, '2006-11-27'),
  (105, 7, 'Barış', 'Sezer', 'orta saha', 8, '2006-03-14'),
  (106, 7, 'Metin', 'Uysal', 'orta saha', 10, '1995-12-06'),
  (107, 7, 'Barış', 'Bayram', 'orta saha', 14, '1996-05-14'),
  (108, 7, 'Erkan', 'Tunç', 'orta saha', 17, '1991-05-18'),
  (109, 7, 'Uğur', 'Öztürk', 'forvet', 7, '1992-12-29'),
  (110, 7, 'Uğur', 'Korkmaz', 'forvet', 9, '2002-12-13'),
  (111, 7, 'Murat', 'Koç', 'forvet', 11, '1993-01-15'),
  (112, 7, 'İbrahim', 'Sezer', 'forvet', 19, '1994-04-28'),
  (113, 8, 'Yusuf', 'Tok', 'kaleci', 1, '2000-08-22'),
  (114, 8, 'Berk', 'Tekin', 'kaleci', 12, '1993-06-09'),
  (115, 8, 'Bora', 'Çetin', 'defans', 2, '1993-05-05'),
  (116, 8, 'Ömer', 'Kılıç', 'defans', 3, '1991-02-12'),
  (117, 8, 'Levent', 'Özer', 'defans', 4, '2006-01-28'),
  (118, 8, 'Rıza', 'Yavuz', 'defans', 5, '1997-05-24'),
  (119, 8, 'Volkan', 'Kalkan', 'defans', 22, '1991-10-22'),
  (120, 8, 'Ömer', 'Karaca', 'orta saha', 6, '2001-11-09'),
  (121, 8, 'Zafer', 'Kurt', 'orta saha', 8, '2004-06-08'),
  (122, 8, 'Okan', 'Avcı', 'orta saha', 10, '1995-07-27'),
  (123, 8, 'Eren', 'Tok', 'orta saha', 14, '1993-10-15'),
  (124, 8, 'Selim', 'Ateş', 'orta saha', 17, '2000-06-09'),
  (125, 8, 'Uğur', 'Koç', 'forvet', 7, '1998-01-24'),
  (126, 8, 'Cem', 'Işık', 'forvet', 9, '2007-06-06'),
  (127, 8, 'Berk', 'Akın', 'forvet', 11, '2004-10-19'),
  (128, 8, 'İlker', 'Aslan', 'forvet', 19, '1991-09-02');

INSERT INTO mac (id, hafta, tarih, ev_takim_id, dep_takim_id, ev_gol, dep_gol) VALUES
  (1, 1, '2026-09-05', 1, 8, 2, 1),
  (2, 1, '2026-09-05', 2, 7, 4, 0),
  (3, 1, '2026-09-06', 3, 6, 3, 0),
  (4, 1, '2026-09-06', 4, 5, 0, 1),
  (5, 2, '2026-09-12', 7, 1, 1, 1),
  (6, 2, '2026-09-12', 6, 8, 2, 1),
  (7, 2, '2026-09-13', 5, 2, 1, 0),
  (8, 2, '2026-09-13', 4, 3, 1, 0),
  (9, 3, '2026-09-19', 1, 6, 1, 0),
  (10, 3, '2026-09-19', 7, 5, 1, 2),
  (11, 3, '2026-09-20', 8, 4, 1, 1),
  (12, 3, '2026-09-20', 2, 3, 2, 3),
  (13, 4, '2026-09-26', 5, 1, 2, 1),
  (14, 4, '2026-09-26', 4, 6, 2, 2),
  (15, 4, '2026-09-27', 3, 7, 4, 0),
  (16, 4, '2026-09-27', 2, 8, 3, 0),
  (17, 5, '2026-10-03', 1, 4, 0, 0),
  (18, 5, '2026-10-03', 5, 3, 2, 3),
  (19, 5, '2026-10-04', 6, 2, 1, 0),
  (20, 5, '2026-10-04', 7, 8, 2, 0),
  (21, 6, '2026-10-10', 3, 1, 3, 1),
  (22, 6, '2026-10-10', 2, 4, 0, 1),
  (23, 6, '2026-10-11', 8, 5, 2, 1),
  (24, 6, '2026-10-11', 7, 6, 2, 0),
  (25, 7, '2026-10-17', 1, 2, 3, 1),
  (26, 7, '2026-10-17', 3, 8, 1, 1),
  (27, 7, '2026-10-18', 4, 7, 1, 1),
  (28, 7, '2026-10-18', 5, 6, 0, 1),
  (29, 8, '2026-10-24', 8, 1, 1, 3),
  (30, 8, '2026-10-24', 7, 2, 3, 2),
  (31, 8, '2026-10-25', 6, 3, 0, 0),
  (32, 8, '2026-10-25', 5, 4, 1, 2),
  (33, 9, '2026-10-31', 1, 7, 1, 0),
  (34, 9, '2026-10-31', 8, 6, 0, 1),
  (35, 9, '2026-11-01', 2, 5, 2, 1),
  (36, 9, '2026-11-01', 3, 4, 4, 0),
  (37, 10, '2026-11-07', 6, 1, 4, 3),
  (38, 10, '2026-11-07', 5, 7, 3, 1),
  (39, 10, '2026-11-08', 4, 8, 2, 1),
  (40, 10, '2026-11-08', 3, 2, 1, 0),
  (41, 11, '2026-11-14', 1, 5, 1, 0),
  (42, 11, '2026-11-14', 6, 4, 0, 0),
  (43, 11, '2026-11-15', 7, 3, 1, 1),
  (44, 11, '2026-11-15', 8, 2, 3, 2),
  (45, 12, '2026-11-21', 4, 1, 2, 0),
  (46, 12, '2026-11-21', 3, 5, 1, 2),
  (47, 12, '2026-11-22', 2, 6, 0, 1),
  (48, 12, '2026-11-22', 8, 7, 1, 3),
  (49, 13, '2026-11-28', 1, 3, 3, 0),
  (50, 13, '2026-11-28', 4, 2, 1, 0),
  (51, 13, '2026-11-29', 5, 8, 1, 3),
  (52, 13, '2026-11-29', 6, 7, 1, 1),
  (53, 14, '2026-12-05', 2, 1, NULL, NULL),
  (54, 14, '2026-12-05', 8, 3, NULL, NULL),
  (55, 14, '2026-12-06', 7, 4, NULL, NULL),
  (56, 14, '2026-12-06', 6, 5, NULL, NULL);

INSERT INTO gol (id, mac_id, oyuncu_id, dakika, penalti) VALUES
  (1, 1, 14, 24, 0),
  (2, 1, 16, 32, 0),
  (3, 1, 126, 53, 0),
  (4, 2, 24, 46, 0),
  (5, 2, 26, 52, 0),
  (6, 2, 29, 77, 0),
  (7, 2, 25, 79, 0),
  (8, 3, 42, 51, 0),
  (9, 3, 46, 69, 0),
  (10, 3, 48, 85, 0),
  (11, 4, 72, 18, 0),
  (12, 5, 108, 13, 0),
  (13, 5, 10, 64, 0),
  (14, 6, 91, 9, 0),
  (15, 6, 128, 61, 0),
  (16, 6, 93, 72, 0),
  (17, 7, 79, 50, 0),
  (18, 8, 62, 74, 0),
  (19, 9, 14, 19, 0),
  (20, 10, 78, 22, 0),
  (21, 10, 110, 40, 0),
  (22, 10, 80, 73, 0),
  (23, 11, 128, 8, 1),
  (24, 11, 56, 82, 0),
  (25, 12, 48, 1, 0),
  (26, 12, 48, 5, 0),
  (27, 12, 31, 66, 0),
  (28, 12, 32, 67, 0),
  (29, 12, 47, 92, 0),
  (30, 13, 76, 31, 1),
  (31, 13, 12, 48, 0),
  (32, 13, 78, 94, 0),
  (33, 14, 62, 11, 0),
  (34, 14, 92, 15, 0),
  (35, 14, 96, 17, 0),
  (36, 14, 57, 53, 0),
  (37, 15, 47, 2, 0),
  (38, 15, 48, 47, 0),
  (39, 15, 48, 86, 0),
  (40, 15, 45, 92, 0),
  (41, 16, 31, 11, 0),
  (42, 16, 27, 12, 0),
  (43, 16, 29, 62, 0),
  (44, 18, 48, 4, 1),
  (45, 18, 78, 13, 0),
  (46, 18, 48, 56, 0),
  (47, 18, 69, 66, 0),
  (48, 18, 45, 86, 0),
  (49, 19, 92, 71, 0),
  (50, 20, 106, 15, 0),
  (51, 20, 104, 67, 0),
  (52, 21, 38, 17, 0),
  (53, 21, 42, 35, 0),
  (54, 21, 12, 40, 0),
  (55, 21, 47, 92, 0),
  (56, 22, 63, 90, 0),
  (57, 23, 75, 22, 0),
  (58, 23, 128, 75, 0),
  (59, 23, 121, 91, 0),
  (60, 24, 107, 43, 0),
  (61, 24, 110, 77, 0),
  (62, 25, 13, 13, 0),
  (63, 25, 20, 58, 0),
  (64, 25, 3, 69, 0),
  (65, 25, 8, 81, 0),
  (66, 26, 41, 39, 0),
  (67, 26, 127, 91, 0),
  (68, 27, 62, 52, 0),
  (69, 27, 108, 89, 0),
  (70, 28, 96, 69, 0),
  (71, 29, 128, 43, 0),
  (72, 29, 16, 65, 0),
  (73, 29, 11, 65, 1),
  (74, 29, 14, 71, 0),
  (75, 30, 107, 9, 0),
  (76, 30, 31, 19, 0),
  (77, 30, 110, 36, 0),
  (78, 30, 32, 41, 0),
  (79, 30, 111, 72, 0),
  (80, 32, 78, 42, 0),
  (81, 32, 61, 55, 0),
  (82, 32, 61, 76, 0),
  (83, 33, 13, 6, 0),
  (84, 34, 96, 23, 0),
  (85, 35, 25, 42, 0),
  (86, 35, 73, 46, 0),
  (87, 35, 31, 58, 0),
  (88, 36, 48, 46, 0),
  (89, 36, 43, 73, 0),
  (90, 36, 48, 90, 0),
  (91, 36, 43, 95, 0),
  (92, 37, 94, 12, 1),
  (93, 37, 91, 26, 0),
  (94, 37, 96, 26, 0),
  (95, 37, 94, 33, 0),
  (96, 37, 15, 43, 0),
  (97, 37, 16, 67, 0),
  (98, 37, 14, 96, 0),
  (99, 38, 75, 61, 0),
  (100, 38, 112, 63, 0),
  (101, 38, 78, 81, 0),
  (102, 38, 68, 89, 0),
  (103, 39, 62, 16, 0),
  (104, 39, 122, 23, 0),
  (105, 39, 56, 50, 0),
  (106, 40, 42, 22, 0),
  (107, 41, 13, 70, 1),
  (108, 43, 47, 24, 0),
  (109, 43, 109, 32, 0),
  (110, 44, 32, 12, 1),
  (111, 44, 31, 12, 0),
  (112, 44, 127, 36, 0),
  (113, 44, 125, 94, 0),
  (114, 44, 126, 96, 0),
  (115, 45, 63, 29, 0),
  (116, 45, 54, 66, 0),
  (117, 46, 79, 34, 0),
  (118, 46, 48, 72, 1),
  (119, 46, 79, 81, 0),
  (120, 47, 95, 45, 0),
  (121, 48, 110, 12, 0),
  (122, 48, 107, 14, 0),
  (123, 48, 109, 47, 0),
  (124, 48, 126, 85, 0),
  (125, 49, 15, 8, 0),
  (126, 49, 14, 72, 0),
  (127, 49, 16, 94, 0),
  (128, 50, 61, 65, 1),
  (129, 51, 128, 24, 0),
  (130, 51, 80, 43, 0),
  (131, 51, 128, 69, 0),
  (132, 51, 127, 91, 0),
  (133, 52, 111, 49, 0),
  (134, 52, 91, 50, 0);

-- @sorgular
-- @sorgu Puan durumu (görünüm)
SELECT * FROM puan_durumu;

-- @sorgu Gol krallığı
SELECT o.ad || ' ' || o.soyad AS oyuncu, t.ad AS takim, o.mevki, COUNT(*) AS gol, SUM(g.penalti) AS penalti
FROM gol g
JOIN oyuncu o ON o.id = g.oyuncu_id
JOIN takim t ON t.id = o.takim_id
GROUP BY o.id
ORDER BY gol DESC, penalti
LIMIT 10;

-- @sorgu Bir haftanın sonuçları (hafta numarasını değiştir)
SELECT m.tarih, e.ad AS ev_sahibi, m.ev_gol || ' - ' || m.dep_gol AS skor, d.ad AS deplasman
FROM mac m
JOIN takim e ON e.id = m.ev_takim_id
JOIN takim d ON d.id = m.dep_takim_id
WHERE m.hafta = 13
ORDER BY m.tarih;

-- @sorgu En farklı biten 5 maç
SELECT m.hafta, e.ad AS ev_sahibi, m.ev_gol || ' - ' || m.dep_gol AS skor, d.ad AS deplasman, ABS(m.ev_gol - m.dep_gol) AS fark
FROM mac m
JOIN takim e ON e.id = m.ev_takim_id
JOIN takim d ON d.id = m.dep_takim_id
WHERE m.ev_gol IS NOT NULL
ORDER BY fark DESC, m.ev_gol + m.dep_gol DESC
LIMIT 5;

-- @sorgu Ev sahibi avantajı var mı?
SELECT SUM(ev_gol > dep_gol) AS ev_kazandi, SUM(ev_gol = dep_gol) AS berabere, SUM(ev_gol < dep_gol) AS deplasman_kazandi,
       ROUND(AVG(ev_gol), 2) AS ev_gol_ort, ROUND(AVG(dep_gol), 2) AS dep_gol_ort
FROM mac
WHERE ev_gol IS NOT NULL;

-- @sorgu Gollerin dakikalara dağılımı
SELECT CASE
         WHEN dakika <= 15 THEN '01-15' WHEN dakika <= 30 THEN '16-30' WHEN dakika <= 45 THEN '31-45'
         WHEN dakika <= 60 THEN '46-60' WHEN dakika <= 75 THEN '61-75' WHEN dakika <= 90 THEN '76-90' ELSE '90+'
       END AS aralik, COUNT(*) AS gol
FROM gol
GROUP BY aralik
ORDER BY aralik;

-- @sorgu Takımların yaş ortalaması
SELECT t.ad, COUNT(*) AS oyuncu,
       ROUND(AVG((julianday('now') - julianday(o.dogum_tarihi)) / 365.25), 1) AS yas_ortalamasi
FROM oyuncu o
JOIN takim t ON t.id = o.takim_id
GROUP BY t.id
ORDER BY yas_ortalamasi;

-- @sorgu Hiç gol atamamış forvetler
SELECT o.ad || ' ' || o.soyad AS oyuncu, t.ad AS takim, o.forma_no
FROM oyuncu o
JOIN takim t ON t.id = o.takim_id
LEFT JOIN gol g ON g.oyuncu_id = o.id
WHERE o.mevki = 'forvet' AND g.id IS NULL;

-- @sorgu Oynanmamış maçlar (fikstür)
SELECT m.hafta, m.tarih, e.ad AS ev_sahibi, d.ad AS deplasman
FROM mac m
JOIN takim e ON e.id = m.ev_takim_id
JOIN takim d ON d.id = m.dep_takim_id
WHERE m.ev_gol IS NULL
ORDER BY m.tarih;
