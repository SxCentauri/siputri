package repository

// Akses tabel jadwal dan log_minum (periode haid di periode_haid.go) untuk POST
// /sinkron. Hanya SQL berparameter; aturan "terbaru menang", konflik log, dan
// pemeriksaan pemilik ada di service.

import (
	"context"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// Jadwal adalah satu baris tabel jadwal. Jam berbentuk "HH:MM" dan tanggal
// "YYYY-MM-DD", sama dengan format API dan HP.
type Jadwal struct {
	ID             string
	PenggunaID     string
	Jam            string
	ZonaWaktu      string
	TanggalMulai   string
	TanggalSelesai *string
	// HariMinggu: hari minum mingguan, 1 (Senin) sampai 7 (Minggu). nil
	// untuk jadwal lama yang belum memilih hari.
	HariMinggu     *int
	DihapusPada    *time.Time
	DibuatPada     time.Time
	DiperbaruiPada time.Time
}

// LogMinum adalah satu baris tabel log_minum.
type LogMinum struct {
	ID               string
	PenggunaID       string
	JadwalID         string
	TanggalTerjadwal string
	Status           string
	JumlahTunda      int
	DikonfirmasiPada time.Time
}

// Sinkron adalah kemampuan penyimpanan yang dibutuhkan service sinkron.
type Sinkron interface {
	// KunciPengguna mengunci baris pengguna sampai transaksi selesai, agar
	// dua sinkron milik pengguna yang sama berjalan bergantian, lalu
	// mengembalikan jam database saat itu sebagai waktu_server.
	KunciPengguna(ctx context.Context, penggunaID string) (time.Time, error)
	KunciJadwal(ctx context.Context, id string) (Jadwal, error)
	SimpanJadwalBaru(ctx context.Context, j Jadwal, diterima time.Time) error
	// PerbaruiJadwal hanya mengubah kolom yang boleh berubah: tanggal_selesai,
	// dihapus_pada, dan diperbarui_pada.
	PerbaruiJadwal(ctx context.Context, j Jadwal, diterima time.Time) error
	KunciLog(ctx context.Context, id string) (LogMinum, error)
	CariLogTanggal(ctx context.Context, jadwalID, tanggal string) (LogMinum, error)
	SimpanLogBaru(ctx context.Context, l LogMinum, diterima time.Time) error
	PerbaruiTerakhirSinkron(ctx context.Context, penggunaID string, waktu time.Time) error
	// JadwalSejak dan LogSejak mengembalikan data pengguna yang diterima
	// server SETELAH sejak; sejak nil berarti semua.
	JadwalSejak(ctx context.Context, penggunaID string, sejak *time.Time) ([]Jadwal, error)
	LogSejak(ctx context.Context, penggunaID string, sejak *time.Time) ([]LogMinum, error)

	// Periode haid, lihat periode_haid.go.
	KunciPeriodeHaid(ctx context.Context, id string) (PeriodeHaid, error)
	// PeriodeHaidBertumpang mengembalikan periode pengguna yang tidak
	// dihapus, selain kecualiID, yang tumpang tindih dengan rentang
	// mulai sampai selesai (keduanya ikut; selesai nil berarti tanpa batas).
	PeriodeHaidBertumpang(ctx context.Context, penggunaID, kecualiID, mulai string, selesai *string) ([]PeriodeHaid, error)
	SimpanPeriodeHaidBaru(ctx context.Context, p PeriodeHaid, diterima time.Time) error
	PerbaruiPeriodeHaid(ctx context.Context, p PeriodeHaid, diterima time.Time) error
	// PeriodeHaidSejak: sejak nil berarti semua periode yang tidak dihapus;
	// selain itu semua yang diterima server SETELAH sejak, termasuk yang
	// dihapus.
	PeriodeHaidSejak(ctx context.Context, penggunaID string, sejak *time.Time) ([]PeriodeHaid, error)
	BacaPernahHaid(ctx context.Context, penggunaID string) (PernahHaid, error)
	SimpanPernahHaid(ctx context.Context, penggunaID string, p PernahHaid) error

	Transaksi(ctx context.Context, fn func(Sinkron) error) error
}

// SinkronPostgres menyimpan data sinkron di PostgreSQL.
type SinkronPostgres struct {
	pool *pgxpool.Pool // nil bila sedang di dalam transaksi
	q    kueri
}

// BaruSinkronPostgres membuat penyimpanan sinkron dari pool koneksi.
func BaruSinkronPostgres(pool *pgxpool.Pool) *SinkronPostgres {
	return &SinkronPostgres{pool: pool, q: pool}
}

// Transaksi lihat Auth.Transaksi.
func (r *SinkronPostgres) Transaksi(ctx context.Context, fn func(Sinkron) error) error {
	if r.pool == nil {
		return fn(r)
	}
	return jalankanTransaksi(ctx, r.pool, func(tx pgx.Tx) error {
		return fn(&SinkronPostgres{q: tx})
	})
}

// KunciPengguna lihat Sinkron.KunciPengguna. clock_timestamp() diambil
// SETELAH kunci didapat, sehingga sinkron berikutnya milik pengguna yang
// sama selalu mendapat waktu yang lebih besar.
func (r *SinkronPostgres) KunciPengguna(ctx context.Context, penggunaID string) (time.Time, error) {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()

	var ada int
	err := r.q.QueryRow(ctx, `SELECT 1 FROM pengguna WHERE id = $1::uuid FOR UPDATE`, penggunaID).Scan(&ada)
	if err := galatCari("mengunci pengguna", err); err != nil {
		return time.Time{}, err
	}
	var waktu time.Time
	if err := r.q.QueryRow(ctx, `SELECT clock_timestamp()`).Scan(&waktu); err != nil {
		return time.Time{}, fmt.Errorf("membaca jam database: %w", galatKueri(err))
	}
	return waktu, nil
}

const kolomJadwal = `id::text, pengguna_id::text, to_char(jam, 'HH24:MI'), zona_waktu,
	to_char(tanggal_mulai, 'YYYY-MM-DD'), to_char(tanggal_selesai, 'YYYY-MM-DD'),
	dihapus_pada, dibuat_pada, diperbarui_pada, hari_minggu::int`

func pindaiJadwal(row pgx.Row) (Jadwal, error) {
	var j Jadwal
	err := row.Scan(&j.ID, &j.PenggunaID, &j.Jam, &j.ZonaWaktu, &j.TanggalMulai,
		&j.TanggalSelesai, &j.DihapusPada, &j.DibuatPada, &j.DiperbaruiPada, &j.HariMinggu)
	return j, err
}

// KunciJadwal membaca jadwal berdasarkan id (milik siapa pun) dan
// menguncinya. Service yang memeriksa pemiliknya.
func (r *SinkronPostgres) KunciJadwal(ctx context.Context, id string) (Jadwal, error) {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	j, err := pindaiJadwal(r.q.QueryRow(ctx,
		`SELECT `+kolomJadwal+` FROM jadwal WHERE id = $1::uuid FOR UPDATE`, id))
	return j, galatCari("membaca jadwal", err)
}

// SimpanJadwalBaru menyimpan jadwal yang belum ada di server.
func (r *SinkronPostgres) SimpanJadwalBaru(ctx context.Context, j Jadwal, diterima time.Time) error {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	_, err := r.q.Exec(ctx, `
		INSERT INTO jadwal (id, pengguna_id, jam, zona_waktu, tanggal_mulai, tanggal_selesai,
			dihapus_pada, dibuat_pada, diperbarui_pada, diterima_server_pada, hari_minggu)
		VALUES ($1::uuid, $2::uuid, $3::time, $4, $5::date, $6::date, $7, $8, $9, $10, $11::smallint)`,
		j.ID, j.PenggunaID, j.Jam, j.ZonaWaktu, j.TanggalMulai, j.TanggalSelesai,
		j.DihapusPada, j.DibuatPada, j.DiperbaruiPada, diterima, j.HariMinggu)
	if err != nil {
		return fmt.Errorf("menyimpan jadwal: %w", galatKueri(err))
	}
	return nil
}

// PerbaruiJadwal lihat Sinkron.PerbaruiJadwal. Kondisi pengguna_id menjadi
// pengaman kedua bila service keliru.
func (r *SinkronPostgres) PerbaruiJadwal(ctx context.Context, j Jadwal, diterima time.Time) error {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	_, err := r.q.Exec(ctx, `
		UPDATE jadwal
		SET tanggal_selesai = $3::date, dihapus_pada = $4, diperbarui_pada = $5,
			diterima_server_pada = $6
		WHERE id = $1::uuid AND pengguna_id = $2::uuid`,
		j.ID, j.PenggunaID, j.TanggalSelesai, j.DihapusPada, j.DiperbaruiPada, diterima)
	if err != nil {
		return fmt.Errorf("memperbarui jadwal: %w", galatKueri(err))
	}
	return nil
}

const kolomLog = `id::text, pengguna_id::text, jadwal_id::text,
	to_char(tanggal_terjadwal, 'YYYY-MM-DD'), status, jumlah_tunda, dikonfirmasi_pada`

func pindaiLog(row pgx.Row) (LogMinum, error) {
	var l LogMinum
	err := row.Scan(&l.ID, &l.PenggunaID, &l.JadwalID, &l.TanggalTerjadwal,
		&l.Status, &l.JumlahTunda, &l.DikonfirmasiPada)
	return l, err
}

// KunciLog membaca log berdasarkan id (milik siapa pun) dan menguncinya.
func (r *SinkronPostgres) KunciLog(ctx context.Context, id string) (LogMinum, error) {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	l, err := pindaiLog(r.q.QueryRow(ctx,
		`SELECT `+kolomLog+` FROM log_minum WHERE id = $1::uuid FOR UPDATE`, id))
	return l, galatCari("membaca log", err)
}

// CariLogTanggal mencari log untuk satu jadwal pada satu tanggal.
func (r *SinkronPostgres) CariLogTanggal(ctx context.Context, jadwalID, tanggal string) (LogMinum, error) {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	l, err := pindaiLog(r.q.QueryRow(ctx,
		`SELECT `+kolomLog+` FROM log_minum WHERE jadwal_id = $1::uuid AND tanggal_terjadwal = $2::date`,
		jadwalID, tanggal))
	return l, galatCari("mencari log", err)
}

// SimpanLogBaru menyimpan log yang belum ada di server.
func (r *SinkronPostgres) SimpanLogBaru(ctx context.Context, l LogMinum, diterima time.Time) error {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	_, err := r.q.Exec(ctx, `
		INSERT INTO log_minum (id, pengguna_id, jadwal_id, tanggal_terjadwal, status,
			jumlah_tunda, dikonfirmasi_pada, diterima_server_pada)
		VALUES ($1::uuid, $2::uuid, $3::uuid, $4::date, $5, $6, $7, $8)`,
		l.ID, l.PenggunaID, l.JadwalID, l.TanggalTerjadwal, l.Status,
		l.JumlahTunda, l.DikonfirmasiPada, diterima)
	if err != nil {
		return fmt.Errorf("menyimpan log: %w", galatKueri(err))
	}
	return nil
}

// PerbaruiTerakhirSinkron mencatat waktu sinkron sukses pengguna.
func (r *SinkronPostgres) PerbaruiTerakhirSinkron(ctx context.Context, penggunaID string, waktu time.Time) error {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	_, err := r.q.Exec(ctx,
		`UPDATE pengguna SET terakhir_sinkron = $2 WHERE id = $1::uuid`, penggunaID, waktu)
	if err != nil {
		return fmt.Errorf("memperbarui terakhir_sinkron: %w", galatKueri(err))
	}
	return nil
}

// JadwalSejak lihat Sinkron.JadwalSejak.
func (r *SinkronPostgres) JadwalSejak(ctx context.Context, penggunaID string, sejak *time.Time) ([]Jadwal, error) {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	rows, err := r.q.Query(ctx, `
		SELECT `+kolomJadwal+` FROM jadwal
		WHERE pengguna_id = $1::uuid AND ($2::timestamptz IS NULL OR diterima_server_pada > $2)
		ORDER BY diterima_server_pada, id`, penggunaID, sejak)
	if err != nil {
		return nil, fmt.Errorf("membaca jadwal yang berubah: %w", galatKueri(err))
	}
	hasil, err := pgx.CollectRows(rows, func(row pgx.CollectableRow) (Jadwal, error) { return pindaiJadwal(row) })
	if err != nil {
		return nil, fmt.Errorf("membaca jadwal yang berubah: %w", galatKueri(err))
	}
	return hasil, nil
}

// LogSejak lihat Sinkron.LogSejak.
func (r *SinkronPostgres) LogSejak(ctx context.Context, penggunaID string, sejak *time.Time) ([]LogMinum, error) {
	ctx, batal := context.WithTimeout(ctx, BatasWaktuKueri)
	defer batal()
	rows, err := r.q.Query(ctx, `
		SELECT `+kolomLog+` FROM log_minum
		WHERE pengguna_id = $1::uuid AND ($2::timestamptz IS NULL OR diterima_server_pada > $2)
		ORDER BY diterima_server_pada, id`, penggunaID, sejak)
	if err != nil {
		return nil, fmt.Errorf("membaca log yang berubah: %w", galatKueri(err))
	}
	hasil, err := pgx.CollectRows(rows, func(row pgx.CollectableRow) (LogMinum, error) { return pindaiLog(row) })
	if err != nil {
		return nil, fmt.Errorf("membaca log yang berubah: %w", galatKueri(err))
	}
	return hasil, nil
}
