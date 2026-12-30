package service

// Tes aturan status (docs/02) dengan jam yang disuntikkan:
// "sekarang" selalu diberikan tes, tidak pernah dari jam sistem.

import (
	"testing"
	"time"

	"siputri/internal/repository"
)

var wib = zonaJadwal("Asia/Jakarta")

// pukulWIB membuat waktu pada zona Asia/Jakarta.
func pukulWIB(tanggal, jam string) time.Time {
	t, err := time.ParseInLocation(formatTanggal+" "+formatJam, tanggal+" "+jam, wib)
	if err != nil {
		panic(err)
	}
	return t
}

func jadwalStatus(id, jam, mulai string) repository.Jadwal {
	return repository.Jadwal{ID: id, Jam: jam, ZonaWaktu: "Asia/Jakarta", TanggalMulai: mulai}
}

func logStatus(jadwalID, tanggal, status string) repository.LogMinum {
	return repository.LogMinum{JadwalID: jadwalID, TanggalTerjadwal: tanggal, Status: status}
}

// statusSatu menghitung status satu kejadian jadwal j pada tanggal. Hari
// minum jadwal disamakan dengan hari tanggal itu, agar tanggal itu punya
// kejadian mingguan; yang diuji di sini syarat status.
func statusSatu(t *testing.T, j repository.Jadwal, log []repository.LogMinum, tanggal string, sekarang time.Time) string {
	t.Helper()
	hari := hariMinggu(tanggal)
	j.HariMinggu = &hari
	k := HitungKejadian([]repository.Jadwal{j}, log, HariHaid{}, tanggal, tanggal, sekarang, ToleransiBawaan)
	if len(k) == 0 {
		return "tidak dihitung"
	}
	if len(k) != 1 {
		t.Fatalf("mau satu kejadian, dapat %d", len(k))
	}
	return k[0].Status
}

func TestStatusBatasToleransi(t *testing.T) {
	pagi := jadwalStatus("j", "07:00", "2026-12-01")
	malam := jadwalStatus("j", "22:00", "2026-12-01")
	tes := []struct {
		nama     string
		jadwal   repository.Jadwal
		tanggal  string
		sekarang time.Time
		mau      string
	}{
		{"sebelum jam jadwal", pagi, "2026-12-05", pukulWIB("2026-12-05", "06:00"), StatusBelum},
		{"sudah lewat jam, dalam toleransi", pagi, "2026-12-05", pukulWIB("2026-12-05", "09:59"), StatusBelum},
		{"tepat di batas 3 jam masih belum", pagi, "2026-12-05", pukulWIB("2026-12-05", "10:00"), StatusBelum},
		{"satu detik setelah batas terlewat", pagi, "2026-12-05", pukulWIB("2026-12-05", "10:00").Add(time.Second), StatusTerlewat},
		{"kemarin tanpa log terlewat", pagi, "2026-12-04", pukulWIB("2026-12-05", "06:00"), StatusTerlewat},
		{"besok tidak dihitung", pagi, "2026-12-06", pukulWIB("2026-12-05", "23:59"), "tidak dihitung"},
		// Lintas tengah malam: batas 22:00 + 3 jam = 01:00 esok hari.
		{"malam, pukul 23.00 masih belum", malam, "2026-12-05", pukulWIB("2026-12-05", "23:00"), StatusBelum},
		{"malam, lewat tengah malam masih belum", malam, "2026-12-05", pukulWIB("2026-12-06", "00:30"), StatusBelum},
		{"malam, tepat 01.00 esok masih belum", malam, "2026-12-05", pukulWIB("2026-12-06", "01:00"), StatusBelum},
		{"malam, 01.01 esok terlewat", malam, "2026-12-05", pukulWIB("2026-12-06", "01:01"), StatusTerlewat},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			if got := statusSatu(t, tt.jadwal, nil, tt.tanggal, tt.sekarang); got != tt.mau {
				t.Errorf("status = %s, mau %s", got, tt.mau)
			}
		})
	}
}

