-- ============================================================
-- p13_role_kopma_25430031.sql
-- Praktikum Basis Data - Pertemuan 13 (Role dan akun per peran)
-- Nama : Deni Maulana Saputra    NIM : 25430031
-- Dijalankan sebagai root. PASSWORD ASLI TIDAK DISIMPAN DI BERKAS INI:
-- ganti <password_...> dengan password sendiri saat menjalankan di tab SQL.
-- Hak diberikan ke VIEW, bukan ke tabel dasar.
-- ============================================================

-- Kasir
CREATE ROLE IF NOT EXISTS r_kasir_031;
GRANT SELECT ON kopma_031.v_kasir_anggota TO r_kasir_031;
GRANT SELECT ON kopma_031.v_kasir_barang  TO r_kasir_031;
CREATE USER IF NOT EXISTS 'kasir_031'@'localhost' IDENTIFIED BY '<password_kasir>';
GRANT r_kasir_031 TO 'kasir_031'@'localhost';
SET DEFAULT ROLE r_kasir_031 FOR 'kasir_031'@'localhost';

-- Gudang
CREATE ROLE IF NOT EXISTS r_gudang_031;
GRANT SELECT, UPDATE ON kopma_031.v_barang_menipis TO r_gudang_031;
CREATE USER IF NOT EXISTS 'gudang_031'@'localhost' IDENTIFIED BY '<password_gudang>';
GRANT r_gudang_031 TO 'gudang_031'@'localhost';
SET DEFAULT ROLE r_gudang_031 FOR 'gudang_031'@'localhost';

-- Ketua (Latihan E.1): hanya membaca v_omzet_harian dan v_barang_menipis
CREATE ROLE IF NOT EXISTS r_ketua_031;
GRANT SELECT ON kopma_031.v_omzet_harian  TO r_ketua_031;
GRANT SELECT ON kopma_031.v_barang_menipis TO r_ketua_031;
CREATE USER IF NOT EXISTS 'ketua_031'@'localhost' IDENTIFIED BY '<password_ketua>';
GRANT r_ketua_031 TO 'ketua_031'@'localhost';
SET DEFAULT ROLE r_ketua_031 FOR 'ketua_031'@'localhost';

-- Latihan E.2: kasir berhenti bekerja (dijalankan TERAKHIR, setelah semua bukti kasir diambil)
-- REVOKE r_kasir_031 FROM 'kasir_031'@'localhost';
-- ALTER USER 'kasir_031'@'localhost' ACCOUNT LOCK;
