package repository

// Tes migrasi terhadap database KHUSUS TES (siputri_test).
//
// Alamatnya diberikan lewat variabel lingkungan TEST_DATABASE_URL (dimuat
// dengan scripts/muat-env.ps1; tes ini tidak membaca .env). Bila kosong, tes
// dilewati dengan pesan jelas. Bila terisi tetapi nama databasenya bukan
// siputri_test, atau database tidak terjangkau, tes GAGAL, supaya tidak
// pernah menyentuh database asli dan tidak lolos diam-diam.
//
// Berkas SQL dijalankan langsung lewat pgx dengan urutan yang sama seperti
// golang-migrate.

import (
	"context"
	"errors"
	"strings"
	"testing"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"

	"siputri/internal/ujidb"
)

// UUID tetap untuk data contoh (bukan data responden).
const (
	idPenggunaA = "00000000-0000-4000-8000-00000000000a"
	idPenggunaB = "00000000-0000-4000-8000-00000000000b"
	idJadwalA   = "00000000-0000-4000-8000-0000000000a1"
	idLogA      = "00000000-0000-4000-8000-0000000000c1"
	idLogLain   = "00000000-0000-4000-8000-0000000000c2"
	// Periode haid contoh milik A: satu selesai, satu terbuka, satu dihapus.
	idHaidSelesai = "00000000-0000-4000-8000-0000000000d1"
	idHaidTerbuka = "00000000-0000-4000-8000-0000000000d2"
	idHaidDihapus = "00000000-0000-4000-8000-0000000000d3"
)

func TestMigrasi(t *testing.T) {
	conn := sambungDatabaseTes(t)
	up, down := daftarMigrasi(t)

	// Bersihkan sisa tes sebelumnya, lalu up, down, up.
	jalankanSemua(t, conn, down)
	jalankanSemua(t, conn, up)
	jalankanSemua(t, conn, down)
	if sisa := daftarTabel(t, conn); len(sisa) > 0 {
		t.Fatalf("setelah down masih ada tabel: %v", sisa)
	}
	jalankanSemua(t, conn, up)
	t.Cleanup(func() { jalankanSemua(t, conn, down) })

	mau := []string{"jadwal", "log_minum", "pengguna", "periode_haid", "refresh_token"}
	if ada := daftarTabel(t, conn); strings.Join(ada, ",") != strings.Join(mau, ",") {
		t.Fatalf("tabel = %v, mau %v", ada, mau)
	}

	t.Run("kolom waktu memakai zona waktu", func(t *testing.T) {
		periksaKolomWaktu(t, conn)
	})
	t.Run("batasan", func(t *testing.T) {
		siapkanDataContoh(t, conn)
		periksaBatasan(t, conn)
	})
	t.Run("hapus pengguna ikut menghapus datanya", func(t *testing.T) {
		periksaHapusBerantai(t, conn)
	})
}

// Pembantu di bawah meneruskan ke paket ujidb, yang memegang penjaga
// siputri_test dan dipakai bersama tes lain.

func sambungDatabaseTes(t *testing.T) *pgx.Conn {
	t.Helper()
	return ujidb.Sambung(t)
}

func daftarMigrasi(t *testing.T) (up, down []string) {
	t.Helper()
	return ujidb.DaftarMigrasi(t)
}

func jalankanSemua(t *testing.T, conn *pgx.Conn, berkas []string) {
	t.Helper()
	ujidb.JalankanSemua(t, conn, berkas)
}

func daftarTabel(t *testing.T, conn *pgx.Conn) []string {
	t.Helper()
	rows, err := conn.Query(context.Background(),
		`SELECT table_name FROM information_schema.tables
		 WHERE table_schema = 'public' AND table_name <> 'schema_migrations'
		 ORDER BY table_name`)
	if err != nil {
		t.Fatalf("membaca daftar tabel: %v", err)
	}
	nama, err := pgx.CollectRows(rows, pgx.RowTo[string])
	if err != nil {
		t.Fatalf("membaca daftar tabel: %v", err)
	}
	return nama
}