func TestStatusDariLog(t *testing.T) {
	j := jadwalStatus("j", "07:00", "2026-12-01")
	sekarang := pukulWIB("2026-12-05", "06:00") // sebelum jam jadwal
	for _, status := range []string{StatusDiminum, StatusDilewati} {
		log := []repository.LogMinum{logStatus("j", "2026-12-05", status)}
		if got := statusSatu(t, j, log, "2026-12-05", sekarang); got != status {
			t.Errorf("status = %s, mau %s (log menang walau belum jam jadwal)", got, status)
		}
	}
}

// Tanggal di zona jadwal: pukul 23.30 WIB 5 Des sudah 6 Des pukul 01.30 di
// Jayapura (WIT), sehingga jadwal WIT sudah punya kejadian 6 Des.
func TestStatusZonaJadwal(t *testing.T) {
	minggu, sabtu := 7, 6 // 6 Des 2026 hari Minggu, 5 Des hari Sabtu
	wit := repository.Jadwal{ID: "wit", Jam: "01:00", ZonaWaktu: "Asia/Jayapura", TanggalMulai: "2026-12-01", HariMinggu: &minggu}
	jakarta := jadwalStatus("wib", "01:00", "2026-12-01")
	jakarta.HariMinggu = &sabtu
	sekarang := pukulWIB("2026-12-05", "23:30")

	hariIni := KejadianHariIni([]repository.Jadwal{wit, jakarta}, nil, HariHaid{}, sekarang, ToleransiBawaan)
	if len(hariIni) != 2 {
		t.Fatalf("kejadian hari ini = %+v", hariIni)
	}
	for _, k := range hariIni {
		switch k.JadwalID {
		case "wit":
			if k.Tanggal != "2026-12-06" || k.Status != StatusBelum {
				t.Errorf("WIT = %+v, mau 6 Des belum", k)
			}
		case "wib":
			if k.Tanggal != "2026-12-05" || k.Status != StatusTerlewat {
				t.Errorf("WIB = %+v, mau 5 Des terlewat", k)
			}
		}
	}

	// Zona tak dikenal memakai Asia/Jakarta.
	asing := repository.Jadwal{ID: "x", Jam: "07:00", ZonaWaktu: "Bulan/Purnama", TanggalMulai: "2026-12-01"}
	if got := statusSatu(t, asing, nil, "2026-12-05", pukulWIB("2026-12-05", "10:01")); got != StatusTerlewat {
		t.Errorf("zona tak dikenal = %s, mau dihitung seperti WIB", got)
	}
}

