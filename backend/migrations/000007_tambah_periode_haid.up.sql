-- Kalender haid. Data haid adalah data kesehatan yang
-- sensitif, jadi yang disimpan hanya tanggal mulai dan tanggal selesai:
-- tanpa gejala, jumlah darah, catatan bebas, atau lokasi.

-- Jawaban "Sudah pernah haid?". NULL berarti belum dijawab.
ALTER TABLE pengguna ADD COLUMN pernah_haid boolean;
-- Waktu jawaban diubah menurut jam HP, untuk aturan "terbaru menang" saat
-- jawaban dikirim lewat /sinkron. NULL bila belum pernah dikirim.
ALTER TABLE pengguna ADD COLUMN pernah_haid_diperbarui_pada timestamptz;

-- Satu baris = satu periode haid. ID dibuat di HP agar kiriman
-- ulang tidak menggandakan periode.
CREATE TABLE periode_haid (
    id                    uuid PRIMARY KEY,
    pengguna_id           uuid NOT NULL REFERENCES pengguna (id) ON DELETE CASCADE,
    -- Tanggal lokal pengguna (bukan waktu), agar tidak bergeser zona.
    mulai                 date NOT NULL,
    -- Hari terakhir haid (ikut dihitung). Kosong berarti masih berjalan.
    selesai               date,
    -- Penghapusan lunak untuk membatalkan salah tekan; disebarkan lewat
    -- /sinkron seperti jadwal.
    dihapus_pada          timestamptz,
    dibuat_pada           timestamptz NOT NULL DEFAULT now(),
    diperbarui_pada       timestamptz NOT NULL DEFAULT now(),
    -- Waktu server terakhir menerima perubahan; dipakai "sejak" di /sinkron
    -- (sama dengan jadwal).
    diterima_server_pada  timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT periode_haid_selesai_setelah_mulai
        CHECK (selesai IS NULL OR selesai >= mulai),
    -- Satu periode paling lama 31 hari, mulai dan selesai ikut dihitung.
    CONSTRAINT periode_haid_paling_lama_31_hari
        CHECK (selesai IS NULL OR selesai - mulai <= 30)
);

-- Hanya satu periode terbuka (belum selesai, tidak dihapus) per pengguna.
CREATE UNIQUE INDEX periode_haid_satu_terbuka
    ON periode_haid (pengguna_id)
    WHERE selesai IS NULL AND dihapus_pada IS NULL;

-- Mengambil periode satu pengguna yang berubah sejak waktu tertentu, dan
-- periode per pengguna untuk laporan admin.
CREATE INDEX periode_haid_pengguna_diterima_idx ON periode_haid (pengguna_id, diterima_server_pada);
CREATE INDEX periode_haid_pengguna_mulai_idx ON periode_haid (pengguna_id, mulai);

-- Periode milik satu pengguna tidak boleh tumpang tindih. Batasan EXCLUDE
-- butuh ekstensi btree_gist untuk kolom uuid, jadi dipakai pemicu (trigger)
-- PL/pgSQL bawaan PostgreSQL. Ini pengaman terakhir; /sinkron sudah
-- memeriksanya lebih dulu dan menolak per item. Periode terbuka dianggap
-- berlanjut tanpa batas (daterange dengan batas atas NULL).
CREATE FUNCTION periode_haid_cegah_tumpang_tindih() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    -- Pemicu BEFORE berjalan sebelum NOT NULL dan CHECK. Baris yang dihapus
    -- tidak diperiksa; baris yang tidak sah dibiarkan ditolak batasannya
    -- sendiri (daterange dengan batas terbalik justru akan gagal di sini).
    IF NEW.dihapus_pada IS NOT NULL OR NEW.mulai IS NULL
       OR (NEW.selesai IS NOT NULL AND NEW.selesai < NEW.mulai) THEN
        RETURN NEW;
    END IF;
    IF EXISTS (
        SELECT 1 FROM periode_haid p
        WHERE p.pengguna_id = NEW.pengguna_id
          AND p.id <> NEW.id
          AND p.dihapus_pada IS NULL
          AND daterange(p.mulai, p.selesai, '[]') && daterange(NEW.mulai, NEW.selesai, '[]')
    ) THEN
        -- 23P01 = exclusion_violation, sama dengan batasan EXCLUDE.
        -- Pesan tanpa tanggal agar isi data tidak masuk log.
        RAISE EXCEPTION 'periode haid tumpang tindih'
            USING ERRCODE = '23P01', CONSTRAINT = 'periode_haid_tidak_tumpang_tindih';
    END IF;
    RETURN NEW;
END
$$;

CREATE TRIGGER periode_haid_tidak_tumpang_tindih
    BEFORE INSERT OR UPDATE ON periode_haid
    FOR EACH ROW EXECUTE FUNCTION periode_haid_cegah_tumpang_tindih();