// periksaKolomWaktu memastikan semua kolom waktu bertipe timestamptz.
func periksaKolomWaktu(t *testing.T, conn *pgx.Conn) {
	rows, err := conn.Query(context.Background(),
		`SELECT table_name || '.' || column_name, data_type
		 FROM information_schema.columns
		 WHERE table_schema = 'public'
		   AND (column_name LIKE '%\_pada' OR column_name = 'terakhir_sinkron')`)
	if err != nil {
		t.Fatalf("membaca kolom: %v", err)
	}
	type kolom struct{ Nama, Tipe string }
	daftar, err := pgx.CollectRows(rows, pgx.RowToStructByPos[kolom])
	if err != nil {
		t.Fatalf("membaca kolom: %v", err)
	}
	if len(daftar) == 0 {
		t.Fatal("tidak ada kolom waktu ditemukan")
	}
	for _, k := range daftar {
		if k.Tipe != "timestamp with time zone" {
			t.Errorf("%s bertipe %s, mau timestamptz", k.Nama, k.Tipe)
		}
	}
}

func eksekusi(t *testing.T, conn *pgx.Conn, sql string, args ...any) {
	t.Helper()
	if _, err := conn.Exec(context.Background(), sql, args...); err != nil {
		t.Fatalf("menyiapkan data: %v", err)
	}
}

// siapkanDataContoh membuat dua pengguna, satu jadwal milik A, dan satu log.
func siapkanDataContoh(t *testing.T, conn *pgx.Conn) {
	t.Helper()
	// A memakai nomor HP (akun baru); B memakai email seperti akun
	// lama sebelum migrasi 000006.
	eksekusi(t, conn, `INSERT INTO pengguna (id, nama, nomor_hp, email, kata_sandi_hash)
		VALUES ($1, 'A', '+6281200000001', 'a@contoh.test', 'hash'), ($2, 'B', NULL, 'b@contoh.test', 'hash')`,
		idPenggunaA, idPenggunaB)
	eksekusi(t, conn, `INSERT INTO jadwal (id, pengguna_id, jam, tanggal_mulai)
		VALUES ($1, $2, '07:00', '2026-12-01')`, idJadwalA, idPenggunaA)
	eksekusi(t, conn, `INSERT INTO log_minum
		(id, pengguna_id, jadwal_id, tanggal_terjadwal, status, dikonfirmasi_pada)
		VALUES ($1, $2, $3, '2026-12-01', 'diminum', now())`,
		idLogA, idPenggunaA, idJadwalA)
	eksekusi(t, conn, `INSERT INTO periode_haid (id, pengguna_id, mulai, selesai, dihapus_pada)
		VALUES ($1, $4, '2026-11-01', '2026-11-05', NULL),
		       ($2, $4, '2026-12-01', NULL, NULL),
		       ($3, $4, '2026-10-10', '2026-10-12', now())`,
		idHaidSelesai, idHaidTerbuka, idHaidDihapus, idPenggunaA)
}

// kasusBatasan adalah satu percobaan SQL beserta SQLSTATE yang diharapkan.
type kasusBatasan struct {
	nama    string
	sql     string
	args    []any
	mauKode string // SQLSTATE; kosong berarti harus berhasil
}

