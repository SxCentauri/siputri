package service

// Tes aturan sinkron dengan repository palsu di memori.

import (
	"context"
	"errors"
	"maps"
	"strings"
	"testing"
	"time"

	"siputri/internal/repository"
)

// repoSinkronPalsu meniru tabel pengguna, jadwal, dan log_minum. Transaksi
// menyalin isi peta dulu, lalu mengembalikannya bila fn gagal, seperti
// rollback.
type repoSinkronPalsu struct {
	pengguna        map[string]bool
	jadwal          map[string]repository.Jadwal
	log             map[string]repository.LogMinum
	haid            map[string]repository.PeriodeHaid
	pernahHaid      map[string]repository.PernahHaid
	diterima        map[string]time.Time // id jadwal, log, atau periode -> diterima_server_pada
	terakhirSinkron map[string]time.Time
	jam             time.Time // waktu database berikutnya
	galatSimpanLog  error     // untuk menguji rollback
}

func baruRepoSinkronPalsu(pengguna ...string) *repoSinkronPalsu {
	r := &repoSinkronPalsu{
		pengguna:        map[string]bool{},
		jadwal:          map[string]repository.Jadwal{},
		log:             map[string]repository.LogMinum{},
		haid:            map[string]repository.PeriodeHaid{},
		pernahHaid:      map[string]repository.PernahHaid{},
		diterima:        map[string]time.Time{},
		terakhirSinkron: map[string]time.Time{},
		jam:             time.Date(2026, 12, 5, 3, 0, 0, 0, time.UTC), // 10.00 WIB
	}
	for _, p := range pengguna {
		r.pengguna[p] = true
	}
	return r
}

func (r *repoSinkronPalsu) Transaksi(_ context.Context, fn func(repository.Sinkron) error) error {
	jadwal, log := maps.Clone(r.jadwal), maps.Clone(r.log)
	haid, pernah := maps.Clone(r.haid), maps.Clone(r.pernahHaid)
	diterima, terakhir := maps.Clone(r.diterima), maps.Clone(r.terakhirSinkron)
	if err := fn(r); err != nil {
		r.jadwal, r.log, r.diterima, r.terakhirSinkron = jadwal, log, diterima, terakhir
		r.haid, r.pernahHaid = haid, pernah
		return err
	}
	return nil
}

func (r *repoSinkronPalsu) KunciPengguna(_ context.Context, id string) (time.Time, error) {
	if !r.pengguna[id] {
		return time.Time{}, repository.ErrTidakDitemukan
	}
	r.jam = r.jam.Add(time.Second) // setiap sinkron mendapat waktu yang lebih besar
	return r.jam, nil
}

func (r *repoSinkronPalsu) KunciJadwal(_ context.Context, id string) (repository.Jadwal, error) {
	j, ok := r.jadwal[id]
	if !ok {
		return j, repository.ErrTidakDitemukan
	}
	return j, nil
}

func (r *repoSinkronPalsu) SimpanJadwalBaru(_ context.Context, j repository.Jadwal, diterima time.Time) error {
	if _, ada := r.jadwal[j.ID]; ada {
		return errors.New("kunci utama ganda")
	}
	r.jadwal[j.ID], r.diterima[j.ID] = j, diterima
	return nil
}

func (r *repoSinkronPalsu) PerbaruiJadwal(_ context.Context, j repository.Jadwal, diterima time.Time) error {
	lama := r.jadwal[j.ID]
	if lama.PenggunaID != j.PenggunaID {
		return nil // sama dengan WHERE pengguna_id: tidak ada baris berubah
	}
	lama.TanggalSelesai, lama.DihapusPada, lama.DiperbaruiPada = j.TanggalSelesai, j.DihapusPada, j.DiperbaruiPada
	r.jadwal[j.ID], r.diterima[j.ID] = lama, diterima
	return nil
}

func (r *repoSinkronPalsu) KunciLog(_ context.Context, id string) (repository.LogMinum, error) {
	l, ok := r.log[id]
	if !ok {
		return l, repository.ErrTidakDitemukan
	}
	return l, nil
}

func (r *repoSinkronPalsu) CariLogTanggal(_ context.Context, jadwalID, tanggal string) (repository.LogMinum, error) {
	for _, l := range r.log {
		if l.JadwalID == jadwalID && l.TanggalTerjadwal == tanggal {
			return l, nil
		}
	}
	return repository.LogMinum{}, repository.ErrTidakDitemukan
}

