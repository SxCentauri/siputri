package service

// Sinkronisasi (docs/03, docs/05). Satu permintaan diproses
// dalam satu transaksi:
//  1. kunci baris pengguna dan ambil waktu_server dari database;
//  2. proses jadwal (terbaru menang menurut diperbarui_pada);
//  3. proses log (tidak bisa diubah; konflik tanggal mempertahankan yang lama);
//  4. proses periode haid dan jawaban pernah_haid (periode_haid.go);
//  5. catat terakhir_sinkron;
//  6. kembalikan data yang berubah sejak "sejak", ditambah versi server untuk
//     item yang tidak diterapkan.
// Item yang salah masuk daftar ditolak tanpa menggagalkan item lain.

import (
	"context"
	"errors"
	"regexp"
	"strings"
	"time"
	_ "time/tzdata" // data zona waktu ikut dalam program, tidak bergantung pada sistem server

	"siputri/internal/repository"
)

// BatasItemSinkron adalah jumlah maksimal jadwal, log, dan periode haid
// per permintaan, masing-masing.
const BatasItemSinkron = 500

// Alasan penolakan item. Umum, tanpa isi data.
const (
	AlasanDataTidakValid          = "data_tidak_valid"
	AlasanIDTidakDapatDipakai     = "id_tidak_dapat_dipakai"
	AlasanPerubahanTidakDiizinkan = "perubahan_tidak_diizinkan"
	AlasanJadwalTidakDitemukan    = "jadwal_tidak_ditemukan"
	AlasanTanggalDiLuarJadwal     = "tanggal_di_luar_jadwal"
)

// Jenis item pada daftar ditolak.
const (
	JenisJadwal   = "jadwal"
	JenisLogMinum = "log_minum"
)

// zonaCadangan dipakai bila zona jadwal di database tidak dikenal.
const zonaCadangan = "Asia/Jakarta"

// JadwalMasuk adalah satu jadwal kiriman HP, masih berupa teks agar setiap
// item bisa divalidasi sendiri-sendiri.
type JadwalMasuk struct {
	ID             string
	Jam            string
	ZonaWaktu      string
	HariMinggu     *int
	TanggalMulai   string
	TanggalSelesai *string
	DihapusPada    *string
	DibuatPada     string
	DiperbaruiPada string
}

// LogMasuk adalah satu log kiriman HP.
type LogMasuk struct {
	ID               string
	JadwalID         string
	TanggalTerjadwal string
	Status           string
	JumlahTunda      int
	DikonfirmasiPada string
}

// PermintaanSinkron adalah isi POST /sinkron yang sudah dibaca handler.
type PermintaanSinkron struct {
	Sejak       *time.Time
	Jadwal      []JadwalMasuk
	LogMinum    []LogMasuk
	PeriodeHaid []PeriodeHaidMasuk
	// Profil nil berarti tidak dikirim (jawaban di server tidak berubah).
	Profil *ProfilMasuk
}

// Ditolak adalah satu item yang tidak diterima.
type Ditolak struct {
	Jenis  string
	ID     string
	Alasan string
}

// HasilSinkron adalah balasan POST /sinkron.
type HasilSinkron struct {
	WaktuServer time.Time
	Jadwal      []repository.Jadwal
	LogMinum    []repository.LogMinum
	PeriodeHaid []repository.PeriodeHaid
	// Profil selalu berisi jawaban pernah_haid yang tersimpan di server.
	Profil  repository.PernahHaid
	Ditolak []Ditolak
}

// ErrTerlaluBanyakItem dikembalikan bila batas item terlampaui.
var ErrTerlaluBanyakItem = errors.New("terlalu banyak item dalam satu permintaan sinkron")

// Sinkron adalah service sinkronisasi.
type Sinkron struct {
	repo repository.Sinkron
}

// BaruSinkron membuat service sinkronisasi.
func BaruSinkron(repo repository.Sinkron) *Sinkron {
	return &Sinkron{repo: repo}
}

// pengumpul menampung hasil selama satu transaksi.
type pengumpul struct {
	ditolak       []Ditolak
	kembaliJadwal map[string]repository.Jadwal
	kembaliLog    map[string]repository.LogMinum
	kembaliHaid   map[string]repository.PeriodeHaid
}

func (k *pengumpul) tolak(jenis, id, alasan string) {
	if len(id) > 64 {
		id = id[:64] // id rusak tidak dipantulkan utuh
	}
	k.ditolak = append(k.ditolak, Ditolak{Jenis: jenis, ID: id, Alasan: alasan})
}

