package repository

// Akses tabel periode_haid dan kolom pernah_haid. Hanya
// SQL berparameter; aturan "terbaru menang", tumpang tindih, dan tanggal
// masa depan ada di service. Data haid sensitif: galat yang dibungkus di
// sini hanya memuat SQLSTATE (galatKueri), tidak pernah tanggalnya.

import (
	"context"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5"
)

// PeriodeHaid adalah satu baris tabel periode_haid. Tanggal berbentuk
// "YYYY-MM-DD", sama dengan format API dan HP.
type PeriodeHaid struct {
	ID             string
	PenggunaID     string
	Mulai          string
	Selesai        *string // nil: masih berjalan
	DihapusPada    *time.Time
	DibuatPada     time.Time
	DiperbaruiPada time.Time
}

// PernahHaid adalah jawaban "Sudah pernah haid?" beserta waktu jawaban itu
// diubah menurut jam HP. Keduanya nil bila belum pernah dijawab.
type PernahHaid struct {
	Nilai          *bool
	DiperbaruiPada *time.Time
}

const kolomPeriodeHaid = `id::text, pengguna_id::text, to_char(mulai, 'YYYY-MM-DD'),
	to_char(selesai, 'YYYY-MM-DD'), dihapus_pada, dibuat_pada, diperbarui_pada`

func pindaiPeriodeHaid(row pgx.Row) (PeriodeHaid, error) {
	var p PeriodeHaid
	err := row.Scan(&p.ID, &p.PenggunaID, &p.Mulai, &p.Selesai, &p.DihapusPada, &p.DibuatPada, &p.DiperbaruiPada)
	return p, err
}

func kumpulkanPeriodeHaid(rows pgx.Rows, konteks string) ([]PeriodeHaid, error) {
	hasil, err := pgx.CollectRows(rows, func(row pgx.CollectableRow) (PeriodeHaid, error) {
		return pindaiPeriodeHaid(row)
	})
	if err != nil {
		return nil, fmt.Errorf("%s: %w", konteks, galatKueri(err))
	}
	return hasil, nil
}

// KunciPeriodeHaid membaca periode berdasarkan id (milik siapa pun) dan
// menguncinya. Service yang memeriksa pemiliknya.
func (r *SinkronPostgres) KunciPeriodeHaid(ctx context.Context, id string) (PeriodeHaid, error) {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	p, err := pindaiPeriodeHaid(r.q.QueryRow(ctx,
		`SELECT `+kolomPeriodeHaid+` FROM periode_haid WHERE id = $1::uuid FOR UPDATE`, id))
	return p, galatCari("membaca periode haid", err)
}

// PeriodeHaidBertumpang lihat Sinkron.PeriodeHaidBertumpang. Rentang
// memakai daterange inklusif; selesai kosong berarti tanpa batas atas.
func (r *SinkronPostgres) PeriodeHaidBertumpang(ctx context.Context, penggunaID, kecualiID, mulai string,
	selesai *string) ([]PeriodeHaid, error) {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	rows, err := r.q.Query(ctx, `
		SELECT `+kolomPeriodeHaid+` FROM periode_haid
		WHERE pengguna_id = $1::uuid AND id <> $2::uuid AND dihapus_pada IS NULL
		  AND daterange(mulai, selesai, '[]') && daterange($3::date, $4::date, '[]')
		ORDER BY mulai, id`, penggunaID, kecualiID, mulai, selesai)
	if err != nil {
		return nil, fmt.Errorf("mencari periode haid yang tumpang tindih: %w", galatKueri(err))
	}
	return kumpulkanPeriodeHaid(rows, "mencari periode haid yang tumpang tindih")
}

// SimpanPeriodeHaidBaru menyimpan periode yang belum ada di server.
func (r *SinkronPostgres) SimpanPeriodeHaidBaru(ctx context.Context, p PeriodeHaid, diterima time.Time) error {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	_, err := r.q.Exec(ctx, `
		INSERT INTO periode_haid (id, pengguna_id, mulai, selesai, dihapus_pada,
			dibuat_pada, diperbarui_pada, diterima_server_pada)
		VALUES ($1::uuid, $2::uuid, $3::date, $4::date, $5, $6, $7, $8)`,
		p.ID, p.PenggunaID, p.Mulai, p.Selesai, p.DihapusPada, p.DibuatPada, p.DiperbaruiPada, diterima)
	if err != nil {
		return fmt.Errorf("menyimpan periode haid: %w", galatKueri(err))
	}
	return nil
}