func (r *repoSinkronPalsu) SimpanLogBaru(_ context.Context, l repository.LogMinum, diterima time.Time) error {
	if r.galatSimpanLog != nil {
		return r.galatSimpanLog
	}
	if _, ada := r.log[l.ID]; ada {
		return errors.New("kunci utama ganda")
	}
	if _, err := r.CariLogTanggal(context.Background(), l.JadwalID, l.TanggalTerjadwal); err == nil {
		return errors.New("unik jadwal_id dan tanggal dilanggar")
	}
	if j := r.jadwal[l.JadwalID]; j.PenggunaID != l.PenggunaID {
		return errors.New("kunci asing jadwal dilanggar")
	}
	r.log[l.ID], r.diterima[l.ID] = l, diterima
	return nil
}

func (r *repoSinkronPalsu) PerbaruiTerakhirSinkron(_ context.Context, id string, waktu time.Time) error {
	r.terakhirSinkron[id] = waktu
	return nil
}

func (r *repoSinkronPalsu) JadwalSejak(_ context.Context, id string, sejak *time.Time) ([]repository.Jadwal, error) {
	var hasil []repository.Jadwal
	for _, j := range r.jadwal {
		if j.PenggunaID == id && (sejak == nil || r.diterima[j.ID].After(*sejak)) {
			hasil = append(hasil, j)
		}
	}
	return hasil, nil
}

func (r *repoSinkronPalsu) LogSejak(_ context.Context, id string, sejak *time.Time) ([]repository.LogMinum, error) {
	var hasil []repository.LogMinum
	for _, l := range r.log {
		if l.PenggunaID == id && (sejak == nil || r.diterima[l.ID].After(*sejak)) {
			hasil = append(hasil, l)
		}
	}
	return hasil, nil
}

// Data contoh.
const (
	penggunaA = "aaaaaaaa-0000-4000-8000-000000000001"
	penggunaB = "bbbbbbbb-0000-4000-8000-000000000002"
	jadwalA   = "11111111-1111-4111-8111-111111111111"
	jadwalA2  = "11111111-1111-4111-8111-111111111112"
	logA1     = "22222222-2222-4222-8222-222222222221"
	logA2     = "22222222-2222-4222-8222-222222222222"
	logA3     = "22222222-2222-4222-8222-222222222223"
)

func jadwalContoh(id string) JadwalMasuk {
	return JadwalMasuk{
		ID: id, Jam: "20:00", ZonaWaktu: "Asia/Jakarta", TanggalMulai: "2026-12-01",
		DibuatPada: "2026-12-01T01:00:00Z", DiperbaruiPada: "2026-12-01T01:00:00Z",
	}
}

func logContoh(id, jadwalID, tanggal string) LogMasuk {
	return LogMasuk{
		ID: id, JadwalID: jadwalID, TanggalTerjadwal: tanggal, Status: "diminum",
		JumlahTunda: 1, DikonfirmasiPada: tanggal + "T13:05:00.123456+07:00",
	}
}

func teks(s string) *string { return &s }

func sinkronkan(t *testing.T, s *Sinkron, pengguna string, p PermintaanSinkron) HasilSinkron {
	t.Helper()
	h, err := s.Sinkron(context.Background(), pengguna, p)
	if err != nil {
		t.Fatalf("Sinkron: %v", err)
	}
	return h
}

func adaDitolak(h HasilSinkron, id, alasan string) bool {
	for _, d := range h.Ditolak {
		if d.ID == id && d.Alasan == alasan {
			return true
		}
	}
	return false
}

func adaLog(h HasilSinkron, id string) bool {
	for _, l := range h.LogMinum {
		if l.ID == id {
			return true
		}
	}
	return false
}

func adaJadwal(h HasilSinkron, id string) (repository.Jadwal, bool) {
	for _, j := range h.Jadwal {
		if j.ID == id {
			return j, true
		}
	}
	return repository.Jadwal{}, false
}

