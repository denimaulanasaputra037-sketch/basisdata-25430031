-- ============================================================
-- p11_subquery_25430031.sql
-- Milestone Proyek 11 - Kueri analitis Perpustakaan Happy Reading
-- Nama : Deni Maulana Saputra    NIM : 25430031
-- Basis data : perpus_031 (data dari p06_data_25430031.sql)
-- Setiap kueri diberi komentar: kode KI, pertanyaan sehari-hari, jenis kueri,
-- dan hasil yang diharapkan (dihitung dari isi p06_data sebelum dijalankan).
-- Semua kueri hanya SELECT, jadi aman dijalankan berulang kali.
--
-- VARIASI YANG DIMINTA MODUL 11
--   Subquery skalar     S1
--   NOT EXISTS          S2 (dan pembandingnya S2b NOT IN serta S2c LEFT JOIN)
--   Tabel turunan       S3
--   Operasi himpunan    S4 (INTERSECT) dan S5 (EXCEPT)
--
-- UJI JEBAKAN NOT IN PADA DATA PROYEK
--   Kolom kunci tamu proyek (peminjaman.no_anggota, detail_peminjaman.kode_buku,
--   dan lainnya) semuanya NOT NULL, jadi daftar subquery tidak pernah berisi NULL
--   dan NOT IN aman (lihat S2b). Server menolak NULL dengan galat 1048; kasus
--   ujinya ada di bagian bawah berkas ini (dijalankan terpisah).
-- ============================================================

USE perpus_031;

-- ------------------------------------------------------------
-- S1 | KI-02 dan KI-03 | Subquery skalar | Buku apa yang stoknya di bawah
--      rata-rata stok semua buku?
-- Harapan: rata-rata stok 17.5 (210 / 12), jadi 6 baris urut dari stok terkecil:
--          BK007 (15), BK001 (16), BK009 (16), BK003 (17), BK008 (17), BK012 (17).
-- ------------------------------------------------------------
SELECT kode_buku, judul_buku, stok_buku
FROM buku
WHERE stok_buku < (SELECT AVG(stok_buku) FROM buku)
ORDER BY stok_buku, kode_buku;

-- ------------------------------------------------------------
-- S2 | KI-01 | NOT EXISTS (subquery berkorelasi) | Anggota mana yang belum
--      pernah meminjam?
-- Harapan: 2 baris -> AG007 Dinda Kartika dan AG008 Reza Firmansyah (Nonaktif).
-- ------------------------------------------------------------
SELECT a.no_anggota, a.nama_anggota, a.status_anggota
FROM anggota a
WHERE NOT EXISTS (SELECT 1 FROM peminjaman p WHERE p.no_anggota = a.no_anggota)
ORDER BY a.no_anggota;

-- S2b | Versi NOT IN untuk kebutuhan yang sama
-- Harapan: hasil sama dengan S2 (2 baris). Aman karena peminjaman.no_anggota NOT NULL.
SELECT no_anggota, nama_anggota, status_anggota
FROM anggota
WHERE no_anggota NOT IN (SELECT no_anggota FROM peminjaman)
ORDER BY no_anggota;

-- S2c | Versi JOIN (LEFT JOIN dari Pertemuan 10) untuk kebutuhan yang sama
-- Harapan: hasil sama dengan S2 (2 baris).
SELECT a.no_anggota, a.nama_anggota, a.status_anggota
FROM anggota a
LEFT JOIN peminjaman p ON p.no_anggota = a.no_anggota
WHERE p.no_peminjaman IS NULL
ORDER BY a.no_anggota;

-- ------------------------------------------------------------
-- S3 | Tabel turunan | Berapa rata-rata jumlah buku per peminjaman?
-- Jumlah buku per peminjaman dihitung dulu di tabel turunan, baru dirata-ratakan.
-- Harapan: 1 baris -> 1.98 (99 baris detail dibagi 50 peminjaman).
-- ------------------------------------------------------------
SELECT ROUND(AVG(t.jumlah), 2) AS rata_buku_per_peminjaman
FROM (SELECT no_peminjaman, COUNT(*) AS jumlah
      FROM detail_peminjaman
      GROUP BY no_peminjaman) AS t;

-- ------------------------------------------------------------
-- S4 | KI-05 | INTERSECT | Anggota yang pernah meminjam DAN pernah terlambat
-- Harapan: 3 baris -> AG002, AG004, AG006.
-- ------------------------------------------------------------
SELECT no_anggota FROM peminjaman
INTERSECT
SELECT p.no_anggota
FROM pengembalian g
JOIN peminjaman p ON p.no_peminjaman = g.no_peminjaman
WHERE g.tgl_pengembalian > p.tgl_jatuh_tempo
ORDER BY no_anggota;

-- ------------------------------------------------------------
-- S5 | EXCEPT | Anggota yang pernah meminjam tetapi TIDAK pernah terlambat
-- Harapan: 3 baris -> AG001, AG003, AG005 (enam peminjam dikurangi AG002, AG004, AG006).
-- ------------------------------------------------------------
SELECT no_anggota FROM peminjaman
EXCEPT
SELECT p.no_anggota
FROM pengembalian g
JOIN peminjaman p ON p.no_peminjaman = g.no_peminjaman
WHERE g.tgl_pengembalian > p.tgl_jatuh_tempo
ORDER BY no_anggota;

-- ------------------------------------------------------------
-- S6 | UNION ALL | Daftar nama anggota dan petugas dalam satu daftar
-- Harapan: 13 baris (8 anggota dan 5 petugas), urut menurut nama.
-- ------------------------------------------------------------
SELECT nama_anggota AS nama, no_anggota AS kode, 'anggota' AS jenis FROM anggota
UNION ALL
SELECT nama_petugas, id_petugas, 'petugas' FROM petugas
ORDER BY nama;

-- ============================================================
-- KASUS UJI JEBAKAN NOT IN (JANGAN dijalankan bersama berkas ini; sengaja galat).
-- Jalankan sendiri di tab SQL, lalu foto hasilnya.
-- Harapan: ERROR 1048 Column 'no_anggota' cannot be null. Karena kolom itu NOT NULL,
--          daftar subquery pada S2b tidak pernah berisi NULL, sehingga NOT IN aman.
-- ============================================================
-- INSERT INTO peminjaman VALUES ('PM099','2026-10-13','2026-10-17','PT001',NULL);
