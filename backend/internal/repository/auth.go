package repository

// Akses tabel pengguna dan refresh_token untuk autentikasi.
// Hanya SQL berparameter; aturan bisnis (rotasi, pemakaian ulang, umur
// token) ada di service.

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"
	"github.com/jackc/pgx/v5/pgxpool"
)

// Batas waktu satu kueri dan satu transaksi.
const (
	BatasWaktuKueri     = 5 * time.Second
	BatasWaktuTransaksi = 10 * time.Second
)

// Kode SQLSTATE PostgreSQL yang ditangani khusus.
const (
	kodeUnikDilanggar     = "23505"
	kodeTeksTidakSah      = "22P02" // misalnya teks bukan UUID
	namaIndeksNomorHPUnik = "pengguna_nomor_hp_unik"
)

// Galat yang diperiksa service.
var (
	ErrTidakDitemukan  = errors.New("data tidak ditemukan")
	ErrNomorHPSudahAda = errors.New("nomor HP sudah terdaftar")
)

// Pengguna adalah satu baris tabel pengguna.
type Pengguna struct {
	ID              string
	Nama            string
	NomorHP         string // E.164; kosong untuk akun lama sebelum migrasi 000006
	KataSandiHash   string
	Peran           string
	Aktif           bool
	TerakhirSinkron *time.Time
	PernahHaid      *bool // nil: belum dijawab
}

// PenggunaBaru adalah data untuk membuat akun. Peran selalu diisi oleh
// service (pendaftaran: "pengguna"; cmd/buat-admin: "admin"), tidak pernah
// dari isian permintaan. Persetujuan kosong (nil) untuk admin.
type PenggunaBaru struct {
	Nama             string
	NomorHP          string // sudah dinormalkan service (E.164)
	KataSandiHash    string
	Peran            string
	PersetujuanPada  *time.Time
	VersiPersetujuan *string
}

// RefreshToken adalah satu baris tabel refresh_token (tanpa hash-nya).
type RefreshToken struct {
	ID              string
	PenggunaID      string
	KedaluwarsaPada time.Time
	DicabutPada     *time.Time
}

// Auth adalah kemampuan penyimpanan yang dibutuhkan service autentikasi.
// Ditulis sebagai interface agar service bisa diuji dengan penyimpanan palsu.
type Auth interface {
	BuatPengguna(ctx context.Context, baru PenggunaBaru) (Pengguna, error)
	CariPenggunaNomorHP(ctx context.Context, nomorHP string) (Pengguna, error)
	CariPenggunaID(ctx context.Context, id string) (Pengguna, error)
	// GantiKataSandi mengganti hash kata sandi satu akun (cmd/atur-sandi).
	GantiKataSandi(ctx context.Context, penggunaID, kataSandiHash string) error
	SimpanRefreshToken(ctx context.Context, penggunaID, tokenHash string, kedaluwarsa time.Time) error
	// KunciRefreshToken membaca token berdasarkan hash dan menguncinya
	// sampai transaksi selesai, agar dua permintaan segarkan dengan token
	// yang sama tidak bisa sama-sama berhasil.
	KunciRefreshToken(ctx context.Context, tokenHash string) (RefreshToken, error)
	CabutRefreshToken(ctx context.Context, tokenHash string, pada time.Time) error
	CabutSemuaRefreshToken(ctx context.Context, penggunaID string, pada time.Time) error
	// Transaksi menjalankan fn dalam satu transaksi. Bila fn mengembalikan
	// galat, semua perubahan di dalamnya dibatalkan.
	Transaksi(ctx context.Context, fn func(Auth) error) error
}

// kueri adalah bagian yang sama dari pool dan transaksi pgx.
type kueri interface {
	Exec(ctx context.Context, sql string, args ...any) (pgconn.CommandTag, error)
	QueryRow(ctx context.Context, sql string, args ...any) pgx.Row
	Query(ctx context.Context, sql string, args ...any) (pgx.Rows, error)
}

// AuthPostgres menyimpan data autentikasi di PostgreSQL.
type AuthPostgres struct {
	pool *pgxpool.Pool // nil bila sedang di dalam transaksi
	q    kueri
}

// BaruAuthPostgres membuat penyimpanan autentikasi dari pool koneksi.
func BaruAuthPostgres(pool *pgxpool.Pool) *AuthPostgres {
	return &AuthPostgres{pool: pool, q: pool}
}

