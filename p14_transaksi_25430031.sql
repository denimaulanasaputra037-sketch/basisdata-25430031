-- ============================================================
-- p14_transaksi_25430031.sql
-- Milestone Proyek 14 - Transaksi bisnis Perpustakaan Happy Reading
-- Nama : Deni Maulana Saputra    NIM : 25430031
-- Basis data : perpus_031 (akun dev_031). Parameter P = 5, maksimal 7 buku
-- per peminjaman (AB-11), lama pinjam maksimal 7 hari (AB-12).
-- Transaksi bisnis utama: PEMINJAMAN BUKU. Satu peminjaman harus berhasil
-- bersama: nota peminjaman, detail buku, dan pengurangan stok.
--
-- CARA PAKAI: JANGAN di-Import sekaligus. Salin SATU skenario (antara dua garis)
-- ke tab SQL, lalu Go. Keputusan COMMIT atau ROLLBACK ditulis sesuai hasil
-- pemeriksaan di komentar.
--
-- UTANG DESAIN DARI PERTEMUAN 5-6 DAN BAGIAN TRANSAKSI YANG MELUNASINYA
--   AB-03  hanya anggota Aktif boleh meminjam   -> T1 dan T2 (INSERT ... SELECT dengan syarat status)
--   AB-05  satu peminjaman minimal satu buku    -> T3 (COUNT detail = 0 -> ROLLBACK)
--   AB-06  stok harus lebih dari 0 dan dikurangi -> T1 dan T4 (UPDATE dengan syarat stok)
--   AB-11  maksimal 7 buku per peminjaman       -> T5 (COUNT detail > 7 -> ROLLBACK)
--   AB-07  tgl pengembalian tidak boleh sebelum tgl peminjaman -> T6
-- ============================================================

USE perpus_031;

-- ------------------------------------------------------------
-- T1 | COMMIT | Peminjaman dua buku oleh anggota Aktif AG001
-- AB-03: anggota harus Aktif. AB-06: stok dikurangi hanya bila stok > 0.
-- AB-05 dan AB-11: jumlah detail antara 1 dan 7.
-- Harapan: peminjaman_tercatat = 1, stok_berkurang = 2, jumlah_detail = 2 -> COMMIT.
-- ------------------------------------------------------------
START TRANSACTION;
INSERT INTO peminjaman (no_peminjaman, tgl_peminjaman, tgl_jatuh_tempo, id_petugas, no_anggota)
SELECT 'PM051', '2026-11-02', '2026-11-09', 'PT001', a.no_anggota
FROM anggota a WHERE a.no_anggota = 'AG001' AND a.status_anggota = 'Aktif';
SELECT ROW_COUNT() AS peminjaman_tercatat;   -- 1
INSERT INTO detail_peminjaman (no_peminjaman, kode_buku, kondisi_keluar)
VALUES ('PM051', 'BK001', 'Baik'), ('PM051', 'BK002', 'Baik');
UPDATE buku SET stok_buku = stok_buku - 1
WHERE kode_buku IN ('BK001', 'BK002') AND stok_buku > 0;
SELECT ROW_COUNT() AS stok_berkurang;        -- 2
SELECT COUNT(*) AS jumlah_detail FROM detail_peminjaman WHERE no_peminjaman = 'PM051';   -- 2
COMMIT;                                       -- ketiganya sesuai

-- ------------------------------------------------------------
-- T2 | ROLLBACK | Peminjaman oleh anggota Nonaktif AG007 (melanggar AB-03)
-- Harapan: peminjaman_tercatat = 0 (syarat status Aktif tidak terpenuhi) -> ROLLBACK.
-- ------------------------------------------------------------
START TRANSACTION;
INSERT INTO peminjaman (no_peminjaman, tgl_peminjaman, tgl_jatuh_tempo, id_petugas, no_anggota)
SELECT 'PM052', '2026-11-02', '2026-11-09', 'PT001', a.no_anggota
FROM anggota a WHERE a.no_anggota = 'AG007' AND a.status_anggota = 'Aktif';
SELECT ROW_COUNT() AS peminjaman_tercatat;   -- 0
ROLLBACK;                                     -- karena hasilnya 0