// periksaBatasan mencoba data yang harus ditolak database. Setiap percobaan
// berjalan di transaksi sendiri yang dibatalkan, agar tidak saling memengaruhi.
func periksaBatasan(t *testing.T, conn *pgx.Conn) {
	const sisipLog = `INSERT INTO log_minum
		(id, pengguna_id, jadwal_id, tanggal_terjadwal, status, jumlah_tunda, dikonfirmasi_pada)
		VALUES ($1, $2, $3, $4, $5, $6, now())`

	tes := []kasusBatasan{
		{
			nama: "log sah diterima",
			sql:  sisipLog,
			args: []any{idLogLain, idPenggunaA, idJadwalA, "2026-12-02", "dilewati", 3},
		},
		{
			nama:    "log ganda untuk jadwal dan tanggal yang sama ditolak",
			sql:     sisipLog,
			args:    []any{idLogLain, idPenggunaA, idJadwalA, "2026-12-01", "diminum", 0},
			mauKode: "23505", // unique_violation
		},
		{
			nama:    "jumlah_tunda 4 ditolak",
			sql:     sisipLog,
			args:    []any{idLogLain, idPenggunaA, idJadwalA, "2026-12-02", "diminum", 4},
			mauKode: "23514", // check_violation
		},
		{
			nama:    "jumlah_tunda negatif ditolak",
			sql:     sisipLog,
			args:    []any{idLogLain, idPenggunaA, idJadwalA, "2026-12-02", "diminum", -1},
			mauKode: "23514",
		},
		{
			nama:    "status terlewat tidak boleh disimpan",
			sql:     sisipLog,
			args:    []any{idLogLain, idPenggunaA, idJadwalA, "2026-12-02", "terlewat", 0},
			mauKode: "23514",
		},
		{
			nama:    "status belum tidak boleh disimpan",
			sql:     sisipLog,
			args:    []any{idLogLain, idPenggunaA, idJadwalA, "2026-12-02", "belum", 0},
			mauKode: "23514",
		},
		{
			nama:    "log pengguna B untuk jadwal milik A ditolak",
			sql:     sisipLog,
			args:    []any{idLogLain, idPenggunaB, idJadwalA, "2026-12-02", "diminum", 0},
			mauKode: "23503", // foreign_key_violation
		},
		{
			nama: "peran tidak sah ditolak",
			sql: `INSERT INTO pengguna (nama, email, kata_sandi_hash, peran)
				VALUES ('C', 'c@contoh.test', 'hash', 'superadmin')`,
			mauKode: "23514",
		},
		{
			nama: "email sama dengan huruf berbeda ditolak",
			sql: `INSERT INTO pengguna (nama, email, kata_sandi_hash)
				VALUES ('C', 'A@Contoh.Test', 'hash')`,
			mauKode: "23505",
		},
		{
			nama: "akun dengan nomor HP tanpa email diterima",
			sql: `INSERT INTO pengguna (nama, nomor_hp, kata_sandi_hash)
				VALUES ('C', '+6289912345678', 'hash')`,
		},
		{
			nama: "nomor HP ganda ditolak",
			sql: `INSERT INTO pengguna (nama, nomor_hp, kata_sandi_hash)
				VALUES ('C', '+6281200000001', 'hash')`,
			mauKode: "23505",
		},
		{
			nama: "nomor HP berawalan 0 ditolak database (harus E.164)",
			sql: `INSERT INTO pengguna (nama, nomor_hp, kata_sandi_hash)
				VALUES ('C', '081200000002', 'hash')`,
			mauKode: "23514",
		},
		{
			nama: "nomor telepon rumah ditolak database",
			sql: `INSERT INTO pengguna (nama, nomor_hp, kata_sandi_hash)
				VALUES ('C', '+622112345678', 'hash')`,
			mauKode: "23514",
		},
		{
			nama: "nomor HP terlalu panjang ditolak database",
			sql: `INSERT INTO pengguna (nama, nomor_hp, kata_sandi_hash)
				VALUES ('C', '+628123456789012', 'hash')`,
			mauKode: "23514",
		},
		{
			nama: "jadwal tanpa id ditolak (ID dibuat di HP)",
			sql: `INSERT INTO jadwal (pengguna_id, jam, tanggal_mulai)
				VALUES ($1, '08:00', '2026-12-01')`,
			args:    []any{idPenggunaA},
			mauKode: "23502", // not_null_violation
		},
		{
			nama: "tanggal_selesai sebelum tanggal_mulai ditolak",
			sql: `INSERT INTO jadwal (id, pengguna_id, jam, tanggal_mulai, tanggal_selesai)
				VALUES (gen_random_uuid(), $1, '08:00', '2026-12-05', '2026-12-04')`,
			args:    []any{idPenggunaA},
			mauKode: "23514",
		},
	}

	tes = append(tes, batasanPeriodeHaid()...)

	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			ctx := context.Background()
			tx, err := conn.Begin(ctx)
			if err != nil {
				t.Fatalf("memulai transaksi: %v", err)
			}
			defer tx.Rollback(ctx) // Selalu dibatalkan; data uji tidak disimpan.

			_, err = tx.Exec(ctx, tt.sql, tt.args...)
			if tt.mauKode == "" {
				if err != nil {
					t.Fatalf("seharusnya diterima, ternyata: %v", err)
				}
				return
			}
			var pgErr *pgconn.PgError
			if !errors.As(err, &pgErr) {
				t.Fatalf("seharusnya ditolak dengan SQLSTATE %s, ternyata galat = %v", tt.mauKode, err)
			}
			if pgErr.Code != tt.mauKode {
				t.Errorf("SQLSTATE = %s (%s), mau %s", pgErr.Code, pgErr.ConstraintName, tt.mauKode)
			}
		})
	}
}

