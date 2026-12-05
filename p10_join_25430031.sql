-- ============================================================
-- p10_join_25430031.sql
-- Milestone Proyek 10 - Kueri lintas tabel Perpustakaan Happy Reading
-- Nama : Deni Maulana Saputra    NIM : 25430031
-- Basis data : perpus_031 (data dari p06_data_25430031.sql)
-- Setiap kueri diberi komentar: kode KI, pertanyaan sehari-hari, jalur ERD
-- (pasangan kunci tamu dan kunci primer yang dilalui), dan hasil yang
-- diharapkan (dihitung dari isi p06_data sebelum dijalankan).
-- Semua kueri dijalankan dengan ONLY_FULL_GROUP_BY aktif dan hanya SELECT.
--
-- JALUR ERD PROYEK (garis relasi yang dipakai)
--   detail_peminjaman.no_peminjaman -> peminjaman.no_peminjaman
--   detail_peminjaman.kode_buku     -> buku.kode_buku
--   peminjaman.no_anggota           -> anggota.no_anggota
--   peminjaman.id_petugas           -> petugas.id_petugas
--   pengembalian.no_peminjaman      -> peminjaman.no_peminjaman
--   denda.no_pengembalian           -> pengembalian.no_pengembalian
--
-- PEMETAAN KUERI -> KI
--   KI-04  J1   (buku yang sedang dipinjam, lengkap dengan peminjamnya)
--   KI-05  J2   (anggota yang terlambat, lengkap dengan hari terlambat)
--   KI-06  J3   (denda belum dibayar, lengkap dengan nama anggota)
--   Pendukung  J4 (LEFT JOIN), J5 dan J6 (JOIN dengan agregasi), J7 (Kartesius)
-- ============================================================

USE perpus_031;
SET SESSION sql_mode = CONCAT(@@sql_mode, ',ONLY_FULL_GROUP_BY');

-- ------------------------------------------------------------
-- J1 | KI-04 | JOIN empat tabel + LEFT JOIN | Buku apa yang sedang dipinjam,
--      oleh siapa, dan kapan jatuh temponya?
-- Jalur ERD: detail_peminjaman -> buku, detail_peminjaman -> peminjaman
--            -> anggota, peminjaman <- pengembalian (LEFT, yang tanpa pasangan = belum kembali)
-- Harapan: 30 baris. Peminjam terbanyak AG002 (8 buku), disusul AG006 (6),
--          AG003 (5), AG001 dan AG005 (4 masing-masing), AG004 (3).
-- ------------------------------------------------------------
SELECT b.kode_buku, b.judul_buku, p.no_peminjaman, a.nama_anggota, p.tgl_jatuh_tempo
FROM detail_peminjaman d
JOIN buku b       ON b.kode_buku     = d.kode_buku
JOIN peminjaman p ON p.no_peminjaman = d.no_peminjaman
JOIN anggota a    ON a.no_anggota    = p.no_anggota
LEFT JOIN pengembalian g ON g.no_peminjaman = p.no_peminjaman
WHERE g.no_peminjaman IS NULL
ORDER BY p.tgl_jatuh_tempo, p.no_peminjaman, b.kode_buku;

-- ------------------------------------------------------------
-- J2 | KI-05 | JOIN tiga tabel | Anggota mana yang terlambat mengembalikan buku,
--      pada peminjaman apa, dan berapa hari terlambatnya?
-- Jalur ERD: pengembalian -> peminjaman -> anggota
-- Harapan: 8 baris, urut dari terlambat terlama:
--          PM004 (AG004, 8 hari), PM020 (AG002, 8 hari), PM012 (AG006, 5 hari),
--          PM016 (AG004, 3 hari), PM024 (AG006, 3 hari), PM008 (AG002, 2 hari),
--          PM028 (AG004, 2 hari), PM032 (AG002, 1 hari).
-- ------------------------------------------------------------
SELECT a.no_anggota, a.nama_anggota, p.no_peminjaman, p.tgl_jatuh_tempo,
       g.tgl_pengembalian,
       DATEDIFF(g.tgl_pengembalian, p.tgl_jatuh_tempo) AS hari_terlambat
FROM pengembalian g
JOIN peminjaman p ON p.no_peminjaman = g.no_peminjaman
JOIN anggota a    ON a.no_anggota    = p.no_anggota
WHERE g.tgl_pengembalian > p.tgl_jatuh_tempo
ORDER BY hari_terlambat DESC, p.no_peminjaman;

