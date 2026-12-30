package service

// Perhitungan status kejadian dan kepatuhan (docs/02 "Aturan status"). Daftar
// kejadian (mingguan, atau harian pada hari haid yang dihitung) ada di
// kejadian.go. Fungsi di berkas ini murni: tanpa database dan tanpa jam sistem,
// sehingga mudah diuji dan dijelaskan. Aturannya sama dengan
// app/lib/core/status_kejadian.dart.

import (
	"math"
	"sort"
	"time"

	"siputri/internal/repository"
)

// Status satu kejadian. diminum dan dilewati berasal dari log; terlewat
// dan belum disimpulkan dari ketiadaan log dan tidak disimpan.
const (
	StatusDiminum  = "diminum"
	StatusDilewati = "dilewati"
	StatusTerlewat = "terlewat"
	StatusBelum    = "belum"
)

// ToleransiBawaan adalah batas terlambat sebelum kejadian dianggap
// terlewat (bawaan 3 jam).
const ToleransiBawaan = 3 * time.Hour

// Kejadian adalah satu jadwal pada satu tanggal beserta statusnya.
type Kejadian struct {
	JadwalID  string
	Tanggal   string // YYYY-MM-DD pada zona jadwal
	Jam       string // HH:MM
	ZonaWaktu string
	Status    string
	// Harian: kejadian harian pada hari haid yang dihitung. false
	// untuk kejadian mingguan.
	Harian bool
}

// Jumlah adalah banyaknya kejadian per status.
type Jumlah struct {
	Diminum  int
	Dilewati int
	Terlewat int
	Belum    int
}

// Tambah menghitung satu kejadian.
func (j *Jumlah) Tambah(status string) {
	switch status {
	case StatusDiminum:
		j.Diminum++
	case StatusDilewati:
		j.Dilewati++
	case StatusTerlewat:
		j.Terlewat++
	case StatusBelum:
		j.Belum++
	}
}

// Gabung menjumlahkan dua hitungan.
func (j *Jumlah) Gabung(lain Jumlah) {
	j.Diminum += lain.Diminum
	j.Dilewati += lain.Dilewati
	j.Terlewat += lain.Terlewat
	j.Belum += lain.Belum
}

// KepatuhanPersen = diminum / (diminum + dilewati + terlewat) x 100,
// dibulatkan satu angka di belakang koma. Kejadian belum tidak masuk
// pembagi. Nil bila pembaginya nol (belum ada kejadian yang dihitung).
func (j Jumlah) KepatuhanPersen() *float64 {
	pembagi := j.Diminum + j.Dilewati + j.Terlewat
	if pembagi == 0 {
		return nil
	}
	persen := math.Round(float64(j.Diminum)*1000/float64(pembagi)) / 10
	return &persen
}

// HitungJumlah menghitung kejadian per status.
func HitungJumlah(daftar []Kejadian) Jumlah {
	var j Jumlah
	for _, k := range daftar {
		j.Tambah(k.Status)
	}
	return j
}

// KejadianHariIni menghitung kejadian "hari ini". Hari ini ditentukan per
// jadwal pada zonanya sendiri, sehingga dua jadwal dengan zona
// berbeda bisa jatuh pada tanggal berbeda.
func KejadianHariIni(daftarJadwal []repository.Jadwal, daftarLog []repository.LogMinum, haid HariHaid,
	sekarang time.Time, toleransi time.Duration) []Kejadian {
	var hasil []Kejadian
	for _, j := range daftarJadwal {
		hariIni := sekarang.In(zonaJadwal(j.ZonaWaktu)).Format(formatTanggal)
		hasil = append(hasil, HitungKejadian([]repository.Jadwal{j}, daftarLog, haid, hariIni, hariIni, sekarang, toleransi)...)
	}
	urutkanKejadian(hasil)
	return hasil
}

// urutanBuruk menentukan status terburuk: terlewat, belum, dilewati,
// diminum (sama dengan sel kalender aplikasi).
var urutanBuruk = map[string]int{StatusTerlewat: 4, StatusBelum: 3, StatusDilewati: 2, StatusDiminum: 1}

// StatusTerburuk meringkas beberapa kejadian menjadi satu status. Nil bila
// tidak ada kejadian.
func StatusTerburuk(daftar []Kejadian) *string {
	var terburuk *string
	for i := range daftar {
		if terburuk == nil || urutanBuruk[daftar[i].Status] > urutanBuruk[*terburuk] {
			terburuk = &daftar[i].Status
		}
	}
	if terburuk == nil {
		return nil
	}
	s := *terburuk
	return &s
}

// statusTanpaLog menerapkan batas toleransi. Batas dihitung sebagai
// waktu sebenarnya pada zona jadwal, lalu dibandingkan dengan sekarang.
func statusTanpaLog(tanggal, jam string, loc *time.Location, sekarang time.Time, toleransi time.Duration) string {
	hari, _ := time.Parse(formatTanggal, tanggal)
	pukul, _ := time.Parse(formatJam, jam)
	batas := time.Date(hari.Year(), hari.Month(), hari.Day(), pukul.Hour(), pukul.Minute(), 0, 0, loc).Add(toleransi)
	if sekarang.After(batas) {
		return StatusTerlewat
	}
	return StatusBelum
}

// rentangJadwal memotong rentang permintaan dengan masa berlaku jadwal dan
// hari ini. Bila hasilnya kosong, awal > akhir.
func rentangJadwal(j repository.Jadwal, dari, sampai, hariIni string) (awal, akhir string) {
	awal = maksTanggal(dari, j.TanggalMulai)
	akhir = minTanggal(sampai, hariIni)
	if j.TanggalSelesai != nil {
		akhir = minTanggal(akhir, *j.TanggalSelesai)
	}
	return awal, akhir
}

func petakanLog(daftar []repository.LogMinum) map[string]string {
	peta := make(map[string]string, len(daftar))
	for _, l := range daftar {
		peta[kunciKejadian(l.JadwalID, l.TanggalTerjadwal)] = l.Status
	}
	return peta
}

func kunciKejadian(jadwalID, tanggal string) string { return jadwalID + "|" + tanggal }

// zonaJadwal memuat zona jadwal; zona tak dikenal memakai Asia/Jakarta.
func zonaJadwal(nama string) *time.Location {
	loc, err := time.LoadLocation(nama)
	if err != nil || nama == "" || nama == "Local" {
		loc, _ = time.LoadLocation(zonaCadangan)
	}
	return loc
}

// geserTanggal menambah n hari pada tanggal YYYY-MM-DD.
func geserTanggal(tanggal string, n int) string {
	t, _ := time.Parse(formatTanggal, tanggal)
	return t.AddDate(0, 0, n).Format(formatTanggal)
}

// Tanggal YYYY-MM-DD bisa dibandingkan sebagai teks.
func minTanggal(a, b string) string {
	if a < b {
		return a
	}
	return b
}

func maksTanggal(a, b string) string {
	if a > b {
		return a
	}
	return b
}

func urutkanKejadian(daftar []Kejadian) {
	sort.Slice(daftar, func(a, b int) bool { return lebihAwal(daftar[a], daftar[b]) })
}

func lebihAwal(a, b Kejadian) bool {
	if a.Tanggal != b.Tanggal {
		return a.Tanggal < b.Tanggal
	}
	if a.Jam != b.Jam {
		return a.Jam < b.Jam
	}
	return a.JadwalID < b.JadwalID
}
