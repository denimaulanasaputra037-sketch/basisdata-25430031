-- ============================================================
-- p12_cte_window_kopma_25430031.sql
-- Praktikum Basis Data - Pertemuan 12 (CTE dan window function)
-- Nama : Deni Maulana Saputra    NIM : 25430031
-- Basis data : kopma_031 (data dari kopma_data_lanjutan_25430031.sql)
-- Catatan data: berkas dosen tidak tersedia, jadi memakai data pengganti buatan
--   sendiri. Peringkat 1 tiap kategori dan angka kumulatif dapat berbeda dari
--   contoh di buku (Keripik Singkong dan Kopi Susu Kaleng, kumulatif Rp64.000).
-- Semua kueri hanya SELECT.
-- ============================================================

USE kopma_031;

-- ------------------------------------------------------------
-- Q1 | D.1 | CTE + RANK | Peringkat omzet barang di setiap kategori
-- Harapan: 12 baris (semua barang), urut per kategori. Peringkat 1 tiap kategori
--          (ATK, makanan, minuman) adalah barang dengan omzet terbesar di kategorinya.
-- ------------------------------------------------------------
WITH omzet_barang AS (
  SELECT b.kategori_barang, b.nama_barang,
         SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS omzet
  FROM detail_penjualan d
  JOIN barang b ON b.id_barang = d.id_barang
  GROUP BY b.id_barang, b.kategori_barang, b.nama_barang)
SELECT kategori_barang, nama_barang, omzet,
       RANK() OVER (PARTITION BY kategori_barang ORDER BY omzet DESC) AS peringkat
FROM omzet_barang
ORDER BY kategori_barang, peringkat;

-- ------------------------------------------------------------
-- Q1b | Titik Analisis 1 | Hanya peringkat 1 per kategori (CTE kedua)
-- WHERE peringkat = 1 tidak bisa di kueri yang sama karena window function
-- dievaluasi setelah WHERE (galat 1054), jadi disaring di kueri luar.
-- Harapan: 3 baris, satu barang teratas untuk ATK, makanan, dan minuman.
-- ------------------------------------------------------------
WITH omzet_barang AS (
  SELECT b.kategori_barang, b.nama_barang,
         SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS omzet
  FROM detail_penjualan d
  JOIN barang b ON b.id_barang = d.id_barang
  GROUP BY b.id_barang, b.kategori_barang, b.nama_barang),
berperingkat AS (
  SELECT kategori_barang, nama_barang, omzet,
         RANK() OVER (PARTITION BY kategori_barang ORDER BY omzet DESC) AS peringkat
  FROM omzet_barang)
SELECT kategori_barang, nama_barang, omzet
FROM berperingkat
WHERE peringkat = 1
ORDER BY kategori_barang;

-- ------------------------------------------------------------
-- Q2 | D.2 | CTE rekursif | Tanggal 1-14 Oktober yang tidak punya nota
-- Harapan: minimal 4 dan 11 Oktober (hari Minggu, Kopma tutup). Tanggal lain
--          yang muncul adalah hari buka tanpa penjualan.
-- ------------------------------------------------------------
WITH RECURSIVE kalender AS (
  SELECT DATE('2026-10-01') AS tgl_kalender
  UNION ALL
  SELECT tgl_kalender + INTERVAL 1 DAY FROM kalender WHERE tgl_kalender < '2026-10-14')
SELECT k.tgl_kalender, COUNT(p.id_penjualan) AS nota
FROM kalender k
LEFT JOIN penjualan p ON DATE(p.tgl_penjualan) = k.tgl_kalender
GROUP BY k.tgl_kalender
HAVING nota = 0;

-- Q2b | Titik Analisis 2 | Membedakan "tutup" dari "buka tetapi tidak ada penjualan"
-- DAYOFWEEK: 1 = Minggu. Harapan: 4 dan 11 Oktober berlabel "tutup (Minggu)".
WITH RECURSIVE kalender AS (
  SELECT DATE('2026-10-01') AS tgl_kalender
  UNION ALL
  SELECT tgl_kalender + INTERVAL 1 DAY FROM kalender WHERE tgl_kalender < '2026-10-14')
SELECT k.tgl_kalender, COUNT(p.id_penjualan) AS nota,
       IF(DAYOFWEEK(k.tgl_kalender) = 1, 'tutup (Minggu)', 'buka tanpa penjualan') AS keterangan
FROM kalender k
LEFT JOIN penjualan p ON DATE(p.tgl_penjualan) = k.tgl_kalender
GROUP BY k.tgl_kalender
HAVING nota = 0;

-- ------------------------------------------------------------
-- Q3 | D.3 | SUM() OVER dan LAG | Omzet harian 1-10 Oktober, kumulatif, selisih
-- Harapan: satu baris per hari yang ada penjualan. Selisih baris pertama NULL.
--          Kumulatif baris terakhir = jumlah omzet 1-10 Oktober.
--          Selisih membandingkan dengan hari PENJUALAN sebelumnya, bukan kemarin.
-- ------------------------------------------------------------
WITH harian AS (
  SELECT DATE(p.tgl_penjualan) AS tanggal,
         SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS omzet
  FROM penjualan p
  JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan
  WHERE p.tgl_penjualan >= '2026-10-01' AND p.tgl_penjualan < '2026-10-11'
  GROUP BY DATE(p.tgl_penjualan))
SELECT tanggal, omzet,
       SUM(omzet) OVER (ORDER BY tanggal) AS kumulatif,
       omzet - LAG(omzet) OVER (ORDER BY tanggal) AS selisih
FROM harian;

-- ------------------------------------------------------------
-- Latihan E.1 | ROW_NUMBER | Satu nota dengan belanja terbesar untuk tiap anggota
-- Harapan: satu baris per anggota yang pernah berbelanja (nota pembeli umum tidak
--          ikut). Jika dua nota sama besar, hanya satu yang dipilih.
-- ------------------------------------------------------------
WITH total_nota AS (
  SELECT p.id_anggota, p.no_nota_penjualan,
         SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS total
  FROM penjualan p
  JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan
  WHERE p.id_anggota IS NOT NULL
  GROUP BY p.id_penjualan, p.id_anggota, p.no_nota_penjualan),
urut AS (
  SELECT id_anggota, no_nota_penjualan, total,
         ROW_NUMBER() OVER (PARTITION BY id_anggota ORDER BY total DESC, no_nota_penjualan) AS rn
  FROM total_nota)
SELECT a.no_anggota, a.nama_anggota, u.no_nota_penjualan, u.total
FROM urut u
JOIN anggota a ON a.id_anggota = u.id_anggota
WHERE u.rn = 1
ORDER BY u.total DESC;

-- ------------------------------------------------------------
-- Latihan E.2 | SUM() OVER (PARTITION BY bulan) | Pangsa omzet kategori per bulan
-- Harapan: untuk tiap bulan (2026-09 dan 2026-10), persen ketiga kategori berjumlah 100.
-- ------------------------------------------------------------
WITH omzet_kategori AS (
  SELECT DATE_FORMAT(p.tgl_penjualan, '%Y-%m') AS bulan, b.kategori_barang,
         SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS omzet
  FROM penjualan p
  JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan
  JOIN barang b ON b.id_barang = d.id_barang
  GROUP BY DATE_FORMAT(p.tgl_penjualan, '%Y-%m'), b.kategori_barang)
SELECT bulan, kategori_barang, omzet,
       ROUND(100 * omzet / SUM(omzet) OVER (PARTITION BY bulan), 1) AS persen
FROM omzet_kategori
ORDER BY bulan, persen DESC;