func TestHitungKejadianRentang(t *testing.T) {
	sekarang := pukulWIB("2026-12-10", "12:00")
	ditutup := jadwalStatus("a", "07:00", "2026-12-01")
	ditutup.TanggalSelesai = teks("2026-12-03")
	malam := jadwalStatus("b", "20:00", "2026-12-02")
	dihapus := jadwalStatus("c", "12:00", "2026-12-01")
	dihapus.DihapusPada = &sekarang
	log := []repository.LogMinum{
		logStatus("a", "2026-11-30", StatusDiminum), // sebelum tanggal_mulai: diabaikan
		logStatus("a", "2026-12-01", StatusDiminum),
		logStatus("b", "2026-12-02", StatusDilewati),
		logStatus("c", "2026-12-02", StatusDiminum), // jadwal dihapus: diabaikan
	}

	// Semua tanggal dijadikan hari haid agar setiap hari punya kejadian
	// (harian); yang diuji di sini masa berlaku jadwal.
	haid := hariHaidUji("2026-11-28", "2026-12-04")
	k := HitungKejadian([]repository.Jadwal{ditutup, malam, dihapus}, log, haid, "2026-11-28", "2026-12-04", sekarang, ToleransiBawaan)
	mau := []string{
		"2026-12-01 07:00 a diminum",
		"2026-12-02 07:00 a terlewat",
		"2026-12-02 20:00 b dilewati", // dua jadwal pada hari yang sama
		"2026-12-03 07:00 a terlewat", // hari terakhir jadwal yang ditutup
		"2026-12-03 20:00 b terlewat",
		"2026-12-04 20:00 b terlewat", // jadwal a sudah ditutup
	}
	if len(k) != len(mau) {
		t.Fatalf("kejadian = %+v", k)
	}
	for i, m := range mau {
		got := k[i].Tanggal + " " + k[i].Jam + " " + k[i].JadwalID + " " + k[i].Status
		if got != m {
			t.Errorf("kejadian %d = %q, mau %q", i, got, m)
		}
	}

	j := HitungJumlah(k)
	if j != (Jumlah{Diminum: 1, Dilewati: 1, Terlewat: 4}) {
		t.Errorf("jumlah = %+v", j)
	}

	if kosong := HitungKejadian([]repository.Jadwal{malam}, nil, haid, "2026-12-05", "2026-12-04", sekarang, ToleransiBawaan); len(kosong) != 0 {
		t.Errorf("rentang terbalik menghasilkan %d kejadian", len(kosong))
	}
	if kosong := HitungKejadian([]repository.Jadwal{malam}, nil, haid, "2026-11-01", "2026-11-30", sekarang, ToleransiBawaan); len(kosong) != 0 {
		t.Errorf("rentang sebelum tanggal_mulai menghasilkan %d kejadian", len(kosong))
	}
}

func TestKepatuhanPersen(t *testing.T) {
	tes := []struct {
		nama   string
		jumlah Jumlah
		mau    *float64
	}{
		{"pembagi nol", Jumlah{}, nil},
		{"hanya belum", Jumlah{Belum: 3}, nil},
		{"semua diminum", Jumlah{Diminum: 4, Belum: 1}, ptr(100)},
		{"dua dari tiga", Jumlah{Diminum: 2, Terlewat: 1}, ptr(66.7)},
		{"dilewati ikut pembagi", Jumlah{Diminum: 1, Dilewati: 1}, ptr(50)},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			got := tt.jumlah.KepatuhanPersen()
			if (got == nil) != (tt.mau == nil) || (got != nil && *got != *tt.mau) {
				t.Errorf("kepatuhan = %v, mau %v", nilai(got), nilai(tt.mau))
			}
		})
	}
}

func TestStatusTerburuk(t *testing.T) {
	k := func(s ...string) []Kejadian {
		var d []Kejadian
		for _, x := range s {
			d = append(d, Kejadian{Status: x})
		}
		return d
	}
	tes := []struct {
		daftar []Kejadian
		mau    string
	}{
		{k(StatusDiminum, StatusDiminum), StatusDiminum},
		{k(StatusDiminum, StatusDilewati), StatusDilewati},
		{k(StatusDilewati, StatusBelum), StatusBelum},
		{k(StatusBelum, StatusTerlewat, StatusDiminum), StatusTerlewat},
	}
	for _, tt := range tes {
		if got := StatusTerburuk(tt.daftar); got == nil || *got != tt.mau {
			t.Errorf("terburuk(%v) = %v, mau %s", tt.daftar, got, tt.mau)
		}
	}
	if StatusTerburuk(nil) != nil {
		t.Error("tanpa kejadian seharusnya nil")
	}
}

func ptr(f float64) *float64 { return &f }

// hariHaidUji membuat hari haid yang dihitung dari dari sampai sampai.
func hariHaidUji(dari, sampai string) HariHaid {
	h := HariHaid{tanggal: map[string]bool{}}
	for t := dari; t <= sampai; t = geserTanggal(t, 1) {
		h.tanggal[t] = true
	}
	return h
}

func nilai(f *float64) any {
	if f == nil {
		return nil
	}
	return *f
}
