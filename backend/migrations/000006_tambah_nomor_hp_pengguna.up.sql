-- Nomor HP menjadi pengenal akun untuk masuk, menggantikan email.
-- Pola "expand": kolom baru ditambah, kolom email dibiarkan tetapi boleh
-- kosong dan tidak dipakai lagi oleh kode. Kolom email dihapus dengan
-- migrasi terpisah sebelum rilis produksi.

-- Disimpan dalam bentuk E.164 (+628...), dinormalkan oleh server.
-- Boleh kosong hanya untuk akun lama yang dibuat sebelum migrasi ini;
-- akun baru selalu diisi oleh kode.
ALTER TABLE pengguna ADD COLUMN nomor_hp text;

-- Pengaman terakhir bila ada yang menyimpan tanpa lewat normalisasi server.
-- Polanya sama dengan polaNomorHP di internal/service/nomor_hp.go.
ALTER TABLE pengguna ADD CONSTRAINT pengguna_nomor_hp_format
    CHECK (nomor_hp ~ '^\+628[1-9][0-9]{7,10}$');

-- Satu nomor untuk satu akun. Karena semua nomor sudah dalam satu bentuk,
-- 0812... dan +62812... tidak bisa terdaftar dua kali.
CREATE UNIQUE INDEX pengguna_nomor_hp_unik ON pengguna (nomor_hp);

ALTER TABLE pengguna ALTER COLUMN email DROP NOT NULL;
