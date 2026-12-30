-- Catatan minum. ID dibuat di HP. Hanya status diminum dan dilewati
-- yang disimpan; belum dan terlewat dihitung dari ketiadaan log.
CREATE TABLE log_minum (
    id                    uuid PRIMARY KEY,
    pengguna_id           uuid NOT NULL REFERENCES pengguna (id) ON DELETE CASCADE,
    jadwal_id             uuid NOT NULL,
    -- Tanggal kejadian pada zona waktu jadwal.
    tanggal_terjadwal     date NOT NULL,
    status                text NOT NULL CHECK (status IN ('diminum', 'dilewati')),
    -- Disalin dari hitungan tunda di HP saat log dicatat.
    jumlah_tunda          integer NOT NULL DEFAULT 0
                          CHECK (jumlah_tunda BETWEEN 0 AND 3),
    -- Waktu pengguna menekan tombol.
    dikonfirmasi_pada     timestamptz NOT NULL,
    diterima_server_pada  timestamptz NOT NULL DEFAULT now(),
    -- Satu log untuk satu jadwal pada satu tanggal.
    UNIQUE (jadwal_id, tanggal_terjadwal),
    -- Jadwal harus milik pengguna yang sama dengan log.
    FOREIGN KEY (jadwal_id, pengguna_id)
        REFERENCES jadwal (id, pengguna_id) ON DELETE CASCADE
);

-- Pencarian riwayat per pengguna dalam rentang tanggal.
CREATE INDEX log_minum_pengguna_tanggal_idx
    ON log_minum (pengguna_id, tanggal_terjadwal);