// PerbaruiPeriodeHaid mengubah mulai, selesai, dihapus_pada, dan
// diperbarui_pada. dibuat_pada tidak diubah. Kondisi pengguna_id menjadi
// pengaman kedua bila service keliru.
func (r *SinkronPostgres) PerbaruiPeriodeHaid(ctx context.Context, p PeriodeHaid, diterima time.Time) error {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	_, err := r.q.Exec(ctx, `
		UPDATE periode_haid
		SET mulai = $3::date, selesai = $4::date, dihapus_pada = $5, diperbarui_pada = $6,
			diterima_server_pada = $7
		WHERE id = $1::uuid AND pengguna_id = $2::uuid`,
		p.ID, p.PenggunaID, p.Mulai, p.Selesai, p.DihapusPada, p.DiperbaruiPada, diterima)
	if err != nil {
		return fmt.Errorf("memperbarui periode haid: %w", galatKueri(err))
	}
	return nil
}

// PeriodeHaidSejak lihat Sinkron.PeriodeHaidSejak.
func (r *SinkronPostgres) PeriodeHaidSejak(ctx context.Context, penggunaID string, sejak *time.Time) ([]PeriodeHaid, error) {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	// Sinkron penuh (sejak kosong) hanya membawa periode yang tidak dihapus:
	// HP baru tidak butuh periode yang dibatalkan. Sinkron berikutnya
	// membawa penghapusan agar HP lain ikut menghapus.
	rows, err := r.q.Query(ctx, `
		SELECT `+kolomPeriodeHaid+` FROM periode_haid
		WHERE pengguna_id = $1::uuid
		  AND (($2::timestamptz IS NULL AND dihapus_pada IS NULL) OR diterima_server_pada > $2)
		ORDER BY diterima_server_pada, id`, penggunaID, sejak)
	if err != nil {
		return nil, fmt.Errorf("membaca periode haid yang berubah: %w", galatKueri(err))
	}
	return kumpulkanPeriodeHaid(rows, "membaca periode haid yang berubah")
}

// BacaPernahHaid membaca jawaban pernah_haid pengguna.
func (r *SinkronPostgres) BacaPernahHaid(ctx context.Context, penggunaID string) (PernahHaid, error) {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	var p PernahHaid
	err := r.q.QueryRow(ctx, `SELECT pernah_haid, pernah_haid_diperbarui_pada FROM pengguna WHERE id = $1::uuid`,
		penggunaID).Scan(&p.Nilai, &p.DiperbaruiPada)
	return p, galatCari("membaca pernah_haid", err)
}

// SimpanPernahHaid mengganti jawaban pernah_haid pengguna.
func (r *SinkronPostgres) SimpanPernahHaid(ctx context.Context, penggunaID string, p PernahHaid) error {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	_, err := r.q.Exec(ctx, `
		UPDATE pengguna SET pernah_haid = $2, pernah_haid_diperbarui_pada = $3, diperbarui_pada = now()
		WHERE id = $1::uuid`, penggunaID, p.Nilai, p.DiperbaruiPada)
	if err != nil {
		return fmt.Errorf("menyimpan pernah_haid: %w", galatKueri(err))
	}
	return nil
}

// PeriodeHaidPengguna lihat Laporan.PeriodeHaidPengguna.
func (r *LaporanPostgres) PeriodeHaidPengguna(ctx context.Context, penggunaID []string) ([]PeriodeHaid, error) {
	if len(penggunaID) == 0 {
		return nil, nil
	}
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	rows, err := r.pool.Query(ctx, `SELECT `+kolomPeriodeHaid+` FROM periode_haid
		WHERE pengguna_id = ANY($1::uuid[]) AND dihapus_pada IS NULL
		ORDER BY pengguna_id, mulai DESC, id`, penggunaID)
	if err != nil {
		return nil, fmt.Errorf("membaca periode haid pengguna: %w", galatKueri(err))
	}
	return kumpulkanPeriodeHaid(rows, "membaca periode haid pengguna")
}