// periksaHapusBerantai memastikan menghapus pengguna ikut menghapus jadwal dan
// log miliknya (penghapusan akun atas permintaan responden, docs/07).
func periksaHapusBerantai(t *testing.T, conn *pgx.Conn) {
	ctx := context.Background()
	tx, err := conn.Begin(ctx)
	if err != nil {
		t.Fatalf("memulai transaksi: %v", err)
	}
	defer tx.Rollback(ctx) // Selalu dibatalkan; data uji tidak disimpan.

	if _, err := tx.Exec(ctx, `DELETE FROM pengguna WHERE id = $1`, idPenggunaA); err != nil {
		t.Fatalf("menghapus pengguna: %v", err)
	}
	var jadwal, log, haid int
	err = tx.QueryRow(ctx, `SELECT
		(SELECT count(*) FROM jadwal WHERE pengguna_id = $1),
		(SELECT count(*) FROM log_minum WHERE pengguna_id = $1),
		(SELECT count(*) FROM periode_haid WHERE pengguna_id = $1)`, idPenggunaA).Scan(&jadwal, &log, &haid)
	if err != nil {
		t.Fatalf("menghitung sisa data: %v", err)
	}
	if jadwal != 0 || log != 0 || haid != 0 {
		t.Errorf("sisa jadwal = %d, log = %d, periode haid = %d; mau semua 0", jadwal, log, haid)
	}
}

// TestMigrasiNomorHPTurun memastikan down 000006 tidak gagal dan tidak
// menghapus akun yang dibuat dengan nomor HP (tanpa email), lalu up bisa
// dijalankan lagi.
func TestMigrasiNomorHPTurun(t *testing.T) {
	conn := sambungDatabaseTes(t)
	up, down := daftarMigrasi(t)
	// Migrasi sesudah 000006 diturunkan lebih dulu, lalu 000006 sendiri.
	ke := urutanMigrasi(t, up, "000006_")
	turunSampai6 := down[:len(down)-ke]
	naikDari6 := up[ke:]
	jalankanSemua(t, conn, down)
	jalankanSemua(t, conn, up)
	t.Cleanup(func() { jalankanSemua(t, conn, down) })

	eksekusi(t, conn, `INSERT INTO pengguna (id, nama, nomor_hp, kata_sandi_hash)
		VALUES ($1, 'A', '+6281200000001', 'hash')`, idPenggunaA)
	eksekusi(t, conn, `INSERT INTO pengguna (id, nama, email, kata_sandi_hash)
		VALUES ($1, 'B', 'b@contoh.test', 'hash')`, idPenggunaB)

	jalankanSemua(t, conn, turunSampai6)

	ctx := context.Background()
	var emailA, emailB string
	if err := conn.QueryRow(ctx, `SELECT email FROM pengguna WHERE id = $1`, idPenggunaA).Scan(&emailA); err != nil {
		t.Fatalf("akun A hilang setelah down: %v", err)
	}
	if emailA != "hp6281200000001@nomor-hp.invalid" {
		t.Errorf("email pengganti A = %q", emailA)
	}
	if err := conn.QueryRow(ctx, `SELECT email FROM pengguna WHERE id = $1`, idPenggunaB).Scan(&emailB); err != nil || emailB != "b@contoh.test" {
		t.Errorf("email B = %q, %v; mau tidak berubah", emailB, err)
	}
	var bolehKosong string
	if err := conn.QueryRow(ctx, `SELECT is_nullable FROM information_schema.columns
		WHERE table_name = 'pengguna' AND column_name = 'email'`).Scan(&bolehKosong); err != nil || bolehKosong != "NO" {
		t.Errorf("email is_nullable = %q, %v; mau NO", bolehKosong, err)
	}
	var adaNomor bool
	if err := conn.QueryRow(ctx, `SELECT EXISTS (SELECT 1 FROM information_schema.columns
		WHERE table_name = 'pengguna' AND column_name = 'nomor_hp')`).Scan(&adaNomor); err != nil || adaNomor {
		t.Errorf("kolom nomor_hp masih ada setelah down (%v)", err)
	}

	// Naik lagi: akun lama tetap ada, nomor_hp kosong, email boleh kosong.
	jalankanSemua(t, conn, naikDari6)
	eksekusi(t, conn, `INSERT INTO pengguna (nama, nomor_hp, kata_sandi_hash)
		VALUES ('C', '+6281200000003', 'hash')`)
}

// urutanMigrasi mengembalikan posisi berkas berawalan nomor itu di daftar up.
func urutanMigrasi(t *testing.T, up []string, nomor string) int {
	t.Helper()
	for i, u := range up {
		if strings.Contains(u, nomor) {
			return i
		}
	}
	t.Fatalf("migrasi %s tidak ditemukan", nomor)
	return 0
}