// Sinkron memproses kiriman satu pengguna. penggunaID WAJIB berasal dari
// access token, bukan dari isi permintaan.
func (s *Sinkron) Sinkron(ctx context.Context, penggunaID string, p PermintaanSinkron) (HasilSinkron, error) {
	if len(p.Jadwal) > BatasItemSinkron || len(p.LogMinum) > BatasItemSinkron ||
		len(p.PeriodeHaid) > BatasItemSinkron {
		return HasilSinkron{}, ErrTerlaluBanyakItem
	}

	var hasil HasilSinkron
	err := s.repo.Transaksi(ctx, func(repo repository.Sinkron) error {
		waktu, err := repo.KunciPengguna(ctx, penggunaID)
		if errors.Is(err, repository.ErrTidakDitemukan) {
			return ErrPenggunaTidakAda
		}
		if err != nil {
			return err
		}

		k := &pengumpul{
			kembaliJadwal: map[string]repository.Jadwal{},
			kembaliLog:    map[string]repository.LogMinum{},
			kembaliHaid:   map[string]repository.PeriodeHaid{},
		}
		// Jadwal lebih dulu, agar log untuk jadwal baru di kiriman yang
		// sama bisa diterima.
		for _, j := range p.Jadwal {
			if err := prosesJadwal(ctx, repo, penggunaID, j, waktu, k); err != nil {
				return err
			}
		}
		for _, l := range p.LogMinum {
			if err := prosesLog(ctx, repo, penggunaID, l, waktu, k); err != nil {
				return err
			}
		}
		if err := prosesSemuaPeriodeHaid(ctx, repo, penggunaID, p.PeriodeHaid, waktu, k); err != nil {
			return err
		}
		if err := prosesProfil(ctx, repo, penggunaID, p.Profil, k); err != nil {
			return err
		}
		if err := repo.PerbaruiTerakhirSinkron(ctx, penggunaID, waktu); err != nil {
			return err
		}

		hasil, err = susunBalasan(ctx, repo, penggunaID, p.Sejak, waktu, k)
		return err
	})
	if err != nil {
		return HasilSinkron{}, err
	}
	return hasil, nil
}

// prosesJadwal menerapkan satu jadwal. Galat yang dikembalikan hanya galat
// database; masalah isi item masuk daftar ditolak.
func prosesJadwal(ctx context.Context, repo repository.Sinkron, penggunaID string,
	m JadwalMasuk, waktu time.Time, k *pengumpul) error {
	baru, ok := bacaJadwal(m, penggunaID)
	if !ok {
		k.tolak(JenisJadwal, m.ID, AlasanDataTidakValid)
		return nil
	}

	lama, err := repo.KunciJadwal(ctx, baru.ID)
	if errors.Is(err, repository.ErrTidakDitemukan) {
		return repo.SimpanJadwalBaru(ctx, baru, waktu)
	}
	if err != nil {
		return err
	}

	switch {
	case lama.PenggunaID != penggunaID:
		// Alasan sama dengan id yang tidak bisa dipakai karena sebab lain,
		// dan data pemilik lain tidak dikembalikan.
		k.tolak(JenisJadwal, baru.ID, AlasanIDTidakDapatDipakai)
	case lama.Jam != baru.Jam || lama.TanggalMulai != baru.TanggalMulai || lama.ZonaWaktu != baru.ZonaWaktu ||
		!hariSama(lama.HariMinggu, baru.HariMinggu):
		// Jam, tanggal_mulai, zona, dan hari_minggu tidak boleh berubah:
		// mengganti hari berarti jadwal baru, agar kejadian yang sudah lewat
		// tidak berubah.
		k.tolak(JenisJadwal, baru.ID, AlasanPerubahanTidakDiizinkan)
		k.kembaliJadwal[lama.ID] = lama
	case baru.DiperbaruiPada.After(lama.DiperbaruiPada):
		return repo.PerbaruiJadwal(ctx, baru, waktu)
	case baru.DiperbaruiPada.Before(lama.DiperbaruiPada):
		// Versi server lebih baru: tidak ditimpa, dikirim balik ke HP.
		k.kembaliJadwal[lama.ID] = lama
	}
	// Waktu sama: kiriman ulang, tidak ada yang berubah.
	return nil
}