// Transaksi lihat Auth.Transaksi.
func (r *AuthPostgres) Transaksi(ctx context.Context, fn func(Auth) error) error {
	if r.pool == nil {
		// Sudah di dalam transaksi; cukup jalankan.
		return fn(r)
	}
	return jalankanTransaksi(ctx, r.pool, func(tx pgx.Tx) error {
		return fn(&AuthPostgres{q: tx})
	})
}

// jalankanTransaksi membuka transaksi, menjalankan fn, lalu menyimpan
// (commit) bila fn berhasil atau membatalkan semuanya bila fn gagal.
func jalankanTransaksi(ctx context.Context, pool *pgxpool.Pool, fn func(pgx.Tx) error) error {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuTransaksi)
	defer batal()

	tx, err := pool.Begin(ctx)
	if err != nil {
		return fmt.Errorf("memulai transaksi: %w", galatKueri(err))
	}
	// Rollback setelah Commit tidak berbuat apa-apa, jadi aman ditunda.
	defer func() { _ = tx.Rollback(ctx) }()

	if err := fn(tx); err != nil {
		return err
	}
	if err := tx.Commit(ctx); err != nil {
		return fmt.Errorf("menyimpan transaksi: %w", galatKueri(err))
	}
	return nil
}

// BuatPengguna menyimpan akun baru. Nomor HP yang sudah dipakai akun mana
// pun menghasilkan ErrNomorHPSudahAda. Kolom email tidak diisi lagi.
func (r *AuthPostgres) BuatPengguna(ctx context.Context, baru PenggunaBaru) (Pengguna, error) {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()

	p := Pengguna{Nama: baru.Nama, NomorHP: baru.NomorHP, KataSandiHash: baru.KataSandiHash}
	err := r.q.QueryRow(ctx, `
		INSERT INTO pengguna (nama, nomor_hp, kata_sandi_hash, peran, persetujuan_pada, versi_persetujuan)
		VALUES ($1, $2, $3, $4, $5, $6)
		RETURNING id::text, peran, aktif`,
		baru.Nama, baru.NomorHP, baru.KataSandiHash, baru.Peran, baru.PersetujuanPada, baru.VersiPersetujuan,
	).Scan(&p.ID, &p.Peran, &p.Aktif)

	var pgErr *pgconn.PgError
	if errors.As(err, &pgErr) && pgErr.Code == kodeUnikDilanggar &&
		pgErr.ConstraintName == namaIndeksNomorHPUnik {
		return Pengguna{}, ErrNomorHPSudahAda
	}
	if err != nil {
		return Pengguna{}, fmt.Errorf("membuat pengguna: %w", galatKueri(err))
	}
	return p, nil
}

// kolomPengguna dipakai bersama oleh kueri pencarian pengguna. Akun lama
// tanpa nomor HP dibaca sebagai teks kosong.
const kolomPengguna = `id::text, nama, coalesce(nomor_hp, ''), kata_sandi_hash, peran, aktif, terakhir_sinkron,
	pernah_haid`

func pindaiPengguna(row pgx.Row) (Pengguna, error) {
	var p Pengguna
	err := row.Scan(&p.ID, &p.Nama, &p.NomorHP, &p.KataSandiHash, &p.Peran, &p.Aktif, &p.TerakhirSinkron,
		&p.PernahHaid)
	return p, err
}

// CariPenggunaNomorHP mencari akun dengan nomor yang sudah dinormalkan
// (E.164), memakai indeks pengguna_nomor_hp_unik.
func (r *AuthPostgres) CariPenggunaNomorHP(ctx context.Context, nomorHP string) (Pengguna, error) {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()

	p, err := pindaiPengguna(r.q.QueryRow(ctx,
		`SELECT `+kolomPengguna+` FROM pengguna WHERE nomor_hp = $1`, nomorHP))
	return p, galatCari("mencari pengguna lewat nomor HP", err)
}

// GantiKataSandi lihat Auth.GantiKataSandi. diperbarui_pada ikut diisi
// agar perubahan akun tercatat waktunya.
func (r *AuthPostgres) GantiKataSandi(ctx context.Context, penggunaID, kataSandiHash string) error {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()

	tag, err := r.q.Exec(ctx, `
		UPDATE pengguna SET kata_sandi_hash = $2, diperbarui_pada = now()
		WHERE id = $1::uuid`, penggunaID, kataSandiHash)
	if err != nil {
		return fmt.Errorf("mengganti kata sandi: %w", galatKueri(err))
	}
	if tag.RowsAffected() == 0 {
		return ErrTidakDitemukan
	}
	return nil
}

