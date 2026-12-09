-- ============================================================
-- p11_subquery_kopma_25430031.sql
-- Praktikum Basis Data - Pertemuan 11 (Subquery dan operasi himpunan)
-- Nama : Deni Maulana Saputra    NIM : 25430031
-- Basis data : kopma_031 (data dari kopma_data_lanjutan_25430031.sql)
-- Catatan data: berkas dosen kopma_data_lanjutan.sql tidak tersedia, jadi
--   memakai data pengganti buatan sendiri. Angka di buku (misalnya "enam
--   barang dipimpin Kopi Susu Kaleng", anggota A-0459 dan A-0466 yang tidak
--   pernah belanja, dan Wafer Cokelat yang dibeli tetapi belum terjual) dapat
--   berbeda dari hasil di sini. Untuk bagian EXCEPT dipakai satu barang uji
--   yang ditambahkan lalu dihapus lagi.
-- Semua kueri hanya SELECT, kecuali baris uji yang dibersihkan di akhir.
-- ============================================================

USE kopma_031;

-- ------------------------------------------------------------
-- Q1 | D.1 | Subquery skalar | Barang yang harganya di atas rata-rata semua barang
-- Harapan: rata-rata harga 4333.33 (52000 / 12), jadi 7 baris:
--          ATK-002 Buku Tulis 58 (6500), MKN-003 Mi Instan Cup (6000),
--          lalu tiga barang 5000 (ATK-005, MNM-002, MKN-001) dan dua barang 4500
--          (ATK-001, MKN-004). Dipimpin Buku Tulis 58.
-- ------------------------------------------------------------
SELECT kode_barang, nama_barang, harga_jual_barang
FROM barang
WHERE harga_jual_barang > (SELECT AVG(harga_jual_barang) FROM barang)
ORDER BY harga_jual_barang DESC, kode_barang;

-- ------------------------------------------------------------
-- Q2a | D.2 | Cara 1 | NOT IN, anggota yang tidak pernah berbelanja
-- Harapan: 0 baris (jebakan). penjualan.id_anggota berisi NULL untuk pembeli
--          umum, sehingga NOT IN tidak pernah bernilai benar.
-- ------------------------------------------------------------
SELECT no_anggota, nama_anggota FROM anggota
WHERE id_anggota NOT IN (SELECT id_anggota FROM penjualan);

-- ------------------------------------------------------------
-- Q2b | D.2 | Cara 2 | NOT EXISTS (subquery berkorelasi)
-- Harapan: sama dengan anggota yang tidak punya satu pun nota. Jumlah barisnya
--          lebih dari 0, dan baris-baris itulah yang tidak muncul di Q2a.
-- ------------------------------------------------------------
SELECT a.no_anggota, a.nama_anggota, a.status_anggota
FROM anggota a
WHERE NOT EXISTS (SELECT 1 FROM penjualan p WHERE p.id_anggota = a.id_anggota);

-- ------------------------------------------------------------
-- Q2c | Titik Analisis 1 | Cara 1 diperbaiki tanpa mengganti NOT IN
-- Baris NULL disaring di dalam subquery, sehingga daftar tidak lagi mengandung NULL.
-- Harapan: hasilnya sama persis dengan Q2b.
-- ------------------------------------------------------------
SELECT no_anggota, nama_anggota FROM anggota
WHERE id_anggota NOT IN (SELECT id_anggota FROM penjualan WHERE id_anggota IS NOT NULL);

-- ------------------------------------------------------------
-- Q3 | D.3 | Tabel turunan | Rata-rata total per nota
-- Harapan: 1 baris -> rata_nota = 15980 (omzet 1198500 dibagi 75 nota).
-- ------------------------------------------------------------
SELECT ROUND(AVG(t.total), 0) AS rata_nota
FROM (SELECT d.id_penjualan,
             SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS total
      FROM detail_penjualan d
      GROUP BY d.id_penjualan) AS t;

