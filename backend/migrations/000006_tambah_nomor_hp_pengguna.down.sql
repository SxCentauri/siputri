-- Kembali ke email sebagai kolom wajib. Akun yang dibuat dengan nomor HP
-- tidak punya email, jadi diberi alamat pengganti berdomain .invalid
-- (domain yang tidak pernah ada, RFC 2606) yang memuat nomornya, supaya
-- NOT NULL bisa dipasang lagi tanpa menghapus akun dan nomornya tidak hilang.
--
-- Dibungkus pemeriksaan keberadaan kolom agar berkas ini aman dijalankan
-- pada database yang belum punya kolom nomor_hp (pembersihan tes),
-- seperti IF EXISTS di migrasi down lain.
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = current_schema()
          AND table_name = 'pengguna' AND column_name = 'nomor_hp'
    ) THEN
        UPDATE pengguna
        SET email = 'hp' || coalesce(substr(nomor_hp, 2), id::text) || '@nomor-hp.invalid'
        WHERE email IS NULL;
        ALTER TABLE pengguna ALTER COLUMN email SET NOT NULL;
    END IF;
END
$$;

DROP INDEX IF EXISTS pengguna_nomor_hp_unik;
ALTER TABLE IF EXISTS pengguna DROP CONSTRAINT IF EXISTS pengguna_nomor_hp_format;
ALTER TABLE IF EXISTS pengguna DROP COLUMN IF EXISTS nomor_hp;