func TestSinkronKirimDuaKaliSama(t *testing.T) {
	repo := baruRepoSinkronPalsu(penggunaA)
	s := BaruSinkron(repo)
	p := PermintaanSinkron{
		Jadwal:   []JadwalMasuk{jadwalContoh(jadwalA)},
		LogMinum: []LogMasuk{logContoh(logA1, jadwalA, "2026-12-01"), logContoh(logA2, jadwalA, "2026-12-02")},
	}

	h1 := sinkronkan(t, s, penggunaA, p)
	jadwal1, log1 := maps.Clone(repo.jadwal), maps.Clone(repo.log)
	h2 := sinkronkan(t, s, penggunaA, p)

	if len(h1.Ditolak)+len(h2.Ditolak) != 0 {
		t.Fatalf("ada yang ditolak: %+v %+v", h1.Ditolak, h2.Ditolak)
	}
	if len(repo.jadwal) != 1 || len(repo.log) != 2 {
		t.Fatalf("isi tersimpan: %d jadwal, %d log; mau 1 dan 2", len(repo.jadwal), len(repo.log))
	}
	if !maps.Equal(jadwal1, repo.jadwal) || !maps.EqualFunc(log1, repo.log, logSama) {
		t.Error("kiriman ulang mengubah isi database")
	}
	// Kiriman ulang dengan sejak dari balasan pertama tidak membawa apa pun
	// yang baru.
	p.Sejak = &h1.WaktuServer
	h3 := sinkronkan(t, s, penggunaA, p)
	if len(h3.Jadwal)+len(h3.LogMinum)+len(h3.Ditolak) != 0 {
		t.Errorf("balasan kiriman ulang tidak kosong: %+v", h3)
	}
}

func TestSinkronLogGandaIDBerbeda(t *testing.T) {
	repo := baruRepoSinkronPalsu(penggunaA)
	s := BaruSinkron(repo)
	sinkronkan(t, s, penggunaA, PermintaanSinkron{
		Jadwal:   []JadwalMasuk{jadwalContoh(jadwalA)},
		LogMinum: []LogMasuk{logContoh(logA1, jadwalA, "2026-12-02")},
	})

	// HP lain (atau pemasangan ulang) mencatat tanggal yang sama dengan id lain.
	lain := logContoh(logA2, jadwalA, "2026-12-02")
	lain.Status = "dilewati"
	sejak := repo.jam
	h := sinkronkan(t, s, penggunaA, PermintaanSinkron{Sejak: &sejak, LogMinum: []LogMasuk{lain}})

	if _, ada := repo.log[logA2]; ada || len(repo.log) != 1 {
		t.Fatal("log kedua ikut tersimpan")
	}
	if repo.log[logA1].Status != "diminum" {
		t.Error("log lama berubah")
	}
	if !adaLog(h, logA1) {
		t.Error("log lama tidak dikembalikan ke HP")
	}
	if len(h.Ditolak) != 0 {
		t.Errorf("konflik tanggal bukan penolakan: %+v", h.Ditolak)
	}
}

func TestSinkronLogTidakBisaDiubah(t *testing.T) {
	repo := baruRepoSinkronPalsu(penggunaA)
	s := BaruSinkron(repo)
	sinkronkan(t, s, penggunaA, PermintaanSinkron{
		Jadwal:   []JadwalMasuk{jadwalContoh(jadwalA)},
		LogMinum: []LogMasuk{logContoh(logA1, jadwalA, "2026-12-02")},
	})
	ubah := logContoh(logA1, jadwalA, "2026-12-02")
	ubah.Status, ubah.JumlahTunda = "dilewati", 3
	sejak := repo.jam
	h := sinkronkan(t, s, penggunaA, PermintaanSinkron{Sejak: &sejak, LogMinum: []LogMasuk{ubah}})

	if l := repo.log[logA1]; l.Status != "diminum" || l.JumlahTunda != 1 {
		t.Errorf("log tersimpan berubah: %+v", l)
	}
	if !adaLog(h, logA1) {
		t.Error("log tersimpan tidak dikembalikan ke HP")
	}
}

