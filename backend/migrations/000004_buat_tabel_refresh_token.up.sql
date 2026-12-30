-- Refresh token disimpan sebagai hash, bukan token asli (docs/07).
CREATE TABLE refresh_token (
    id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    pengguna_id       uuid NOT NULL REFERENCES pengguna (id) ON DELETE CASCADE,
    token_hash        text NOT NULL UNIQUE,
    kedaluwarsa_pada  timestamptz NOT NULL,
    -- Terisi saat keluar atau saat token diganti.
    dicabut_pada      timestamptz,
    dibuat_pada       timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX refresh_token_pengguna_idx ON refresh_token (pengguna_id);
