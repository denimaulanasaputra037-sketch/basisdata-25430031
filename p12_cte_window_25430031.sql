-- ============================================================
-- p12_cte_window_25430031.sql
-- Milestone Proyek 12 - Laporan peringkat dan tren Perpustakaan Happy Reading
-- Nama : Deni Maulana Saputra    NIM : 25430031
-- Basis data : perpus_031 (data dari p06_data_25430031.sql)
-- Setiap laporan memakai CTE bernama yang menjelaskan maknanya, dan diberi
-- komentar: KI atau kebutuhan, jenis laporan, dan hasil yang diharapkan
-- (dihitung dari isi p06_data sebelum dijalankan). Semua hanya SELECT.
--
-- PILIHAN FUNGSI PERINGKAT
--   W1 memakai DENSE_RANK: buku dengan jumlah pinjam sama berbagi peringkat
--      dan peringkat berikutnya tidak melompat (peringkat "tanpa lompatan").
--   W5 memakai ROW_NUMBER: butuh tepat satu baris per anggota (peminjaman terakhir).
--   RANK tidak dipakai di sini karena lompatan peringkat tidak berguna untuk
--      laporan perpustakaan ini.
-- ============================================================

USE perpus_031;

-- ------------------------------------------------------------
-- W1 | KI-02 | Peringkat per kelompok | Buku apa yang paling sering dipinjam
--      pada setiap dasawarsa terbit?
-- Harapan: 12 baris. Peringkat 1: 1980 = BK002 (6 kali), 2000 = BK009 (8),
--          2010 = BK012 (12), 2020 = BK007 (10). Pada 2010, BK004 dan BK008
--          sama-sama 11 kali sehingga berbagi peringkat 2, lalu BK005 peringkat 3
--          (DENSE_RANK tidak melompat).
-- ------------------------------------------------------------
WITH pinjam_per_buku AS (
  SELECT b.kode_buku, b.judul_buku,
         FLOOR(b.tahun_terbit / 10) * 10 AS dasawarsa,
         COUNT(*) AS kali_dipinjam
  FROM buku b
  JOIN detail_peminjaman d ON d.kode_buku = b.kode_buku
  GROUP BY b.kode_buku, b.judul_buku, FLOOR(b.tahun_terbit / 10) * 10)
SELECT dasawarsa, kode_buku, judul_buku, kali_dipinjam,
       DENSE_RANK() OVER (PARTITION BY dasawarsa ORDER BY kali_dipinjam DESC) AS peringkat
FROM pinjam_per_buku
ORDER BY dasawarsa, peringkat, kode_buku;

-- ------------------------------------------------------------
-- W2 | Total berjalan | Berapa peminjaman per hari, dan kumulatifnya?
-- Harapan: 6 baris -> 5 Okt: 9 (kumulatif 9), 6 Okt: 9 (18), 7 Okt: 9 (27),
--          8 Okt: 8 (35), 9 Okt: 8 (43), 12 Okt: 7 (50).
-- ------------------------------------------------------------
WITH peminjaman_harian AS (
  SELECT tgl_peminjaman AS tanggal, COUNT(*) AS jumlah
  FROM peminjaman
  GROUP BY tgl_peminjaman)
SELECT tanggal, jumlah,
       SUM(jumlah) OVER (ORDER BY tanggal) AS kumulatif
FROM peminjaman_harian;

-- ------------------------------------------------------------
-- W3 | Perubahan antarperiode (LAG) | Naik atau turun dibanding hari peminjaman
--      sebelumnya?
-- Harapan: 6 baris, selisih -> 5 Okt: NULL, 6 Okt: 0, 7 Okt: 0, 8 Okt: -1,
--          9 Okt: 0, 12 Okt: -1. Baris pertama NULL karena belum ada hari sebelumnya.
-- ------------------------------------------------------------
WITH peminjaman_harian AS (
  SELECT tgl_peminjaman AS tanggal, COUNT(*) AS jumlah
  FROM peminjaman
  GROUP BY tgl_peminjaman)
SELECT tanggal, jumlah,
       jumlah - LAG(jumlah) OVER (ORDER BY tanggal) AS selisih
FROM peminjaman_harian;

-- ------------------------------------------------------------
-- W4 | CTE rekursif | Tanggal 5-14 Oktober berapa yang tidak ada peminjaman?
-- Harapan: 4 baris -> 2026-10-10 (Sabtu), 2026-10-11 (Minggu),
--          2026-10-13 (Selasa), 2026-10-14 (Rabu), masing-masing 0 peminjaman.
-- ------------------------------------------------------------
WITH RECURSIVE kalender_perpustakaan AS (
  SELECT DATE('2026-10-05') AS tgl_kalender
  UNION ALL
  SELECT tgl_kalender + INTERVAL 1 DAY
  FROM kalender_perpustakaan
  WHERE tgl_kalender < '2026-10-14')
SELECT k.tgl_kalender, DAYOFWEEK(k.tgl_kalender) AS hari_ke,
       COUNT(p.no_peminjaman) AS peminjaman
FROM kalender_perpustakaan k
LEFT JOIN peminjaman p ON p.tgl_peminjaman = k.tgl_kalender
GROUP BY k.tgl_kalender
HAVING peminjaman = 0;

-- ------------------------------------------------------------
-- W5 | KI-01 | ROW_NUMBER | Peminjaman terakhir tiap anggota
-- Harapan: 6 baris (anggota Aktif yang pernah meminjam), semuanya 12 Oktober 2026:
--          AG001 = PM049, AG002 = PM050, AG003 = PM045, AG004 = PM046,
--          AG005 = PM047, AG006 = PM048.
-- ------------------------------------------------------------
WITH peminjaman_berurut AS (
  SELECT no_anggota, no_peminjaman, tgl_peminjaman,
         ROW_NUMBER() OVER (PARTITION BY no_anggota
                            ORDER BY tgl_peminjaman DESC, no_peminjaman DESC) AS urutan
  FROM peminjaman)
SELECT no_anggota, no_peminjaman, tgl_peminjaman
FROM peminjaman_berurut
WHERE urutan = 1
ORDER BY no_anggota;