// CariPenggunaID mencari akun berdasarkan id.
func (r *AuthPostgres) CariPenggunaID(ctx context.Context, id string) (Pengguna, error) {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()

	p, err := pindaiPengguna(r.q.QueryRow(ctx,
		`SELECT `+kolomPengguna+` FROM pengguna WHERE id = $1::uuid`, id))
	return p, galatCari("mencari pengguna lewat id", err)
}

// SimpanRefreshToken menyimpan HASH refresh token, bukan token aslinya.
func (r *AuthPostgres) SimpanRefreshToken(ctx context.Context, penggunaID, tokenHash string, kedaluwarsa time.Time) error {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()

	_, err := r.q.Exec(ctx, `
		INSERT INTO refresh_token (pengguna_id, token_hash, kedaluwarsa_pada)
		VALUES ($1::uuid, $2, $3)`,
		penggunaID, tokenHash, kedaluwarsa)
	if err != nil {
		return fmt.Errorf("menyimpan refresh token: %w", galatKueri(err))
	}
	return nil
}

// KunciRefreshToken lihat Auth.KunciRefreshToken. FOR UPDATE hanya berarti
// bila dipanggil di dalam Transaksi.
func (r *AuthPostgres) KunciRefreshToken(ctx context.Context, tokenHash string) (RefreshToken, error) {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()

	var t RefreshToken
	err := r.q.QueryRow(ctx, `
		SELECT id::text, pengguna_id::text, kedaluwarsa_pada, dicabut_pada
		FROM refresh_token
		WHERE token_hash = $1
		FOR UPDATE`, tokenHash,
	).Scan(&t.ID, &t.PenggunaID, &t.KedaluwarsaPada, &t.DicabutPada)
	return t, galatCari("membaca refresh token", err)
}

// CabutRefreshToken menandai satu token dicabut. Token yang sudah dicabut
// tidak diubah, agar waktu pencabutan pertama tetap tercatat.
func (r *AuthPostgres) CabutRefreshToken(ctx context.Context, tokenHash string, pada time.Time) error {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()

	_, err := r.q.Exec(ctx, `
		UPDATE refresh_token SET dicabut_pada = $2
		WHERE token_hash = $1 AND dicabut_pada IS NULL`, tokenHash, pada)
	if err != nil {
		return fmt.Errorf("mencabut refresh token: %w", galatKueri(err))
	}
	return nil
}

// CabutSemuaRefreshToken mencabut semua token aktif milik satu pengguna.
func (r *AuthPostgres) CabutSemuaRefreshToken(ctx context.Context, penggunaID string, pada time.Time) error {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()

	_, err := r.q.Exec(ctx, `
		UPDATE refresh_token SET dicabut_pada = $2
		WHERE pengguna_id = $1::uuid AND dicabut_pada IS NULL`, penggunaID, pada)
	if err != nil {
		return fmt.Errorf("mencabut semua refresh token: %w", galatKueri(err))
	}
	return nil
}

// galatCari mengubah "baris tidak ada" (atau id yang bukan UUID) menjadi
// ErrTidakDitemukan, dan meringkas galat lain agar aman dicatat.
func galatCari(konteks string, err error) error {
	if err == nil {
		return nil
	}
	var pgErr *pgconn.PgError
	if errors.Is(err, pgx.ErrNoRows) || (errors.As(err, &pgErr) && pgErr.Code == kodeTeksTidakSah) {
		return ErrTidakDitemukan
	}
	return fmt.Errorf("%s: %w", konteks, galatKueri(err))
}

// galatKueri meringkas galat kueri untuk log tanpa isi data: hanya kode
// SQLSTATE, batas waktu, atau keterangan umum. Bagian Detail dari galat
// PostgreSQL bisa memuat nilai (misalnya nomor HP), jadi tidak dipakai.
func galatKueri(err error) error {
	var pgErr *pgconn.PgError
	switch {
	case errors.As(err, &pgErr):
		return fmt.Errorf("PostgreSQL menolak (SQLSTATE %s)", pgErr.Code)
	case errors.Is(err, context.DeadlineExceeded):
		return errors.New("melewati batas waktu")
	case errors.Is(err, context.Canceled):
		return errors.New("dibatalkan")
	default:
		return errors.New("galat database")
	}
}
