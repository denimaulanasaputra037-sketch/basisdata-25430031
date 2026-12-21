-- ============================================================
-- p14_transaksi_kopma_25430031.sql
-- Praktikum Basis Data - Pertemuan 14 (Transaksi dan integritas data)
-- Nama : Deni Maulana Saputra    NIM : 25430031
-- Basis data : kopma_031 (akun mhs_031)
-- CARA PAKAI: JANGAN di-Import sekaligus. Salin SATU blok (antara dua garis)
-- ke tab SQL, lalu Go. Blok bertanda [centang Ignore errors] dijalankan dengan
-- kotak "Ignore multiple statement errors" dicentang.
-- Catatan data: stok MKN-001 pada data pengganti saya adalah 36 (bukan 4 seperti
-- contoh buku), jadi percobaan "stok tidak cukup" memakai qty 40.
-- ============================================================

USE kopma_031;

-- ------------------------------------------------------------
-- BLOK 1 | D.1 langkah 1 | Penjualan 40 roti, stok tidak cukup -> ROLLBACK
-- Harapan: baris_stok_berubah = 0 (karena stok 36 < 40), lalu ROLLBACK.
-- ------------------------------------------------------------
START TRANSACTION;
INSERT INTO penjualan (no_nota_penjualan, tgl_penjualan, id_petugas, id_anggota, bayar_penjualan)
VALUES ('PJ-2611-0900', '2026-11-01 09:00:00', 3, 4, 50000);
SET @id := LAST_INSERT_ID();
INSERT INTO detail_penjualan (id_penjualan, id_barang, qty_detail_penjualan, harga_satuan_detail_penjualan)
SELECT @id, id_barang, 40, harga_jual_barang FROM barang WHERE kode_barang = 'MKN-001';
UPDATE barang SET stok_barang = stok_barang - 40
WHERE kode_barang = 'MKN-001' AND stok_barang >= 40;
SELECT ROW_COUNT() AS baris_stok_berubah;   -- 0 berarti stok tidak cukup
ROLLBACK;                                    -- karena hasilnya 0

-- Pemeriksaan sesudah BLOK 1. Harapan: nota 0 baris, stok MKN-001 masih 36.
SELECT COUNT(*) AS nota_ada FROM penjualan WHERE no_nota_penjualan = 'PJ-2611-0900';
SELECT stok_barang FROM barang WHERE kode_barang = 'MKN-001';

-- ------------------------------------------------------------
-- BLOK 2 | D.1 langkah 2 | Penjualan 2 roti, stok cukup -> COMMIT
-- Harapan: baris_stok_berubah = 1, lalu COMMIT. Stok akhir 34.
-- ------------------------------------------------------------
START TRANSACTION;
INSERT INTO penjualan (no_nota_penjualan, tgl_penjualan, id_petugas, id_anggota, bayar_penjualan)
VALUES ('PJ-2611-0900', '2026-11-01 09:00:00', 3, 4, 50000);
SET @id := LAST_INSERT_ID();
INSERT INTO detail_penjualan (id_penjualan, id_barang, qty_detail_penjualan, harga_satuan_detail_penjualan)
SELECT @id, id_barang, 2, harga_jual_barang FROM barang WHERE kode_barang = 'MKN-001';
UPDATE barang SET stok_barang = stok_barang - 2
WHERE kode_barang = 'MKN-001' AND stok_barang >= 2;
SELECT ROW_COUNT() AS baris_stok_berubah;   -- 1 berarti stok cukup
COMMIT;                                      -- karena hasilnya 1

SELECT COUNT(*) AS nota_ada FROM penjualan WHERE no_nota_penjualan = 'PJ-2611-0900';  -- 1
SELECT stok_barang FROM barang WHERE kode_barang = 'MKN-001';                          -- 34

-- ------------------------------------------------------------
-- BLOK 3 | D.2 | Galat constraint tidak menutup transaksi  [centang Ignore errors]
-- Harapan: UPDATE galat 4025 (stok 34 - 40 negatif), tetapi @@in_transaction = 1.
-- ------------------------------------------------------------
START TRANSACTION;
UPDATE barang SET stok_barang = stok_barang - 40 WHERE kode_barang = 'MKN-001';   -- ERROR 4025
SELECT @@in_transaction;                                                           -- hasil: 1
ROLLBACK;

-- ------------------------------------------------------------
-- BLOK 4 | D.3 | Listrik padam: transaksi tanpa COMMIT (satu kali Go, tidak ada COMMIT)
-- ------------------------------------------------------------
START TRANSACTION;
INSERT INTO penjualan (no_nota_penjualan, tgl_penjualan, id_petugas, id_anggota, bayar_penjualan)
VALUES ('PJ-2611-0901', '2026-11-01 10:00:00', 3, 4, 5000);
SET @id := LAST_INSERT_ID();
INSERT INTO detail_penjualan (id_penjualan, id_barang, qty_detail_penjualan, harga_satuan_detail_penjualan)
SELECT @id, id_barang, 1, harga_jual_barang FROM barang WHERE kode_barang = 'MKN-001';
-- (tidak ada COMMIT: sesi berakhir, server membatalkan transaksi)

