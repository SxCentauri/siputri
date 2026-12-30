-- Akun pengguna dan admin. Data seminimal mungkin: tanpa nomor HP,
-- alamat, atau tanggal lahir.
CREATE TABLE pengguna (
    id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    nama               text NOT NULL,
    email              text NOT NULL,
    -- Hasil bcrypt, bukan kata sandi asli.
    kata_sandi_hash    text NOT NULL,
    peran              text NOT NULL DEFAULT 'pengguna'
                       CHECK (peran IN ('pengguna', 'admin')),
    -- Kode samaran untuk laporan penelitian.
    kode_responden     text UNIQUE,
    persetujuan_pada   timestamptz,
    versi_persetujuan  text,
    -- Waktu server terakhir menerima sinkron; dipakai tanda "belum sinkron".
    terakhir_sinkron   timestamptz,
    aktif              boolean NOT NULL DEFAULT true,
    dibuat_pada        timestamptz NOT NULL DEFAULT now(),
    diperbarui_pada    timestamptz NOT NULL DEFAULT now()
);

-- Email unik tanpa membedakan huruf besar dan kecil.
CREATE UNIQUE INDEX pengguna_email_unik ON pengguna (lower(email));