-- ------------------------------------------------------------
-- Q3b | Titik Analisis 2 | Versi yang salah: rata-rata per baris detail
-- Harapan: 1 baris -> sekitar 7444.10 (omzet 1198500 dibagi 161 baris detail).
--          Ini rata-rata nilai satu baris detail, bukan rata-rata per nota.
-- ------------------------------------------------------------
SELECT AVG(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS rata_baris_detail
FROM detail_penjualan d;

-- ------------------------------------------------------------
-- Q4a | D.4 | INTERSECT | Barang yang pernah dibeli dari pemasok DAN pernah terjual
-- Harapan: barang yang muncul di kedua tabel; jumlah barisnya 12 bila semua
--          barang sudah pernah terjual.
-- ------------------------------------------------------------
SELECT id_barang FROM detail_pembelian
INTERSECT
SELECT id_barang FROM detail_penjualan
ORDER BY id_barang;

-- ------------------------------------------------------------
-- Persiapan EXCEPT: tambah barang uji yang dibeli dari pemasok tetapi belum terjual
-- (pada data pengganti semua barang sudah pernah terjual). Dihapus di akhir.
-- ------------------------------------------------------------
INSERT INTO barang (id_barang, kode_barang, nama_barang, kategori_barang,
                    harga_jual_barang, stok_barang, stok_min_barang)
VALUES (13, 'MKN-005', 'Cokelat Batang', 'makanan', 6000, 20, 10);
INSERT INTO detail_pembelian (id_pembelian, id_barang, qty_detail_pembelian, harga_beli_detail_pembelian)
VALUES (4, 13, 12, 4000);

-- ------------------------------------------------------------
-- Q4b | D.4 | EXCEPT | Barang yang dibeli dari pemasok tetapi belum pernah terjual
-- Harapan: 1 baris -> id_barang 13 (MKN-005 Cokelat Batang).
-- ------------------------------------------------------------
SELECT id_barang FROM detail_pembelian
EXCEPT
SELECT id_barang FROM detail_penjualan;

-- Q4c | Titik Analisis 3 | Hasil yang sama dengan LEFT JOIN dari Pertemuan 10
-- Harapan: 1 baris -> MKN-005 (id_barang 13).
SELECT b.id_barang, b.kode_barang, b.nama_barang
FROM barang b
JOIN detail_pembelian dp ON dp.id_barang = b.id_barang
LEFT JOIN detail_penjualan d ON d.id_barang = b.id_barang
WHERE d.id_barang IS NULL
GROUP BY b.id_barang, b.kode_barang, b.nama_barang;

-- Bersihkan data uji (anak dulu, induk belakangan)
DELETE FROM detail_pembelian WHERE id_barang = 13;
DELETE FROM barang WHERE kode_barang = 'MKN-005';

-- ------------------------------------------------------------
-- Latihan E.1 | Tiga versi yang setara dengan Q4a (INTERSECT, IN, EXISTS)
-- Harapan: ketiganya menghasilkan baris yang sama dengan Q4a.
-- ------------------------------------------------------------
SELECT DISTINCT dp.id_barang
FROM detail_pembelian dp
WHERE dp.id_barang IN (SELECT id_barang FROM detail_penjualan)
ORDER BY dp.id_barang;

SELECT DISTINCT dp.id_barang
FROM detail_pembelian dp
WHERE EXISTS (SELECT 1 FROM detail_penjualan d WHERE d.id_barang = dp.id_barang)
ORDER BY dp.id_barang;

-- ------------------------------------------------------------
-- Latihan E.2 | Kontak gabungan anggota dan pemasok dengan UNION ALL
-- Harapan: 15 baris (12 anggota dan 3 pemasok), urut menurut nama.
--          Nomor HP yang kosong (A-0459) ditampilkan sebagai "-".
-- ------------------------------------------------------------
SELECT nama_anggota AS nama, IFNULL(no_hp_anggota, '-') AS kontak, 'anggota' AS jenis
FROM anggota
UNION ALL
SELECT nama_pemasok, telepon_pemasok, 'pemasok'
FROM pemasok
ORDER BY nama;
