package repository

// Tes migrasi 000007 (periode haid) terhadap
// siputri_test. Data contoh disiapkan siapkanDataContoh di migrasi_test.go:
// A punya periode selesai 1-5 Nov 2026, periode terbuka sejak 1 Des 2026,
// dan periode 10-12 Okt 2026 yang sudah dihapus lunak.

import (
	"context"
	"testing"
)

const sisipHaid = `INSERT INTO periode_haid (id, pengguna_id, mulai, selesai, dihapus_pada)
	VALUES (gen_random_uuid(), $1, $2::date, $3::date, $4::timestamptz)`

// batasanPeriodeHaid berisi percobaan yang dijalankan periksaBatasan.
func batasanPeriodeHaid() []kasusBatasan {
	tanpa := (*string)(nil)
	sekarang := "2026-12-10T00:00:00Z"
	return []kasusBatasan{
		{nama: "haid: periode selesai yang sah diterima",
			sql: sisipHaid, args: []any{idPenggunaA, "2026-11-10", "2026-11-14", tanpa}},
		{nama: "haid: mulai dan selesai di hari yang sama diterima",
			sql: sisipHaid, args: []any{idPenggunaA, "2026-11-20", "2026-11-20", tanpa}},
		{nama: "haid: selesai sebelum mulai ditolak",
			sql: sisipHaid, args: []any{idPenggunaA, "2026-11-14", "2026-11-10", tanpa}, mauKode: "23514"},
		{nama: "haid: 31 hari (mulai dan selesai ikut) diterima",
			sql: sisipHaid, args: []any{idPenggunaA, "2026-09-01", "2026-10-01", tanpa}},
		{nama: "haid: 32 hari ditolak",
			sql: sisipHaid, args: []any{idPenggunaA, "2026-09-01", "2026-10-02", tanpa}, mauKode: "23514"},
		{nama: "haid: periode terbuka kedua ditolak",
			sql: sisipHaid, args: []any{idPenggunaA, "2026-12-05", tanpa, tanpa}, mauKode: "23P01"},
		{nama: "haid: periode terbuka sebelum periode terbuka lain ditolak",
			sql: sisipHaid, args: []any{idPenggunaA, "2026-11-20", tanpa, tanpa}, mauKode: "23P01"},
		{nama: "haid: tumpang tindih dengan periode selesai ditolak",
			sql: sisipHaid, args: []any{idPenggunaA, "2026-11-04", "2026-11-08", tanpa}, mauKode: "23P01"},
		{nama: "haid: bersentuhan di hari selesai ditolak (hari selesai ikut dihitung)",
			sql: sisipHaid, args: []any{idPenggunaA, "2026-11-05", "2026-11-07", tanpa}, mauKode: "23P01"},
		{nama: "haid: tepat sesudah hari selesai diterima",
			sql: sisipHaid, args: []any{idPenggunaA, "2026-11-06", "2026-11-07", tanpa}},
		{nama: "haid: periode selesai yang memotong periode terbuka ditolak",
			sql: sisipHaid, args: []any{idPenggunaA, "2026-12-20", "2026-12-22", tanpa}, mauKode: "23P01"},
		{nama: "haid: periode yang dihapus tidak dihitung tumpang tindih",
			sql: sisipHaid, args: []any{idPenggunaA, "2026-10-11", "2026-10-11", tanpa}},
		{nama: "haid: periode baru yang langsung dihapus tidak diperiksa tumpang tindih",
			sql: sisipHaid, args: []any{idPenggunaA, "2026-11-02", "2026-11-03", &sekarang}},
		{nama: "haid: tanggal sama milik pengguna lain diterima",
			sql: sisipHaid, args: []any{idPenggunaB, "2026-11-01", "2026-11-05", tanpa}},
		{nama: "haid: pengguna yang tidak ada ditolak",
			sql: sisipHaid, args: []any{"00000000-0000-4000-8000-0000000000ff", "2026-11-01", "2026-11-05", tanpa},
			mauKode: "23503"},
		{nama: "haid: tanpa id ditolak (ID dibuat di HP)",
			sql:  `INSERT INTO periode_haid (pengguna_id, mulai) VALUES ($1, '2026-08-01')`,
			args: []any{idPenggunaA}, mauKode: "23502"},
		{nama: "haid: tanpa mulai ditolak",
			sql:  `INSERT INTO periode_haid (id, pengguna_id) VALUES (gen_random_uuid(), $1)`,
			args: []any{idPenggunaA}, mauKode: "23502"},
		{nama: "haid: menggeser periode selesai tanpa tumpang tindih diterima",
			sql:  `UPDATE periode_haid SET selesai = '2026-11-30', mulai = '2026-11-20' WHERE id = $1`,
			args: []any{idHaidSelesai}},
		{nama: "haid: memperpanjang periode selesai ke dalam periode terbuka ditolak",
			sql:  `UPDATE periode_haid SET mulai = '2026-11-25', selesai = '2026-12-02' WHERE id = $1`,
			args: []any{idHaidSelesai}, mauKode: "23P01"},
		{nama: "haid: menutup periode terbuka diterima",
			sql:  `UPDATE periode_haid SET selesai = '2026-12-06' WHERE id = $1`,
			args: []any{idHaidTerbuka}},
		{nama: "haid: menghapus lunak periode terbuka diterima",
			sql:  `UPDATE periode_haid SET dihapus_pada = now() WHERE id = $1`,
			args: []any{idHaidTerbuka}},
		{nama: "haid: pernah_haid boleh kosong, benar, atau salah",
			sql: `INSERT INTO pengguna (nama, nomor_hp, kata_sandi_hash, pernah_haid)
				VALUES ('D', '+6281200000011', 'hash', NULL), ('E', '+6281200000012', 'hash', true),
				       ('F', '+6281200000013', 'hash', false)`},
	}
}

