-- ============================================================
-- p10_join_kopma_25430031.sql
-- Praktikum Basis Data - Pertemuan 10 (JOIN)
-- Nama : Deni Maulana Saputra    NIM : 25430031
-- Basis data : kopma_031 (data dari kopma_data_lanjutan_25430031.sql)
-- Catatan data: berkas dosen kopma_data_lanjutan.sql tidak tersedia, jadi
--   memakai data pengganti buatan sendiri. Angka di buku (misalnya Roti
--   Cokelat 18 dan Wafer Cokelat belum terjual) dapat berbeda dari hasil di
--   sini. Karena itu, bagian barang tak laku memakai satu barang uji yang
--   ditambahkan lalu dihapus lagi.
-- Setiap JOIN mengikuti garis relasi di ERD Kopma (Pertemuan 3).
-- Semua kueri dijalankan dengan ONLY_FULL_GROUP_BY aktif.
-- ============================================================

USE kopma_031;
SET SESSION sql_mode = CONCAT(@@sql_mode, ',ONLY_FULL_GROUP_BY');

-- ------------------------------------------------------------
-- Q1 | D.1 | KI-02 | INNER JOIN | Lima barang terlaris pada Oktober 2026
-- Jalur ERD: barang <- detail_penjualan -> penjualan
-- Harapan: 5 baris, urut dari qty terjual terbanyak ke terkecil. ☑
-- ------------------------------------------------------------
SELECT b.kode_barang, b.nama_barang, SUM(d.qty_detail_penjualan) AS terjual
FROM detail_penjualan d
JOIN barang    b ON b.id_barang    = d.id_barang
JOIN penjualan p ON p.id_penjualan = d.id_penjualan
WHERE p.tgl_penjualan >= '2026-10-01' AND p.tgl_penjualan < '2026-11-01'
GROUP BY b.id_barang, b.kode_barang, b.nama_barang
ORDER BY terjual DESC
LIMIT 5;

-- ------------------------------------------------------------
-- Q1b | Titik Analisis 1 | KI-02 dan KI-03 | Barang terlaris Oktober beserta
--       stok dan batas minimumnya, supaya gudang tahu mana yang harus dipesan
-- Jalur ERD: sama dengan Q1
-- Harapan: 5 baris sama seperti Q1, ditambah stok_barang dan stok_min_barang.
--          Kolom "saran" berisi PESAN ULANG bila stok di bawah minimum.
-- ------------------------------------------------------------
SELECT b.kode_barang, b.nama_barang, SUM(d.qty_detail_penjualan) AS terjual,
       b.stok_barang, b.stok_min_barang,
       IF(b.stok_barang < b.stok_min_barang, 'PESAN ULANG', 'aman') AS saran
FROM detail_penjualan d
JOIN barang    b ON b.id_barang    = d.id_barang
JOIN penjualan p ON p.id_penjualan = d.id_penjualan
WHERE p.tgl_penjualan >= '2026-10-01' AND p.tgl_penjualan < '2026-11-01'
GROUP BY b.id_barang, b.kode_barang, b.nama_barang, b.stok_barang, b.stok_min_barang
ORDER BY terjual DESC
LIMIT 5;

-- ------------------------------------------------------------
-- Q2 | D.2 | KI-04 | JOIN tiga tabel | Lima anggota dengan belanja terbesar
-- Jalur ERD: anggota <- penjualan <- detail_penjualan
-- Harapan: 5 baris, urut dari belanja terbesar. Kolom nota memakai
--          COUNT(DISTINCT) supaya satu nota tidak dihitung berkali-kali.
-- ------------------------------------------------------------
SELECT a.no_anggota, a.nama_anggota,
       COUNT(DISTINCT p.id_penjualan) AS nota,
       SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS belanja
FROM anggota a
JOIN penjualan p        ON p.id_anggota   = a.id_anggota
JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan
GROUP BY a.id_anggota, a.no_anggota, a.nama_anggota
ORDER BY belanja DESC
LIMIT 5;

-- ------------------------------------------------------------
-- D.3 | Persiapan LEFT JOIN: tambah satu barang uji yang belum pernah terjual
--       (pada data pengganti semua barang sudah pernah terjual). Dihapus lagi di bagian akhir.
-- ------------------------------------------------------------
INSERT INTO barang (id_barang, kode_barang, nama_barang, kategori_barang,
                    harga_jual_barang, stok_barang, stok_min_barang)
VALUES (13, 'MKN-005', 'Cokelat Batang', 'makanan', 6000, 20, 10);

