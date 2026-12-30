// Package repository berisi akses ke PostgreSQL lewat pool koneksi pgx.
package repository

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5/pgconn"
	"github.com/jackc/pgx/v5/pgxpool"
)

// BatasWaktuSambung membatasi lama mencoba tersambung ke database.
const BatasWaktuSambung = 5 * time.Second

// ErrDatabaseURLTidakValid dikembalikan bila DATABASE_URL tidak bisa dibaca.
// Galat asli dari pgx tidak diteruskan karena bisa memuat isi alamat.
var ErrDatabaseURLTidakValid = errors.New("DATABASE_URL tidak valid; periksa formatnya di backend/.env")

// Database membungkus pool koneksi pgx.
type Database struct {
	Pool *pgxpool.Pool
}

// Buka membuat pool koneksi dan memastikan database bisa dijangkau.
// Pemanggil wajib memanggil Tutup saat server berhenti.
func Buka(ctx context.Context, databaseURL string) (*Database, error) {
	cfg, err := pgxpool.ParseConfig(databaseURL)
	if err != nil {
		return nil, ErrDatabaseURLTidakValid
	}
	if cfg.ConnConfig.ConnectTimeout == 0 {
		cfg.ConnConfig.ConnectTimeout = BatasWaktuSambung
	}

	ctx, batal := context.WithTimeout(ctx, BatasWaktuSambung)
	defer batal()

	pool, err := pgxpool.NewWithConfig(ctx, cfg)
	if err != nil {
		return nil, fmt.Errorf("membuat pool koneksi: %w", galatAman(err))
	}

	db := &Database{Pool: pool}
	if err := db.Periksa(ctx); err != nil {
		pool.Close()
		return nil, err
	}
	return db, nil
}

// Periksa melakukan ping ke database. Batas waktu diatur pemanggil lewat ctx.
// Galat yang dikembalikan sudah aman dicatat di log.
func (d *Database) Periksa(ctx context.Context) error {
	if err := d.Pool.Ping(ctx); err != nil {
		return fmt.Errorf("ping database: %w", galatAman(err))
	}
	return nil
}

// Tutup menutup semua koneksi di pool.
func (d *Database) Tutup() {
	d.Pool.Close()
}

// galatAman meringkas galat pgx menjadi teks yang aman untuk log.
//
// Galat koneksi pgx bisa memuat nama host, nama pengguna, dan nama database
// (bagian dari DATABASE_URL). Karena itu yang dicatat hanya jenisnya:
// kode SQLSTATE dari PostgreSQL (misalnya 28P01 = kata sandi salah,
// 3D000 = database tidak ada), batas waktu, atau galat sambungan umum.
func galatAman(err error) error {
	var pgErr *pgconn.PgError
	switch {
	case errors.As(err, &pgErr):
		return fmt.Errorf("PostgreSQL menolak (SQLSTATE %s)", pgErr.Code)
	case errors.Is(err, context.DeadlineExceeded):
		return errors.New("melewati batas waktu")
	case errors.Is(err, context.Canceled):
		return errors.New("dibatalkan")
	default:
		return errors.New("tidak bisa tersambung (periksa PostgreSQL berjalan dan isi DATABASE_URL)")
	}
}