// TestMigrasiPeriodeHaidTurun memastikan down 000007 aman di database bersih,
// menghapus tabel, fungsi, dan kolom barunya tanpa menyentuh data lain, lalu
// up bisa dijalankan lagi.
func TestMigrasiPeriodeHaidTurun(t *testing.T) {
	conn := sambungDatabaseTes(t)
	up, down := daftarMigrasi(t)
	ke := urutanMigrasi(t, up, "000007_")
	turun7 := down[:len(down)-ke]
	naik7 := up[ke:]

	jalankanSemua(t, conn, down)
	// Down 000007 di database kosong tidak boleh gagal.
	jalankanSemua(t, conn, turun7)
	jalankanSemua(t, conn, up)
	t.Cleanup(func() { jalankanSemua(t, conn, down) })

	eksekusi(t, conn, `INSERT INTO pengguna (id, nama, nomor_hp, kata_sandi_hash, pernah_haid)
		VALUES ($1, 'A', '+6281200000001', 'hash', true)`, idPenggunaA)
	eksekusi(t, conn, `INSERT INTO periode_haid (id, pengguna_id, mulai) VALUES ($1, $2, '2026-12-01')`,
		idHaidTerbuka, idPenggunaA)

	jalankanSemua(t, conn, turun7)

	ctx := context.Background()
	var adaTabel, adaFungsi, adaKolom bool
	err := conn.QueryRow(ctx, `SELECT
		EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'periode_haid'),
		EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'periode_haid_cegah_tumpang_tindih'),
		EXISTS (SELECT 1 FROM information_schema.columns
			WHERE table_name = 'pengguna' AND column_name IN ('pernah_haid', 'pernah_haid_diperbarui_pada'))`).
		Scan(&adaTabel, &adaFungsi, &adaKolom)
	if err != nil {
		t.Fatalf("memeriksa sisa: %v", err)
	}
	if adaTabel || adaFungsi || adaKolom {
		t.Errorf("sisa setelah down: tabel %v, fungsi %v, kolom %v", adaTabel, adaFungsi, adaKolom)
	}
	var nama string
	if err := conn.QueryRow(ctx, `SELECT nama FROM pengguna WHERE id = $1`, idPenggunaA).Scan(&nama); err != nil {
		t.Errorf("akun A hilang setelah down 000007: %v", err)
	}

	jalankanSemua(t, conn, naik7)
	eksekusi(t, conn, `INSERT INTO periode_haid (id, pengguna_id, mulai) VALUES ($1, $2, '2026-12-01')`,
		idHaidTerbuka, idPenggunaA)
}
