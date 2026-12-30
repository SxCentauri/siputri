-- Jadwal minum. ID dibuat di HP, jadi tidak ada nilai bawaan acak.
-- Jam dan tanggal_mulai tidak diubah; mengubah jam berarti menutup jadwal
-- lama dan membuat jadwal baru.
CREATE TABLE jadwal (
    id               uuid PRIMARY KEY,
    pengguna_id      uuid NOT NULL REFERENCES pengguna (id) ON DELETE CASCADE,
    jam              time NOT NULL,
    -- Nama zona IANA, diisi aplikasi dengan zona HP.
    zona_waktu       text NOT NULL DEFAULT 'Asia/Jakarta',
    tanggal_mulai    date NOT NULL,
    -- Kosong berarti masih berjalan.
    tanggal_selesai  date,
    -- Penghapusan lunak, agar sinkronisasi bisa menyebarkan penghapusan.
    dihapus_pada     timestamptz,
    dibuat_pada      timestamptz NOT NULL DEFAULT now(),
    diperbarui_pada  timestamptz NOT NULL DEFAULT now(),
    CHECK (tanggal_selesai IS NULL OR tanggal_selesai >= tanggal_mulai),
    -- Pasangan (id, pengguna_id) dirujuk log_minum agar pemilik log selalu
    -- sama dengan pemilik jadwal.
    UNIQUE (id, pengguna_id)
);

CREATE INDEX jadwal_pengguna_idx ON jadwal (pengguna_id);