// prosesLog menerapkan satu log. Log yang sudah tersimpan tidak pernah
// diubah.
func prosesLog(ctx context.Context, repo repository.Sinkron, penggunaID string,
	m LogMasuk, waktu time.Time, k *pengumpul) error {
	baru, ok := bacaLog(m, penggunaID)
	if !ok {
		k.tolak(JenisLogMinum, m.ID, AlasanDataTidakValid)
		return nil
	}

	lama, err := repo.KunciLog(ctx, baru.ID)
	switch {
	case err == nil && lama.PenggunaID != penggunaID:
		k.tolak(JenisLogMinum, baru.ID, AlasanIDTidakDapatDipakai)
		return nil
	case err == nil:
		if !logSama(lama, baru) {
			// Isi berbeda: yang tersimpan dipertahankan dan dikirim balik.
			k.kembaliLog[lama.ID] = lama
		}
		return nil
	case !errors.Is(err, repository.ErrTidakDitemukan):
		return err
	}

	jadwal, err := repo.KunciJadwal(ctx, baru.JadwalID)
	if errors.Is(err, repository.ErrTidakDitemukan) || (err == nil && jadwal.PenggunaID != penggunaID) {
		// Jadwal pengguna lain diperlakukan sama dengan jadwal yang tidak
		// ada, agar keberadaannya tidak bocor.
		k.tolak(JenisLogMinum, baru.ID, AlasanJadwalTidakDitemukan)
		return nil
	}
	if err != nil {
		return err
	}
	if !tanggalDalamJadwal(baru.TanggalTerjadwal, jadwal, waktu) {
		k.tolak(JenisLogMinum, baru.ID, AlasanTanggalDiLuarJadwal)
		return nil
	}

	konflik, err := repo.CariLogTanggal(ctx, baru.JadwalID, baru.TanggalTerjadwal)
	if err == nil {
		// Sudah ada log lain untuk jadwal dan tanggal ini: yang lama menang
		// (docs/03) dan dikirim balik agar HP menggantinya.
		k.kembaliLog[konflik.ID] = konflik
		return nil
	}
	if !errors.Is(err, repository.ErrTidakDitemukan) {
		return err
	}
	return repo.SimpanLogBaru(ctx, baru, waktu)
}

// hariSama membandingkan dua hari_minggu yang boleh kosong.
func hariSama(a, b *int) bool {
	if a == nil || b == nil {
		return a == nil && b == nil
	}
	return *a == *b
}

// logSama membandingkan isi dua log. Waktu dibandingkan dengan Equal
// karena zona tampilan dari database bisa berbeda walau waktunya sama.
func logSama(a, b repository.LogMinum) bool {
	return a.ID == b.ID && a.PenggunaID == b.PenggunaID && a.JadwalID == b.JadwalID &&
		a.TanggalTerjadwal == b.TanggalTerjadwal && a.Status == b.Status &&
		a.JumlahTunda == b.JumlahTunda && a.DikonfirmasiPada.Equal(b.DikonfirmasiPada)
}

// tanggalDalamJadwal: tidak sebelum tanggal_mulai, tidak sesudah
// tanggal_selesai, dan tidak melewati "hari ini" pada zona jadwal.
// Format YYYY-MM-DD bisa dibandingkan sebagai teks.
func tanggalDalamJadwal(tanggal string, j repository.Jadwal, waktu time.Time) bool {
	if tanggal < j.TanggalMulai {
		return false
	}
	if j.TanggalSelesai != nil && tanggal > *j.TanggalSelesai {
		return false
	}
	return tanggal <= hariIni(j.ZonaWaktu, waktu)
}

// hariIni mengembalikan tanggal waktu pada zona yang diberikan.
func hariIni(zona string, waktu time.Time) string {
	loc, err := time.LoadLocation(zona)
	if err != nil {
		loc, _ = time.LoadLocation(zonaCadangan)
	}
	return waktu.In(loc).Format(formatTanggal)
}

// susunBalasan mengambil data yang berubah sejak "sejak" dan menambahkan
// versi server untuk item yang tidak diterapkan.
func susunBalasan(ctx context.Context, repo repository.Sinkron, penggunaID string,
	sejak *time.Time, waktu time.Time, k *pengumpul) (HasilSinkron, error) {
	jadwal, err := repo.JadwalSejak(ctx, penggunaID, sejak)
	if err != nil {
		return HasilSinkron{}, err
	}
	log, err := repo.LogSejak(ctx, penggunaID, sejak)
	if err != nil {
		return HasilSinkron{}, err
	}

	for _, j := range jadwal {
		delete(k.kembaliJadwal, j.ID)
	}
	for _, j := range k.kembaliJadwal {
		jadwal = append(jadwal, j)
	}
	for _, l := range log {
		delete(k.kembaliLog, l.ID)
	}
	for _, l := range k.kembaliLog {
		log = append(log, l)
	}
	haid, err := repo.PeriodeHaidSejak(ctx, penggunaID, sejak)
	if err != nil {
		return HasilSinkron{}, err
	}
	for _, h := range haid {
		delete(k.kembaliHaid, h.ID)
	}
	for _, h := range k.kembaliHaid {
		haid = append(haid, h)
	}
	profil, err := repo.BacaPernahHaid(ctx, penggunaID)
	if err != nil {
		return HasilSinkron{}, err
	}

	return HasilSinkron{
		WaktuServer: waktu,
		Jadwal:      jadwal,
		LogMinum:    log,
		PeriodeHaid: haid,
		Profil:      profil,
		Ditolak:     k.ditolak,
	}, nil
}

