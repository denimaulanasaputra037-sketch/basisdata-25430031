-- ============================================================
-- p13_role_25430031.sql
-- Milestone Proyek 13 - Role dan akun Perpustakaan Happy Reading
-- Nama : Deni Maulana Saputra    NIM : 25430031
-- Dijalankan sebagai root. PASSWORD ASLI TIDAK DISIMPAN DI BERKAS INI:
-- ganti <password_...> dengan password sendiri saat menjalankan di tab SQL.
-- Hak diberikan ke VIEW, bukan ke tabel dasar.
-- ============================================================

-- Petugas sirkulasi
CREATE ROLE IF NOT EXISTS r_petugas_031;
GRANT SELECT ON perpus_031.v_petugas_anggota TO r_petugas_031;
GRANT SELECT ON perpus_031.v_petugas_buku    TO r_petugas_031;
CREATE USER IF NOT EXISTS 'petugas_031'@'localhost' IDENTIFIED BY '<password_petugas>';
GRANT r_petugas_031 TO 'petugas_031'@'localhost';
SET DEFAULT ROLE r_petugas_031 FOR 'petugas_031'@'localhost';

-- Pengelola koleksi
CREATE ROLE IF NOT EXISTS r_koleksi_031;
GRANT SELECT, UPDATE ON perpus_031.v_koleksi_buku_menipis TO r_koleksi_031;
CREATE USER IF NOT EXISTS 'koleksi_031'@'localhost' IDENTIFIED BY '<password_koleksi>';
GRANT r_koleksi_031 TO 'koleksi_031'@'localhost';
SET DEFAULT ROLE r_koleksi_031 FOR 'koleksi_031'@'localhost';

-- Kepala perpustakaan
CREATE ROLE IF NOT EXISTS r_kepala_031;
GRANT SELECT ON perpus_031.v_kepala_denda              TO r_kepala_031;
GRANT SELECT ON perpus_031.v_kepala_peminjaman_harian  TO r_kepala_031;
CREATE USER IF NOT EXISTS 'kepala_031'@'localhost' IDENTIFIED BY '<password_kepala>';
GRANT r_kepala_031 TO 'kepala_031'@'localhost';
SET DEFAULT ROLE r_kepala_031 FOR 'kepala_031'@'localhost';