-- ------------------------------------------------------------
-- J3 | KI-06 | JOIN empat tabel | Denda apa yang belum dibayar, atas nama siapa,
--      dan berapa rupiahnya? (hari terlambat x tarif harian)
-- Jalur ERD: denda -> pengembalian -> peminjaman -> anggota
-- Harapan: 4 baris -> DN002 (AG002 Ilham Ramadhan, 10000),
--          DN004 (AG004 Bagas Saputro, 15000), DN006 (AG006 Yoga Prasetyo, 15000),
--          DN008 (AG002 Ilham Ramadhan, 5000). Jumlah seluruhnya 45000.
-- ------------------------------------------------------------
SELECT d.id_denda, a.no_anggota, a.nama_anggota,
       DATEDIFF(g.tgl_pengembalian, p.tgl_jatuh_tempo) * d.tarif_denda_harian AS denda_rupiah
FROM denda d
JOIN pengembalian g ON g.no_pengembalian = d.no_pengembalian
JOIN peminjaman p   ON p.no_peminjaman   = g.no_peminjaman
JOIN anggota a      ON a.no_anggota      = p.no_anggota
WHERE d.status_bayar = 'Belum Lunas'
ORDER BY d.id_denda;

-- ------------------------------------------------------------
-- J4 | LEFT JOIN | Anggota mana yang belum pernah meminjam?
-- Jalur ERD: anggota <- peminjaman (LEFT: anggota tanpa pasangan tetap tampil)
-- Harapan: 2 baris -> AG007 Dinda Kartika dan AG008 Reza Firmansyah, keduanya
--          Nonaktif dengan jumlah_peminjaman 0 (sesuai AB-03).
--          Syaratnya di HAVING karena yang dicari kelompok dengan hitungan nol.
-- ------------------------------------------------------------
SELECT a.no_anggota, a.nama_anggota, a.status_anggota,
       COUNT(p.no_peminjaman) AS jumlah_peminjaman
FROM anggota a
LEFT JOIN peminjaman p ON p.no_anggota = a.no_anggota
GROUP BY a.no_anggota, a.nama_anggota, a.status_anggota
HAVING COUNT(p.no_peminjaman) = 0
ORDER BY a.no_anggota;

-- ------------------------------------------------------------
-- J5 | JOIN dengan agregasi | Berapa peminjaman dan berapa buku yang
--      ditangani tiap petugas?
-- Jalur ERD: petugas <- peminjaman <- detail_peminjaman
-- Harapan: 5 baris, masing-masing 10 peminjaman. Jumlah buku: PT001 = 21,
--          PT002 = 17, PT003 = 20, PT004 = 21, PT005 = 20 (total 99).
--          COUNT(DISTINCT) dipakai supaya peminjaman tidak dihitung berkali-kali.
-- ------------------------------------------------------------
SELECT pt.id_petugas, pt.nama_petugas,
       COUNT(DISTINCT p.no_peminjaman) AS peminjaman,
       COUNT(*) AS buku_dipinjam
FROM petugas pt
JOIN peminjaman p         ON p.id_petugas    = pt.id_petugas
JOIN detail_peminjaman d  ON d.no_peminjaman = p.no_peminjaman
GROUP BY pt.id_petugas, pt.nama_petugas
ORDER BY pt.id_petugas;

-- ------------------------------------------------------------
-- J6 | JOIN dengan agregasi | Lima buku apa yang paling sering dipinjam?
-- Jalur ERD: buku <- detail_peminjaman
-- Harapan: 5 baris -> BK012 Laut Bercerita (12), BK004 Atomic Habits (11),
--          BK008 Pengantar Statistika (11), BK005 Sapiens (10),
--          BK007 Dasar Pemrograman Python (10).
-- ------------------------------------------------------------
SELECT b.kode_buku, b.judul_buku, COUNT(*) AS kali_dipinjam
FROM buku b
JOIN detail_peminjaman d ON d.kode_buku = b.kode_buku
GROUP BY b.kode_buku, b.judul_buku
ORDER BY kali_dipinjam DESC, b.kode_buku
LIMIT 5;

-- ------------------------------------------------------------
-- J7 | Perkalian Kartesius | Peminjaman tanpa syarat penggabungan
-- Harapan: 4950 baris (50 peminjaman x 99 baris detail). Tidak ada galat, tetapi
--          semua agregat di atasnya akan salah.
-- Setelah diberi syarat ON, hasilnya 99 baris (sama dengan jumlah baris detail).
-- ------------------------------------------------------------
SELECT COUNT(*) AS baris_kartesius FROM peminjaman, detail_peminjaman;

SELECT COUNT(*) AS baris_join
FROM peminjaman p
JOIN detail_peminjaman d ON d.no_peminjaman = p.no_peminjaman;