-- ------------------------------------------------------------
-- T3 | ROLLBACK | Peminjaman tanpa satu pun buku (melanggar AB-05)
-- Harapan: peminjaman_tercatat = 1, tetapi jumlah_detail = 0 -> ROLLBACK.
-- ------------------------------------------------------------
START TRANSACTION;
INSERT INTO peminjaman (no_peminjaman, tgl_peminjaman, tgl_jatuh_tempo, id_petugas, no_anggota)
SELECT 'PM052', '2026-11-02', '2026-11-09', 'PT001', a.no_anggota
FROM anggota a WHERE a.no_anggota = 'AG001' AND a.status_anggota = 'Aktif';
SELECT ROW_COUNT() AS peminjaman_tercatat;   -- 1
SELECT COUNT(*) AS jumlah_detail FROM detail_peminjaman WHERE no_peminjaman = 'PM052';   -- 0
ROLLBACK;                                     -- karena jumlah_detail = 0

-- ------------------------------------------------------------
-- T4 | ROLLBACK | Buku dengan stok habis (melanggar AB-06)
-- Stok BK010 sengaja dinolkan DI DALAM transaksi ini, jadi ikut dibatalkan oleh ROLLBACK.
-- Harapan: stok_berkurang = 0 (syarat stok > 0 tidak terpenuhi) -> ROLLBACK.
-- ------------------------------------------------------------
START TRANSACTION;
UPDATE buku SET stok_buku = 0 WHERE kode_buku = 'BK010';
INSERT INTO peminjaman (no_peminjaman, tgl_peminjaman, tgl_jatuh_tempo, id_petugas, no_anggota)
SELECT 'PM052', '2026-11-02', '2026-11-09', 'PT001', a.no_anggota
FROM anggota a WHERE a.no_anggota = 'AG001' AND a.status_anggota = 'Aktif';
INSERT INTO detail_peminjaman (no_peminjaman, kode_buku, kondisi_keluar)
VALUES ('PM052', 'BK010', 'Baik');
UPDATE buku SET stok_buku = stok_buku - 1 WHERE kode_buku = 'BK010' AND stok_buku > 0;
SELECT ROW_COUNT() AS stok_berkurang;        -- 0
ROLLBACK;                                     -- karena hasilnya 0

-- ------------------------------------------------------------
-- T5 | ROLLBACK | Peminjaman delapan buku (melanggar AB-11, batas P + 2 = 7)
-- Harapan: jumlah_detail = 8, lebih dari 7 -> ROLLBACK.
-- ------------------------------------------------------------
START TRANSACTION;
INSERT INTO peminjaman (no_peminjaman, tgl_peminjaman, tgl_jatuh_tempo, id_petugas, no_anggota)
SELECT 'PM052', '2026-11-02', '2026-11-09', 'PT001', a.no_anggota
FROM anggota a WHERE a.no_anggota = 'AG001' AND a.status_anggota = 'Aktif';
INSERT INTO detail_peminjaman (no_peminjaman, kode_buku, kondisi_keluar)
SELECT 'PM052', kode_buku, 'Baik' FROM buku WHERE kode_buku IN
('BK001','BK002','BK003','BK004','BK005','BK006','BK007','BK008');
SELECT COUNT(*) AS jumlah_detail FROM detail_peminjaman WHERE no_peminjaman = 'PM052';   -- 8
ROLLBACK;                                     -- karena lebih dari 7

-- ------------------------------------------------------------
-- T6 | ROLLBACK | Pengembalian bertanggal sebelum tanggal peminjaman (melanggar AB-07)
-- Jalankan SEBELUM pembersihan (membutuhkan PM051 dari T1).
-- Harapan: pengembalian_tercatat = 0 (tanggal 2026-10-01 lebih awal dari 2026-11-02) -> ROLLBACK.
-- ------------------------------------------------------------
    START TRANSACTION;
    INSERT INTO pengembalian (no_pengembalian, tgl_pengembalian, no_peminjaman, id_petugas)
    SELECT 'PG036', '2026-10-01', p.no_peminjaman, 'PT002'
    FROM peminjaman p WHERE p.no_peminjaman = 'PM051' AND '2026-10-01' >= p.tgl_peminjaman;
    SELECT ROW_COUNT() AS pengembalian_tercatat; -- 0
    ROLLBACK;                                     -- karena hasilnya 0

-- ------------------------------------------------------------
-- PEMBERSIHAN | Jalankan setelah semua foto selesai (anak dulu, induk belakangan)
-- ------------------------------------------------------------
DELETE FROM detail_peminjaman WHERE no_peminjaman = 'PM051';
DELETE FROM peminjaman WHERE no_peminjaman = 'PM051';
UPDATE buku SET stok_buku = stok_buku + 1 WHERE kode_buku IN ('BK001', 'BK002');