-- ------------------------------------------------------------
-- Q3 | D.3 | LEFT JOIN | Barang yang belum pernah terjual
-- Jalur ERD: barang <- detail_penjualan (LEFT: barang tanpa pasangan tetap tampil)
-- Harapan: 1 baris -> MKN-005 Cokelat Batang dengan baris_terjual 0.
--          Syaratnya di HAVING karena yang dicari kelompok dengan hitungan nol.
-- ------------------------------------------------------------
SELECT b.kode_barang, b.nama_barang, COUNT(d.id_barang) AS baris_terjual
FROM barang b
LEFT JOIN detail_penjualan d ON d.id_barang = b.id_barang
GROUP BY b.id_barang, b.kode_barang, b.nama_barang
HAVING COUNT(d.id_barang) = 0;

-- ------------------------------------------------------------
-- Q3b | Titik Analisis 2 | COUNT(*) lawan COUNT(kolom) pada barang tanpa pasangan
-- Harapan: 1 baris -> hitung_bintang = 1, hitung_kolom = 0.
--          COUNT(*) menghitung baris hasil LEFT JOIN (barang tetap punya satu baris
--          walaupun pasangannya NULL), sedangkan COUNT(d.id_barang) melewati NULL.
--          Dengan HAVING COUNT(*) = 0, barang ini justru hilang dari hasil.
-- ------------------------------------------------------------
SELECT b.kode_barang,
       COUNT(*)          AS hitung_bintang,
       COUNT(d.id_barang) AS hitung_kolom
FROM barang b
LEFT JOIN detail_penjualan d ON d.id_barang = b.id_barang
WHERE b.kode_barang = 'MKN-005'
GROUP BY b.id_barang, b.kode_barang;

-- Bersihkan barang uji (kode_barang bersifat UNIQUE)
DELETE FROM barang WHERE kode_barang = 'MKN-005';

-- ------------------------------------------------------------
-- Q4 | D.4 | Titik Analisis 3 | Perkalian Kartesius tanpa syarat penggabungan
-- Harapan: 12075 baris (75 nota x 161 baris detail). Tidak ada galat, tetapi
--          semua agregat di atasnya akan salah.
-- ------------------------------------------------------------
SELECT COUNT(*) AS baris_kartesius FROM penjualan, detail_penjualan;

-- Q4b | Setelah diberi syarat penggabungan
-- Harapan: 161 baris, sama dengan jumlah baris detail_penjualan.
-- Cara cepat mendeteksi Kartesius: bandingkan jumlah baris hasil JOIN dengan
-- jumlah baris tabel anak. Pada JOIN satu-ke-banyak, hasilnya tidak boleh
-- melebihi jumlah baris tabel anak.
SELECT COUNT(*) AS baris_join
FROM penjualan p
JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan;

-- ------------------------------------------------------------
-- Latihan E.1 | Nota Oktober beserta nama kasir dan nama anggota
--               (pembeli umum tampil sebagai "Umum")
-- Jalur ERD: penjualan -> petugas, penjualan -> anggota (LEFT: id_anggota boleh NULL)
-- Harapan: 36 baris (jumlah nota Oktober pada data ini).
-- ------------------------------------------------------------
SELECT p.no_nota_penjualan, p.tgl_penjualan,
       pt.nama_petugas AS kasir,
       IFNULL(a.nama_anggota, 'Umum') AS anggota
FROM penjualan p
JOIN petugas pt ON pt.id_petugas = p.id_petugas
LEFT JOIN anggota a ON a.id_anggota = p.id_anggota
WHERE p.tgl_penjualan >= '2026-10-01' AND p.tgl_penjualan < '2026-11-01'
ORDER BY p.tgl_penjualan;

-- ------------------------------------------------------------
-- Latihan E.2 | Membuktikan AB-04 | Pulpen Gel 0.5 sebelum dan sesudah kenaikan harga
-- Jalur ERD: detail_penjualan -> penjualan, detail_penjualan -> barang
-- Harapan: 21 baris. 13 baris dengan harga_satuan 4000 (sebelum 15 Oktober) dan
--          8 baris dengan harga_satuan 4500 (sesudahnya). Kolom harga_sekarang
--          selalu 4500, jadi nota lama tetap memakai harga lamanya.
-- ------------------------------------------------------------
SELECT p.no_nota_penjualan, p.tgl_penjualan,
       d.harga_satuan_detail_penjualan AS harga_satuan,
       b.harga_jual_barang AS harga_sekarang
FROM detail_penjualan d
JOIN penjualan p ON p.id_penjualan = d.id_penjualan
JOIN barang    b ON b.id_barang    = d.id_barang
WHERE b.kode_barang = 'ATK-001'
ORDER BY p.tgl_penjualan;
