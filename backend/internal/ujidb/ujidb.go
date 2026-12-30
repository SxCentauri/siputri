// Package ujidb berisi pembantu KHUSUS TES untuk database siputri_test.
//
// Paket ini hanya diimpor oleh berkas _test.go. Alamat database diambil
// dari TEST_DATABASE_URL (dimuat dengan scripts/muat-env.ps1; paket ini
// tidak membaca .env). Penjaganya:
//   - variabel kosong: tes dilewati dengan pesan jelas;
//   - nama database bukan siputri_test atau tidak terjangkau: tes GAGAL,
//     supaya database asli tidak pernah tersentuh dan tes tidak lolos
//     diam-diam.
//
// Berkas migrasi dijalankan langsung lewat pgx dengan urutan yang sama
// seperti golang-migrate.
package ujidb

import (
	"context"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"runtime"
	"sort"
	"strings"
	"testing"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"
	"github.com/jackc/pgx/v5/pgxpool"
)

// NamaDatabase adalah satu-satunya database yang boleh dipakai tes.
const NamaDatabase = "siputri_test"

const batasWaktu = 10 * time.Second

// kunciTes adalah nomor kunci advisory PostgreSQL. go test menjalankan
// beberapa paket bersamaan; tanpa kunci ini dua paket bisa menjalankan
// migrasi ke siputri_test pada saat yang sama dan saling merusak.
const (
	kunciTes         = 2026120401
	batasTungguKunci = 2 * time.Minute
)

// alamat membaca TEST_DATABASE_URL dan menerapkan penjaga nama.
func alamat(t *testing.T) string {
	t.Helper()
	url := strings.TrimSpace(os.Getenv("TEST_DATABASE_URL"))
	if url == "" {
		t.Skip("TEST_DATABASE_URL kosong; tes database dilewati. " +
			"Isi di backend/.env lalu jalankan scripts/muat-env.ps1 (lihat backend/README.md).")
	}
	cfg, err := pgx.ParseConfig(url)
	if err != nil {
		// Galat asli tidak dicetak karena bisa memuat isi alamat.
		t.Fatal("TEST_DATABASE_URL tidak valid")
	}
	if cfg.Database != NamaDatabase {
		t.Fatalf("TEST_DATABASE_URL harus menunjuk database %q; tes dihentikan agar database lain tidak tersentuh",
			NamaDatabase)
	}
	return url
}

// Sambung membuka satu koneksi ke siputri_test, atau melewati/gagal sesuai
// penjaga. Koneksi ditutup otomatis setelah tes.
func Sambung(t *testing.T) *pgx.Conn {
	t.Helper()
	url := alamat(t)
	ctx, batal := context.WithTimeout(context.Background(), batasWaktu)
	defer batal()
	conn, err := pgx.Connect(ctx, url)
	if err != nil {
		t.Fatalf("tidak bisa tersambung ke %s: %v", NamaDatabase, GalatAman(err))
	}
	t.Cleanup(func() { conn.Close(context.Background()) })

	// Kunci dilepas otomatis saat koneksi ditutup di akhir tes. Pembersihan
	// lain yang didaftarkan sesudah ini berjalan lebih dulu, masih di
	// bawah kunci.
	ctxKunci, batalKunci := context.WithTimeout(context.Background(), batasTungguKunci)
	defer batalKunci()
	if _, err := conn.Exec(ctxKunci, "SELECT pg_advisory_lock($1)", kunciTes); err != nil {
		t.Fatalf("menunggu giliran memakai %s: %v", NamaDatabase, GalatAman(err))
	}
	return conn
}

// Pool menyiapkan database bersih untuk satu tes: semua migrasi down lalu
// up, dan down lagi setelah tes selesai. Mengembalikan pool koneksi.
func Pool(t *testing.T) *pgxpool.Pool {
	t.Helper()
	conn := Sambung(t)
	up, down := DaftarMigrasi(t)
	JalankanSemua(t, conn, down)
	JalankanSemua(t, conn, up)
	t.Cleanup(func() { JalankanSemua(t, conn, down) })

	ctx, batal := context.WithTimeout(context.Background(), batasWaktu)
	defer batal()
	pool, err := pgxpool.New(ctx, alamat(t))
	if err != nil {
		t.Fatalf("membuat pool: %v", GalatAman(err))
	}
	t.Cleanup(pool.Close)
	return pool
}

// folderMigrasi menunjuk backend/migrations dari letak berkas ini, sehingga
// bisa dipakai dari paket mana pun.
func folderMigrasi(t *testing.T) string {
	t.Helper()
	_, berkasIni, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatal("letak paket ujidb tidak diketahui")
	}
	return filepath.Join(filepath.Dir(berkasIni), "..", "..", "migrations")
}

// DaftarMigrasi mengembalikan berkas up (urut naik) dan down (urut turun),
// dan memastikan setiap up punya pasangan down.
func DaftarMigrasi(t *testing.T) (up, down []string) {
	t.Helper()
	folder := folderMigrasi(t)
	up, err := filepath.Glob(filepath.Join(folder, "*.up.sql"))
	if err != nil || len(up) == 0 {
		t.Fatalf("berkas migrasi up tidak ditemukan di %s", folder)
	}
	sort.Strings(up)
	for _, u := range up {
		d := strings.TrimSuffix(u, ".up.sql") + ".down.sql"
		if _, err := os.Stat(d); err != nil {
			t.Fatalf("%s tidak punya pasangan down", filepath.Base(u))
		}
		down = append(down, d)
	}
	sort.Sort(sort.Reverse(sort.StringSlice(down)))
	return up, down
}

// JalankanSemua menjalankan setiap berkas SQL secara utuh. Protokol sederhana
// dipakai karena satu berkas berisi beberapa pernyataan, sama seperti
// golang-migrate.
func JalankanSemua(t *testing.T, conn *pgx.Conn, berkas []string) {
	t.Helper()
	for _, b := range berkas {
		isi, err := os.ReadFile(b)
		if err != nil {
			t.Fatalf("membaca %s: %v", filepath.Base(b), err)
		}
		ctx, batal := context.WithTimeout(context.Background(), batasWaktu)
		_, err = conn.PgConn().Exec(ctx, string(isi)).ReadAll()
		batal()
		var pgErr *pgconn.PgError
		if errors.As(err, &pgErr) {
			// Pesan galat SQL migrasi tidak memuat rahasia dan perlu untuk
			// mencari kesalahan di berkas.
			t.Fatalf("menjalankan %s: %s (SQLSTATE %s)", filepath.Base(b), pgErr.Message, pgErr.Code)
		}
		if err != nil {
			t.Fatalf("menjalankan %s: %v", filepath.Base(b), GalatAman(err))
		}
	}
}

// GalatAman meringkas galat database agar isi alamat tidak tercetak.
func GalatAman(err error) error {
	var pgErr *pgconn.PgError
	switch {
	case errors.As(err, &pgErr):
		return fmt.Errorf("PostgreSQL menolak (SQLSTATE %s)", pgErr.Code)
	case errors.Is(err, context.DeadlineExceeded):
		return errors.New("melewati batas waktu")
	default:
		return errors.New("tidak bisa tersambung (periksa PostgreSQL berjalan dan isi TEST_DATABASE_URL)")
	}
}