func TestSinkronMilikPenggunaLain(t *testing.T) {
	repo := baruRepoSinkronPalsu(penggunaA, penggunaB)
	s := BaruSinkron(repo)
	sinkronkan(t, s, penggunaA, PermintaanSinkron{
		Jadwal:   []JadwalMasuk{jadwalContoh(jadwalA)},
		LogMinum: []LogMasuk{logContoh(logA1, jadwalA, "2026-12-01")},
	})
	asliA := repo.jadwal[jadwalA]

	// B memakai id jadwal A (dengan waktu lebih baru), id log A, dan
	// mencatat log baru pada jadwal A.
	curi := jadwalContoh(jadwalA)
	curi.DiperbaruiPada, curi.DihapusPada = "2026-12-04T00:00:00Z", teks("2026-12-04T00:00:00Z")
	h := sinkronkan(t, s, penggunaB, PermintaanSinkron{
		Jadwal: []JadwalMasuk{curi},
		LogMinum: []LogMasuk{
			logContoh(logA1, jadwalA, "2026-12-01"),
			logContoh(logA2, jadwalA, "2026-12-02"),
		},
	})

	if !adaDitolak(h, jadwalA, AlasanIDTidakDapatDipakai) || !adaDitolak(h, logA1, AlasanIDTidakDapatDipakai) {
		t.Errorf("id milik A tidak ditolak: %+v", h.Ditolak)
	}
	if !adaDitolak(h, logA2, AlasanJadwalTidakDitemukan) {
		t.Errorf("log pada jadwal A tidak ditolak sebagai jadwal tidak ditemukan: %+v", h.Ditolak)
	}
	if len(h.Jadwal)+len(h.LogMinum) != 0 {
		t.Errorf("B menerima data A: %+v %+v", h.Jadwal, h.LogMinum)
	}
	if repo.jadwal[jadwalA] != asliA || len(repo.log) != 1 {
		t.Error("data A berubah karena kiriman B")
	}

	// Sinkron penuh B (tanpa sejak) tetap tidak memuat data A.
	h = sinkronkan(t, s, penggunaB, PermintaanSinkron{})
	if len(h.Jadwal)+len(h.LogMinum) != 0 {
		t.Errorf("sinkron penuh B memuat data A: %+v", h)
	}
}

func TestSinkronSebagianGagal(t *testing.T) {
	repo := baruRepoSinkronPalsu(penggunaA)
	s := BaruSinkron(repo)
	rusak := jadwalContoh(jadwalA2)
	rusak.ZonaWaktu = "Bulan/Purnama"
	logRusak := logContoh(logA2, jadwalA, "2026-12-02")
	logRusak.JumlahTunda = 4

	h := sinkronkan(t, s, penggunaA, PermintaanSinkron{
		Jadwal:   []JadwalMasuk{jadwalContoh(jadwalA), rusak},
		LogMinum: []LogMasuk{logContoh(logA1, jadwalA, "2026-12-01"), logRusak},
	})

	if _, ada := repo.jadwal[jadwalA]; !ada {
		t.Error("jadwal sah tidak tersimpan")
	}
	if _, ada := repo.log[logA1]; !ada {
		t.Error("log sah tidak tersimpan")
	}
	if len(repo.jadwal) != 1 || len(repo.log) != 1 {
		t.Errorf("item tidak sah ikut tersimpan: %d jadwal, %d log", len(repo.jadwal), len(repo.log))
	}
	if !adaDitolak(h, jadwalA2, AlasanDataTidakValid) || !adaDitolak(h, logA2, AlasanDataTidakValid) {
		t.Errorf("ditolak = %+v", h.Ditolak)
	}
	for _, d := range h.Ditolak {
		if strings.Contains(d.Alasan, "Bulan") {
			t.Errorf("alasan memuat isi data: %q", d.Alasan)
		}
	}
}

