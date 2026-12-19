-- ============================================================
-- p13_view_kopma_25430031.sql
-- Praktikum Basis Data - Pertemuan 13 (View per peran)
-- Nama : Deni Maulana Saputra    NIM : 25430031
-- Basis data : kopma_031. Dijalankan sebagai mhs_031 (pembuat view, DEFINER).
-- Data pribadi di kamus data Kopma: no_hp_anggota (UU PDP). Kolom ini hanya
-- boleh muncul di tabel dasar, tidak di view mana pun untuk kasir, gudang, ketua.
-- Rancangan (Tabel 13.1):
--   Kasir  : v_kasir_anggota, v_kasir_barang
--   Gudang : v_barang_menipis (WITH CHECK OPTION)
--   Ketua  : v_omzet_harian
-- ============================================================

USE kopma_031;

-- Kasir: identitas anggota tanpa no_hp_anggota dan tgl_daftar_anggota
CREATE OR REPLACE VIEW v_kasir_anggota AS
  SELECT id_anggota, no_anggota, nim_anggota, nama_anggota, status_anggota
  FROM anggota;

-- Kasir: barang dan harga tanpa stok_min_barang
CREATE OR REPLACE VIEW v_kasir_barang AS
  SELECT kode_barang, nama_barang, harga_jual_barang, stok_barang
  FROM barang;

-- Gudang: hanya barang yang stoknya di bawah minimum, tanpa harga jual.
-- WITH CHECK OPTION menolak perubahan yang membuat baris keluar dari view.
CREATE OR REPLACE VIEW v_barang_menipis AS
  SELECT kode_barang, nama_barang, stok_barang, stok_min_barang
  FROM barang
  WHERE stok_barang < stok_min_barang
  WITH CHECK OPTION;

-- Ketua: omzet dan jumlah nota per hari (KI-01 dari Pertemuan 9), tanpa rincian nota
CREATE OR REPLACE VIEW v_omzet_harian AS
  SELECT DATE(p.tgl_penjualan) AS tanggal,
         COUNT(DISTINCT p.id_penjualan) AS nota,
         SUM(d.qty_detail_penjualan * d.harga_satuan_detail_penjualan) AS omzet
  FROM penjualan p
  JOIN detail_penjualan d ON d.id_penjualan = p.id_penjualan
  GROUP BY DATE(p.tgl_penjualan);

-- Pemeriksaan DEFINER (Titik Analisis 1). Catat akun yang tertulis.
SHOW CREATE VIEW v_kasir_anggota;
