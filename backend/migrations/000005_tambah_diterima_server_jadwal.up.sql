-- Waktu SERVER terakhir menerima perubahan jadwal. /sinkron memakai
-- kolom ini, bukan diperbarui_pada (jam HP), untuk menjawab "apa yang
-- berubah sejak sinkron terakhir", supaya jadwal tidak terlewat walau jam
-- HP salah atau HP lama baru terkirim. Baris yang sudah ada diisi waktu
-- migrasi dijalankan.
ALTER TABLE jadwal
    ADD COLUMN diterima_server_pada timestamptz NOT NULL DEFAULT now();

-- Mengambil data satu pengguna yang berubah sejak waktu tertentu.
CREATE INDEX jadwal_pengguna_diterima_idx ON jadwal (pengguna_id, diterima_server_pada);
CREATE INDEX log_minum_pengguna_diterima_idx ON log_minum (pengguna_id, diterima_server_pada);