func TestSinkronJadwalTerbaruMenang(t *testing.T) {
	repo := baruRepoSinkronPalsu(penggunaA)
	s := BaruSinkron(repo)
	baru := jadwalContoh(jadwalA)
	baru.DiperbaruiPada, baru.TanggalSelesai = "2026-12-04T00:00:00Z", teks("2026-12-04")
	sinkronkan(t, s, penggunaA, PermintaanSinkron{Jadwal: []JadwalMasuk{baru}})

	// Versi lebih lama (belum ditutup) datang belakangan.
	lama := jadwalContoh(jadwalA)
	lama.DiperbaruiPada = "2026-12-02T00:00:00Z"
	sejak := repo.jam
	h := sinkronkan(t, s, penggunaA, PermintaanSinkron{Sejak: &sejak, Jadwal: []JadwalMasuk{lama}})

	tersimpan := repo.jadwal[jadwalA]
	if tersimpan.TanggalSelesai == nil || *tersimpan.TanggalSelesai != "2026-12-04" {
		t.Errorf("versi lama menimpa versi baru: %+v", tersimpan)
	}
	if j, ada := adaJadwal(h, jadwalA); !ada || j.TanggalSelesai == nil {
		t.Error("versi server tidak dikembalikan ke HP")
	}

	// Versi lebih baru diterapkan, termasuk penghapusan lunak.
	hapus := jadwalContoh(jadwalA)
	hapus.DiperbaruiPada, hapus.TanggalSelesai = "2026-12-05T00:00:00Z", teks("2026-12-04")
	hapus.DihapusPada = teks("2026-12-05T00:00:00Z")
	sinkronkan(t, s, penggunaA, PermintaanSinkron{Jadwal: []JadwalMasuk{hapus}})
	if repo.jadwal[jadwalA].DihapusPada == nil {
		t.Error("penghapusan tidak tersinkron")
	}
}

func TestSinkronJamTidakBolehBerubah(t *testing.T) {
	repo := baruRepoSinkronPalsu(penggunaA)
	s := BaruSinkron(repo)
	sinkronkan(t, s, penggunaA, PermintaanSinkron{Jadwal: []JadwalMasuk{jadwalContoh(jadwalA)}})

	tes := map[string]func(*JadwalMasuk){
		"jam":           func(j *JadwalMasuk) { j.Jam = "21:00" },
		"tanggal_mulai": func(j *JadwalMasuk) { j.TanggalMulai = "2026-12-02" },
		"zona_waktu":    func(j *JadwalMasuk) { j.ZonaWaktu = "Asia/Makassar" },
		// Hari minum juga tidak boleh berubah: dari kosong ke Senin.
		"hari_minggu": func(j *JadwalMasuk) { satu := 1; j.HariMinggu = &satu },
	}
	for nama, ubah := range tes {
		t.Run(nama, func(t *testing.T) {
			j := jadwalContoh(jadwalA)
			j.DiperbaruiPada = "2026-12-04T00:00:00Z"
			ubah(&j)
			sejak := repo.jam
			h := sinkronkan(t, s, penggunaA, PermintaanSinkron{Sejak: &sejak, Jadwal: []JadwalMasuk{j}})
			if !adaDitolak(h, jadwalA, AlasanPerubahanTidakDiizinkan) {
				t.Errorf("ditolak = %+v", h.Ditolak)
			}
			if _, ada := adaJadwal(h, jadwalA); !ada {
				t.Error("versi server tidak dikembalikan")
			}
			if repo.jadwal[jadwalA].Jam != "20:00" || repo.jadwal[jadwalA].ZonaWaktu != "Asia/Jakarta" {
				t.Error("jadwal tersimpan berubah")
			}
		})
	}
}

