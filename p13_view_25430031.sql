-- ============================================================
-- p13_view_25430031.sql
-- Milestone Proyek 13 - View per peran Perpustakaan Happy Reading
-- Nama : Deni Maulana Saputra    NIM : 25430031
-- Basis data : perpus_031. Dijalankan sebagai dev_031 (pembuat view, DEFINER).
-- Data pribadi di kamus data proyek: anggota.no_hp_anggota (NFR-01).
-- Kolom itu TIDAK muncul di view mana pun; hanya ada di tabel dasar.
--
-- MATRIKS PERAN x VIEW
--   Peran            View                         Boleh lihat / ubah
--   Petugas sirkulasi v_petugas_anggota           baca (tanpa no_hp_anggota)
--                    v_petugas_buku               baca
--   Pengelola koleksi v_koleksi_buku_menipis      baca dan ubah stok (WITH CHECK OPTION)
--   Kepala perpustakaan v_kepala_denda            baca (tanpa no_hp_anggota)
--                    v_kepala_peminjaman_harian   baca (agregat, tanpa data anggota)
-- ============================================================

USE perpus_031;

-- Petugas sirkulasi: identitas anggota tanpa no_hp_anggota
CREATE OR REPLACE VIEW v_petugas_anggota AS
  SELECT no_anggota, nim_anggota, nama_anggota, status_anggota
  FROM anggota;

-- Petugas sirkulasi: katalog buku
CREATE OR REPLACE VIEW v_petugas_buku AS
  SELECT kode_buku, judul_buku, pengarang, tahun_terbit, stok_buku
  FROM buku;

-- Pengelola koleksi: buku yang stoknya menipis (kurang dari 17).
-- WITH CHECK OPTION menolak perubahan stok yang membuat buku keluar dari view.
CREATE OR REPLACE VIEW v_koleksi_buku_menipis AS
  SELECT kode_buku, judul_buku, stok_buku
  FROM buku
  WHERE stok_buku < 17
  WITH CHECK OPTION;

-- Kepala perpustakaan: denda per anggota (KI-06) tanpa no_hp_anggota
CREATE OR REPLACE VIEW v_kepala_denda AS
  SELECT d.id_denda, a.no_anggota, a.nama_anggota, d.status_bayar,
         DATEDIFF(g.tgl_pengembalian, p.tgl_jatuh_tempo) * d.tarif_denda_harian AS denda_rupiah
  FROM denda d
  JOIN pengembalian g ON g.no_pengembalian = d.no_pengembalian
  JOIN peminjaman p   ON p.no_peminjaman   = g.no_peminjaman
  JOIN anggota a      ON a.no_anggota      = p.no_anggota;

-- Kepala perpustakaan: peminjaman per hari (agregat, tanpa identitas anggota)
CREATE OR REPLACE VIEW v_kepala_peminjaman_harian AS
  SELECT tgl_peminjaman AS tanggal, COUNT(*) AS jumlah_peminjaman
  FROM peminjaman
  GROUP BY tgl_peminjaman;

SHOW CREATE VIEW v_petugas_anggota;
