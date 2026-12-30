DROP INDEX IF EXISTS log_minum_pengguna_diterima_idx;
DROP INDEX IF EXISTS jadwal_pengguna_diterima_idx;
ALTER TABLE IF EXISTS jadwal DROP COLUMN IF EXISTS diterima_server_pada;