func TestSinkronValidasiItem(t *testing.T) {
	tesJadwal := map[string]func(*JadwalMasuk){
		"zona tidak sah":          func(j *JadwalMasuk) { j.ZonaWaktu = "Bulan/Purnama" },
		"zona Local":              func(j *JadwalMasuk) { j.ZonaWaktu = "Local" },
		"zona kosong":             func(j *JadwalMasuk) { j.ZonaWaktu = "" },
		"id bukan UUID":           func(j *JadwalMasuk) { j.ID = "bukan-uuid" },
		"jam 24:00":               func(j *JadwalMasuk) { j.Jam = "24:00" },
		"jam tanpa nol":           func(j *JadwalMasuk) { j.Jam = "8:00" },
		"tanggal 30 Februari":     func(j *JadwalMasuk) { j.TanggalMulai = "2027-02-30" },
		"selesai sebelum mulai":   func(j *JadwalMasuk) { j.TanggalSelesai = teks("2026-11-30") },
		"waktu tanpa zona":        func(j *JadwalMasuk) { j.DiperbaruiPada = "2026-12-01T01:00:00" },
		"dihapus_pada rusak":      func(j *JadwalMasuk) { j.DihapusPada = teks("kemarin") },
		"dibuat_pada kosong":      func(j *JadwalMasuk) { j.DibuatPada = "" },
		"tanggal format terbalik": func(j *JadwalMasuk) { j.TanggalMulai = "01-12-2026" },
		"hari_minggu 0":           func(j *JadwalMasuk) { n := 0; j.HariMinggu = &n },
		"hari_minggu 8":           func(j *JadwalMasuk) { n := 8; j.HariMinggu = &n },
	}
	for nama, ubah := range tesJadwal {
		t.Run("jadwal "+nama, func(t *testing.T) {
			repo := baruRepoSinkronPalsu(penggunaA)
			j := jadwalContoh(jadwalA)
			ubah(&j)
			h := sinkronkan(t, BaruSinkron(repo), penggunaA, PermintaanSinkron{Jadwal: []JadwalMasuk{j}})
			if len(repo.jadwal) != 0 || len(h.Ditolak) != 1 || h.Ditolak[0].Alasan != AlasanDataTidakValid {
				t.Errorf("tidak ditolak: tersimpan %d, ditolak %+v", len(repo.jadwal), h.Ditolak)
			}
		})
	}

	tesLog := map[string]func(*LogMasuk){
		"jumlah_tunda 4":      func(l *LogMasuk) { l.JumlahTunda = 4 },
		"jumlah_tunda -1":     func(l *LogMasuk) { l.JumlahTunda = -1 },
		"status terlewat":     func(l *LogMasuk) { l.Status = "terlewat" },
		"status belum":        func(l *LogMasuk) { l.Status = "belum" },
		"status kosong":       func(l *LogMasuk) { l.Status = "" },
		"jadwal_id rusak":     func(l *LogMasuk) { l.JadwalID = "123" },
		"dikonfirmasi kosong": func(l *LogMasuk) { l.DikonfirmasiPada = "" },
		"tanggal rusak":       func(l *LogMasuk) { l.TanggalTerjadwal = "2026-13-01" },
	}
	for nama, ubah := range tesLog {
		t.Run("log "+nama, func(t *testing.T) {
			repo := baruRepoSinkronPalsu(penggunaA)
			l := logContoh(logA1, jadwalA, "2026-12-02")
			ubah(&l)
			h := sinkronkan(t, BaruSinkron(repo), penggunaA, PermintaanSinkron{
				Jadwal: []JadwalMasuk{jadwalContoh(jadwalA)}, LogMinum: []LogMasuk{l},
			})
			if len(repo.log) != 0 || !adaDitolak(h, logA1, AlasanDataTidakValid) {
				t.Errorf("tidak ditolak: tersimpan %d, ditolak %+v", len(repo.log), h.Ditolak)
			}
			if len(repo.jadwal) != 1 {
				t.Error("jadwal sah di kiriman yang sama tidak tersimpan")
			}
		})
	}
}

func TestSinkronTanggalDiLuarJadwal(t *testing.T) {
	// Jam database 5 Des 2026 10.00 WIB. Jadwal mulai 1 Des, ditutup 3 Des.
	tes := []struct {
		nama     string
		selesai  *string
		tanggal  string
		diterima bool
	}{
		{"sebelum tanggal_mulai", nil, "2026-11-30", false},
		{"tepat tanggal_mulai", nil, "2026-12-01", true},
		{"hari ini di zona jadwal", nil, "2026-12-05", true},
		{"besok", nil, "2026-12-06", false},
		{"tepat tanggal_selesai", teks("2026-12-03"), "2026-12-03", true},
		{"setelah tanggal_selesai", teks("2026-12-03"), "2026-12-04", false},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			repo := baruRepoSinkronPalsu(penggunaA)
			j := jadwalContoh(jadwalA)
			j.TanggalSelesai = tt.selesai
			h := sinkronkan(t, BaruSinkron(repo), penggunaA, PermintaanSinkron{
				Jadwal: []JadwalMasuk{j}, LogMinum: []LogMasuk{logContoh(logA1, jadwalA, tt.tanggal)},
			})
			_, tersimpan := repo.log[logA1]
			if tersimpan != tt.diterima {
				t.Errorf("tersimpan = %v, mau %v (ditolak %+v)", tersimpan, tt.diterima, h.Ditolak)
			}
			if !tt.diterima && !adaDitolak(h, logA1, AlasanTanggalDiLuarJadwal) {
				t.Errorf("alasan salah: %+v", h.Ditolak)
			}
		})
	}
}

