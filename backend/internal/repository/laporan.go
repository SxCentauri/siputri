package repository

// Bacaan untuk endpoint admin. Hanya SELECT: admin tidak
// pernah mengubah data pengguna (docs/07). Perhitungan status dan
// kepatuhan ada di service.

import (
	"context"
	"fmt"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// PenggunaRingkas adalah data akun yang boleh dilihat admin. Sengaja tanpa
// kata_sandi_hash dan tanpa token apa pun.
type PenggunaRingkas struct {
	ID              string
	Nama            string
	NomorHP         *string // E.164; nil untuk akun lama sebelum migrasi 000006
	KodeResponden   *string
	Aktif           bool
	DibuatPada      time.Time
	TerakhirSinkron *time.Time
}

// SaringanPengguna adalah pencarian dan paginasi daftar pengguna.
type SaringanPengguna struct {
	Cari string // dicari di nama dan kode responden; kosong berarti semua
	// CariNomor adalah potongan nomor dari service.PolaCariNomorHP (misalnya
	// 0812 menjadi +62812), dicari di nomor_hp. Kosong: nomor tidak dicari.
	CariNomor string
	// SedangHaid nil: tidak disaring. true/false: hanya pengguna yang
	// sedang (atau tidak sedang) haid pada TanggalHaid.
	SedangHaid  *bool
	TanggalHaid string
	Batas       int
	Lewati      int
}

// Laporan adalah kemampuan baca yang dibutuhkan service admin.
type Laporan interface {
	// DaftarPengguna mengembalikan satu halaman pengguna berperan
	// "pengguna" dan jumlah seluruh hasil pencarian.
	DaftarPengguna(ctx context.Context, s SaringanPengguna) ([]PenggunaRingkas, int, error)
	// SemuaPengguna mengembalikan semua pengguna berperan "pengguna".
	SemuaPengguna(ctx context.Context) ([]PenggunaRingkas, error)
	// CariPengguna mencari satu pengguna berperan "pengguna". Akun admin
	// atau id yang tidak ada: ErrTidakDitemukan.
	CariPengguna(ctx context.Context, id string) (PenggunaRingkas, error)
	// JadwalPengguna mengembalikan semua jadwal milik pengguna-pengguna
	// itu, termasuk yang dihapus lunak.
	JadwalPengguna(ctx context.Context, penggunaID []string) ([]Jadwal, error)
	// LogPengguna mengembalikan log milik pengguna-pengguna itu dengan
	// tanggal_terjadwal dari dari sampai sampai (keduanya ikut).
	LogPengguna(ctx context.Context, penggunaID []string, dari, sampai string) ([]LogMinum, error)
	// PeriodeHaidPengguna mengembalikan periode haid yang tidak dihapus
	// milik pengguna-pengguna itu, terbaru lebih dulu.
	PeriodeHaidPengguna(ctx context.Context, penggunaID []string) ([]PeriodeHaid, error)
}

// LaporanPostgres membaca data laporan dari PostgreSQL.
type LaporanPostgres struct {
	pool *pgxpool.Pool
}

// BaruLaporanPostgres membuat pembaca laporan dari pool koneksi.
func BaruLaporanPostgres(pool *pgxpool.Pool) *LaporanPostgres {
	return &LaporanPostgres{pool: pool}
}

const kolomPenggunaRingkas = `id::text, nama, nomor_hp, kode_responden, aktif, dibuat_pada, terakhir_sinkron`

func pindaiPenggunaRingkas(row pgx.Row) (PenggunaRingkas, error) {
	var p PenggunaRingkas
	err := row.Scan(&p.ID, &p.Nama, &p.NomorHP, &p.KodeResponden, &p.Aktif, &p.DibuatPada, &p.TerakhirSinkron)
	return p, err
}

// polaCari mengubah teks pencarian menjadi pola ILIKE. Tanda %, _, dan \
// dari admin di-escape agar dicari apa adanya, bukan sebagai pola.
func polaCari(cari string) string {
	ganti := strings.NewReplacer(`\`, `\\`, `%`, `\%`, `_`, `\_`)
	return "%" + ganti.Replace(cari) + "%"
}

// DaftarPengguna lihat Laporan.DaftarPengguna. Diurutkan menurut nama
// (tanpa membedakan huruf besar kecil), lalu id agar urutan halaman tetap.
func (r *LaporanPostgres) DaftarPengguna(ctx context.Context, s SaringanPengguna) ([]PenggunaRingkas, int, error) {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()

	// Sedang haid pada tanggal T: ada periode yang tidak dihapus dengan
	// mulai <= T dan (selesai kosong atau selesai >= T). Aturan yang sama
	// dengan service.SedangHaidPada.
	const saring = `FROM pengguna WHERE peran = 'pengguna'
		AND ($1 = '' OR nama ILIKE $2 OR coalesce(kode_responden, '') ILIKE $2
			OR ($3 <> '' AND nomor_hp LIKE $4))
		AND ($5::boolean IS NULL OR $5 = EXISTS (
			SELECT 1 FROM periode_haid h
			WHERE h.pengguna_id = pengguna.id AND h.dihapus_pada IS NULL
			  AND h.mulai <= $6::date AND (h.selesai IS NULL OR h.selesai >= $6::date)))`
	pola, polaNomor := polaCari(s.Cari), polaCari(s.CariNomor)
	var tanggal *string
	if s.SedangHaid != nil {
		tanggal = &s.TanggalHaid
	}

	var total int
	if err := r.pool.QueryRow(ctx, `SELECT count(*) `+saring,
		s.Cari, pola, s.CariNomor, polaNomor, s.SedangHaid, tanggal).Scan(&total); err != nil {
		return nil, 0, fmt.Errorf("menghitung pengguna: %w", galatKueri(err))
	}
	rows, err := r.pool.Query(ctx, `SELECT `+kolomPenggunaRingkas+` `+saring+`
		ORDER BY lower(nama), id LIMIT $7 OFFSET $8`,
		s.Cari, pola, s.CariNomor, polaNomor, s.SedangHaid, tanggal, s.Batas, s.Lewati)
	if err != nil {
		return nil, 0, fmt.Errorf("membaca daftar pengguna: %w", galatKueri(err))
	}
	daftar, err := kumpulkanPengguna(rows)
	return daftar, total, err
}

// SemuaPengguna lihat Laporan.SemuaPengguna.
func (r *LaporanPostgres) SemuaPengguna(ctx context.Context) ([]PenggunaRingkas, error) {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	rows, err := r.pool.Query(ctx, `SELECT `+kolomPenggunaRingkas+`
		FROM pengguna WHERE peran = 'pengguna' ORDER BY lower(nama), id`)
	if err != nil {
		return nil, fmt.Errorf("membaca semua pengguna: %w", galatKueri(err))
	}
	return kumpulkanPengguna(rows)
}

// CariPengguna lihat Laporan.CariPengguna.
func (r *LaporanPostgres) CariPengguna(ctx context.Context, id string) (PenggunaRingkas, error) {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	p, err := pindaiPenggunaRingkas(r.pool.QueryRow(ctx, `SELECT `+kolomPenggunaRingkas+`
		FROM pengguna WHERE id = $1::uuid AND peran = 'pengguna'`, id))
	return p, galatCari("membaca pengguna", err)
}

// JadwalPengguna lihat Laporan.JadwalPengguna.
func (r *LaporanPostgres) JadwalPengguna(ctx context.Context, penggunaID []string) ([]Jadwal, error) {
	if len(penggunaID) == 0 {
		return nil, nil
	}
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	rows, err := r.pool.Query(ctx, `SELECT `+kolomJadwal+` FROM jadwal
		WHERE pengguna_id = ANY($1::uuid[]) ORDER BY pengguna_id, tanggal_mulai, jam, id`, penggunaID)
	if err != nil {
		return nil, fmt.Errorf("membaca jadwal pengguna: %w", galatKueri(err))
	}
	hasil, err := pgx.CollectRows(rows, func(row pgx.CollectableRow) (Jadwal, error) { return pindaiJadwal(row) })
	if err != nil {
		return nil, fmt.Errorf("membaca jadwal pengguna: %w", galatKueri(err))
	}
	return hasil, nil
}

// LogPengguna lihat Laporan.LogPengguna.
func (r *LaporanPostgres) LogPengguna(ctx context.Context, penggunaID []string, dari, sampai string) ([]LogMinum, error) {
	if len(penggunaID) == 0 {
		return nil, nil
	}
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	rows, err := r.pool.Query(ctx, `SELECT `+kolomLog+` FROM log_minum
		WHERE pengguna_id = ANY($1::uuid[]) AND tanggal_terjadwal BETWEEN $2::date AND $3::date
		ORDER BY tanggal_terjadwal, id`, penggunaID, dari, sampai)
	if err != nil {
		return nil, fmt.Errorf("membaca log pengguna: %w", galatKueri(err))
	}
	hasil, err := pgx.CollectRows(rows, func(row pgx.CollectableRow) (LogMinum, error) { return pindaiLog(row) })
	if err != nil {
		return nil, fmt.Errorf("membaca log pengguna: %w", galatKueri(err))
	}
	return hasil, nil
}

func kumpulkanPengguna(rows pgx.Rows) ([]PenggunaRingkas, error) {
	hasil, err := pgx.CollectRows(rows, func(row pgx.CollectableRow) (PenggunaRingkas, error) {
		return pindaiPenggunaRingkas(row)
	})
	if err != nil {
		return nil, fmt.Errorf("membaca pengguna: %w", galatKueri(err))
	}
	return hasil, nil
}