// Validasi item.

const (
	formatTanggal = "2006-01-02"
	formatJam     = "15:04"
)

var polaUUID = regexp.MustCompile(`^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$`)

// bacaJadwal memeriksa dan mengubah satu jadwal kiriman menjadi baris tabel.
func bacaJadwal(m JadwalMasuk, penggunaID string) (repository.Jadwal, bool) {
	j := repository.Jadwal{
		ID:           strings.ToLower(m.ID),
		PenggunaID:   penggunaID,
		Jam:          m.Jam,
		ZonaWaktu:    m.ZonaWaktu,
		TanggalMulai: m.TanggalMulai,
	}
	ok := polaUUID.MatchString(j.ID) && jamSah(m.Jam) && zonaSah(m.ZonaWaktu) && tanggalSah(m.TanggalMulai)
	if !ok {
		return j, false
	}
	if m.HariMinggu != nil {
		if !HariMingguSah(*m.HariMinggu) {
			return j, false
		}
		hari := *m.HariMinggu
		j.HariMinggu = &hari
	}
	if m.TanggalSelesai != nil {
		if !tanggalSah(*m.TanggalSelesai) || *m.TanggalSelesai < m.TanggalMulai {
			return j, false
		}
		selesai := *m.TanggalSelesai
		j.TanggalSelesai = &selesai
	}
	if m.DihapusPada != nil {
		t, ok := bacaWaktu(*m.DihapusPada)
		if !ok {
			return j, false
		}
		j.DihapusPada = &t
	}
	var okBuat, okUbah bool
	j.DibuatPada, okBuat = bacaWaktu(m.DibuatPada)
	j.DiperbaruiPada, okUbah = bacaWaktu(m.DiperbaruiPada)
	return j, okBuat && okUbah
}

// bacaLog memeriksa dan mengubah satu log kiriman menjadi baris tabel.
func bacaLog(m LogMasuk, penggunaID string) (repository.LogMinum, bool) {
	l := repository.LogMinum{
		ID:               strings.ToLower(m.ID),
		PenggunaID:       penggunaID,
		JadwalID:         strings.ToLower(m.JadwalID),
		TanggalTerjadwal: m.TanggalTerjadwal,
		Status:           m.Status,
		JumlahTunda:      m.JumlahTunda,
	}
	ok := polaUUID.MatchString(l.ID) && polaUUID.MatchString(l.JadwalID) &&
		tanggalSah(m.TanggalTerjadwal) &&
		(m.Status == "diminum" || m.Status == "dilewati") &&
		m.JumlahTunda >= 0 && m.JumlahTunda <= 3
	if !ok {
		return l, false
	}
	var okWaktu bool
	l.DikonfirmasiPada, okWaktu = bacaWaktu(m.DikonfirmasiPada)
	return l, okWaktu
}

// tanggalSah: format YYYY-MM-DD dan tanggal yang benar-benar ada.
func tanggalSah(s string) bool {
	t, err := time.Parse(formatTanggal, s)
	return err == nil && t.Format(formatTanggal) == s
}

// jamSah: format HH:MM, 00:00 sampai 23:59.
func jamSah(s string) bool {
	t, err := time.Parse(formatJam, s)
	return err == nil && t.Format(formatJam) == s
}

// zonaSah: nama zona IANA yang dikenal, misalnya Asia/Jakarta. "Local"
// ditolak karena artinya bergantung pada komputer server.
func zonaSah(s string) bool {
	if s == "" || s == "Local" || len(s) > 64 {
		return false
	}
	_, err := time.LoadLocation(s)
	return err == nil
}

// bacaWaktu membaca waktu ISO 8601 dengan zona (RFC 3339), lalu
// membulatkannya ke mikrodetik seperti PostgreSQL, agar kiriman ulang
// dianggap sama persis.
func bacaWaktu(s string) (time.Time, bool) {
	t, err := time.Parse(time.RFC3339Nano, s)
	if err != nil {
		return time.Time{}, false
	}
	return t.UTC().Truncate(time.Microsecond), true
}