// "Hari ini" dihitung pada zona jadwal: pukul 3.00 UTC 5 Des masih 4 Des
// di Honolulu, sehingga log 5 Des untuk jadwal Honolulu belum boleh ada.
func TestSinkronHariIniPadaZonaJadwal(t *testing.T) {
	repo := baruRepoSinkronPalsu(penggunaA)
	j := jadwalContoh(jadwalA)
	j.ZonaWaktu = "Pacific/Honolulu"
	h := sinkronkan(t, BaruSinkron(repo), penggunaA, PermintaanSinkron{
		Jadwal: []JadwalMasuk{j}, LogMinum: []LogMasuk{logContoh(logA1, jadwalA, "2026-12-05")},
	})
	if !adaDitolak(h, logA1, AlasanTanggalDiLuarJadwal) {
		t.Errorf("log hari esok di zona jadwal diterima: %+v", h.Ditolak)
	}
}

func TestSinkronLogJadwalDihapusTetapDiterima(t *testing.T) {
	repo := baruRepoSinkronPalsu(penggunaA)
	j := jadwalContoh(jadwalA)
	j.DihapusPada = teks("2026-12-04T00:00:00Z")
	sinkronkan(t, BaruSinkron(repo), penggunaA, PermintaanSinkron{
		Jadwal: []JadwalMasuk{j}, LogMinum: []LogMasuk{logContoh(logA1, jadwalA, "2026-12-02")},
	})
	if _, ada := repo.log[logA1]; !ada {
		t.Error("log untuk jadwal yang dihapus lunak ditolak")
	}
}

func TestSinkronBatasItem(t *testing.T) {
	repo := baruRepoSinkronPalsu(penggunaA)
	s := BaruSinkron(repo)
	banyak := make([]JadwalMasuk, BatasItemSinkron+1)
	_, err := s.Sinkron(context.Background(), penggunaA, PermintaanSinkron{Jadwal: banyak})
	if !errors.Is(err, ErrTerlaluBanyakItem) {
		t.Errorf("galat = %v, mau ErrTerlaluBanyakItem", err)
	}
	_, err = s.Sinkron(context.Background(), penggunaA, PermintaanSinkron{LogMinum: make([]LogMasuk, BatasItemSinkron+1)})
	if !errors.Is(err, ErrTerlaluBanyakItem) {
		t.Errorf("galat log = %v", err)
	}
	if _, ada := repo.terakhirSinkron[penggunaA]; ada {
		t.Error("terakhir_sinkron terisi padahal permintaan ditolak")
	}
}

func TestSinkronTerakhirSinkronDanWaktuServer(t *testing.T) {
	repo := baruRepoSinkronPalsu(penggunaA)
	h := sinkronkan(t, BaruSinkron(repo), penggunaA, PermintaanSinkron{})
	if h.WaktuServer.IsZero() || !repo.terakhirSinkron[penggunaA].Equal(h.WaktuServer) {
		t.Errorf("terakhir_sinkron = %v, waktu_server = %v", repo.terakhirSinkron[penggunaA], h.WaktuServer)
	}
	if h.Jadwal != nil || h.LogMinum != nil {
		t.Errorf("sinkron kosong mengembalikan data: %+v", h)
	}
}

func TestSinkronSejakHanyaPerubahanBaru(t *testing.T) {
	repo := baruRepoSinkronPalsu(penggunaA)
	s := BaruSinkron(repo)
	h1 := sinkronkan(t, s, penggunaA, PermintaanSinkron{Jadwal: []JadwalMasuk{jadwalContoh(jadwalA)}})
	sinkronkan(t, s, penggunaA, PermintaanSinkron{Jadwal: []JadwalMasuk{jadwalContoh(jadwalA2)}})

	h := sinkronkan(t, s, penggunaA, PermintaanSinkron{Sejak: &h1.WaktuServer})
	if _, ada := adaJadwal(h, jadwalA2); !ada || len(h.Jadwal) != 1 {
		t.Errorf("mau hanya jadwal kedua, dapat %+v", h.Jadwal)
	}
	semua := sinkronkan(t, s, penggunaA, PermintaanSinkron{})
	if len(semua.Jadwal) != 2 {
		t.Errorf("tanpa sejak mau semua jadwal, dapat %d", len(semua.Jadwal))
	}
}

