-- Kebalikan 000007. Semua memakai IF EXISTS agar aman dijalankan pada
-- database bersih (pembersihan tes). Menghapus tabel ikut menghapus
-- pemicunya.
DROP TABLE IF EXISTS periode_haid;
DROP FUNCTION IF EXISTS periode_haid_cegah_tumpang_tindih();
ALTER TABLE IF EXISTS pengguna DROP COLUMN IF EXISTS pernah_haid_diperbarui_pada;
ALTER TABLE IF EXISTS pengguna DROP COLUMN IF EXISTS pernah_haid;