-- BLOK 4b | Pemeriksaan di sesi berikutnya. Harapan: nota_ada = 0.
SELECT COUNT(*) AS nota_ada FROM penjualan WHERE no_nota_penjualan = 'PJ-2611-0901';

-- ------------------------------------------------------------
-- BLOK 5 | D.4 langkah 6 | Commit implisit oleh DDL
-- Harapan: setelah ROLLBACK, nota uji TETAP ada (CREATE TABLE memicu commit implisit).
-- ------------------------------------------------------------
START TRANSACTION;
INSERT INTO penjualan (no_nota_penjualan, tgl_penjualan, id_petugas, id_anggota, bayar_penjualan)
VALUES ('PJ-2611-0902', '2026-11-01 11:00:00', 3, 4, 1000);
CREATE TABLE uji_commit (x INT);
ROLLBACK;
SELECT COUNT(*) AS nota_uji_ada FROM penjualan WHERE no_nota_penjualan = 'PJ-2611-0902';   -- 1

-- ------------------------------------------------------------
-- BLOK 6 | D.4 langkah 7 | SAVEPOINT
-- Harapan: stok pulpen ATK-001 naik hanya 1 (123 menjadi 124).
-- ------------------------------------------------------------
START TRANSACTION;
UPDATE barang SET stok_barang = stok_barang + 1 WHERE kode_barang = 'ATK-001';
SAVEPOINT setelah_tambah_1;
UPDATE barang SET stok_barang = stok_barang + 100 WHERE kode_barang = 'ATK-001';
ROLLBACK TO SAVEPOINT setelah_tambah_1;
COMMIT;
SELECT stok_barang FROM barang WHERE kode_barang = 'ATK-001';   -- 124

-- ------------------------------------------------------------
-- BLOK 7 | Pembersihan data uji (jalankan setelah semua foto D selesai)
-- ------------------------------------------------------------
DELETE FROM penjualan WHERE no_nota_penjualan IN ('PJ-2611-0900', 'PJ-2611-0901', 'PJ-2611-0902');
DROP TABLE IF EXISTS uji_commit;
UPDATE barang SET stok_barang = 36  WHERE kode_barang = 'MKN-001';
UPDATE barang SET stok_barang = 123 WHERE kode_barang = 'ATK-001';

-- ------------------------------------------------------------
-- BLOK 8 | Latihan E.1 | Penerimaan barang dari pemasok (uji kering, berakhir ROLLBACK)
-- Harapan: status_berubah = 1 (pembelian 4 berstatus dipesan), stok bertambah
-- (MKN-001 +36, MKN-002 +30) di dalam transaksi, lalu ROLLBACK agar data tetap.
-- Jika status_berubah = 0 (bukan "dipesan"), transaksi dibatalkan.
-- ------------------------------------------------------------
START TRANSACTION;
UPDATE pembelian SET status_pembelian = 'diterima'
WHERE id_pembelian = 4 AND status_pembelian = 'dipesan';
SELECT ROW_COUNT() AS status_berubah;   -- 1
UPDATE barang b JOIN detail_pembelian d ON d.id_barang = b.id_barang
SET b.stok_barang = b.stok_barang + d.qty_detail_pembelian
WHERE d.id_pembelian = 4;
SELECT kode_barang, stok_barang FROM barang WHERE kode_barang IN ('MKN-001', 'MKN-002');
ROLLBACK;   -- ganti COMMIT bila benar-benar menerima barang

-- ------------------------------------------------------------
-- BLOK 9 | Latihan E.2 | Nota tiga barang dengan batas item P + 2 = 7 (P = 5)
-- Harapan: jumlah_detail = 3, tidak melebihi 7, jadi transaksi boleh COMMIT.
-- (Dengan lebih dari 7 baris detail, transaksi harus ROLLBACK.) Di sini ditutup
-- ROLLBACK agar data tetap.
-- ------------------------------------------------------------
START TRANSACTION;
INSERT INTO penjualan (no_nota_penjualan, tgl_penjualan, id_petugas, id_anggota, bayar_penjualan)
VALUES ('PJ-2611-0903', '2026-11-01 12:00:00', 3, 4, 20000);
SET @id := LAST_INSERT_ID();
INSERT INTO detail_penjualan (id_penjualan, id_barang, qty_detail_penjualan, harga_satuan_detail_penjualan)
SELECT @id, id_barang, 1, harga_jual_barang FROM barang
WHERE kode_barang IN ('ATK-001', 'ATK-002', 'MNM-001');
SELECT COUNT(*) AS jumlah_detail FROM detail_penjualan WHERE id_penjualan = @id;   -- 3, batas 7
ROLLBACK;
