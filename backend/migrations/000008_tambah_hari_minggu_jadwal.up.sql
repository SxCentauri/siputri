-- Hari minum mingguan jadwal: 1 = Senin sampai 7 = Minggu.
-- Boleh kosong agar jadwal lama tetap sah tanpa dimigrasi paksa; jadwal
-- tanpa hari tidak punya kejadian mingguan, hanya kejadian harian saat
-- haid. Tidak ada batasan unik "satu jadwal aktif" karena data lama bisa
-- punya beberapa jadwal aktif; aturan itu dijaga di aplikasi.
ALTER TABLE jadwal
    ADD COLUMN hari_minggu smallint
        CONSTRAINT jadwal_hari_minggu_sah CHECK (hari_minggu BETWEEN 1 AND 7);