func TestSinkronPenggunaTidakAda(t *testing.T) {
	s := BaruSinkron(baruRepoSinkronPalsu())
	_, err := s.Sinkron(context.Background(), penggunaA, PermintaanSinkron{})
	if !errors.Is(err, ErrPenggunaTidakAda) {
		t.Errorf("galat = %v", err)
	}
}

func TestSinkronGalatDatabaseMembatalkanSemua(t *testing.T) {
	repo := baruRepoSinkronPalsu(penggunaA)
	repo.galatSimpanLog = errors.New("PostgreSQL menolak (SQLSTATE 08006)")
	_, err := BaruSinkron(repo).Sinkron(context.Background(), penggunaA, PermintaanSinkron{
		Jadwal: []JadwalMasuk{jadwalContoh(jadwalA)}, LogMinum: []LogMasuk{logContoh(logA1, jadwalA, "2026-12-01")},
	})
	if err == nil {
		t.Fatal("galat database tidak diteruskan")
	}
	if len(repo.jadwal) != 0 || len(repo.terakhirSinkron) != 0 {
		t.Error("transaksi tidak dibatalkan seluruhnya")
	}
}

func TestSinkronIDHurufBesarDisamakan(t *testing.T) {
	repo := baruRepoSinkronPalsu(penggunaA)
	j := jadwalContoh(strings.ToUpper(jadwalA))
	l := logContoh(strings.ToUpper(logA1), strings.ToUpper(jadwalA), "2026-12-01")
	h := sinkronkan(t, BaruSinkron(repo), penggunaA, PermintaanSinkron{Jadwal: []JadwalMasuk{j}, LogMinum: []LogMasuk{l}})
	if _, ada := repo.jadwal[jadwalA]; !ada || len(h.Ditolak) != 0 {
		t.Errorf("UUID huruf besar tidak diterima: %+v", h.Ditolak)
	}
	if _, ada := repo.log[logA1]; !ada {
		t.Error("log dengan UUID huruf besar tidak tersimpan")
	}
}

// hari_minggu tersimpan, dikembalikan, dan tetap sama bila jadwal ditutup
// dengan kiriman yang membawa hari yang sama.
func TestSinkronHariMinggu(t *testing.T) {
	repo := baruRepoSinkronPalsu(penggunaA)
	s := BaruSinkron(repo)
	rabu := 3
	j := jadwalContoh(jadwalA)
	j.HariMinggu = &rabu
	h := sinkronkan(t, s, penggunaA, PermintaanSinkron{Jadwal: []JadwalMasuk{j}})
	if len(h.Ditolak) != 0 {
		t.Fatalf("ditolak = %+v", h.Ditolak)
	}
	if got := repo.jadwal[jadwalA].HariMinggu; got == nil || *got != 3 {
		t.Fatalf("hari_minggu tersimpan = %v", got)
	}
	kembali, ada := adaJadwal(h, jadwalA)
	if !ada || kembali.HariMinggu == nil || *kembali.HariMinggu != 3 {
		t.Errorf("hari_minggu di balasan = %+v", kembali)
	}

	// Menutup jadwal dengan hari yang sama diterima.
	j.TanggalSelesai = teks("2026-12-10")
	j.DiperbaruiPada = "2026-12-04T00:00:00Z"
	h = sinkronkan(t, s, penggunaA, PermintaanSinkron{Jadwal: []JadwalMasuk{j}})
	if len(h.Ditolak) != 0 || repo.jadwal[jadwalA].TanggalSelesai == nil {
		t.Errorf("penutupan jadwal: ditolak %+v", h.Ditolak)
	}

	// Mengosongkan hari yang sudah diisi ditolak.
	j.HariMinggu = nil
	j.DiperbaruiPada = "2026-12-05T00:00:00Z"
	sejak := repo.jam
	h = sinkronkan(t, s, penggunaA, PermintaanSinkron{Sejak: &sejak, Jadwal: []JadwalMasuk{j}})
	if !adaDitolak(h, jadwalA, AlasanPerubahanTidakDiizinkan) {
		t.Errorf("mengosongkan hari tidak ditolak: %+v", h.Ditolak)
	}
}
