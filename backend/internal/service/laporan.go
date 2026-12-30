package service

// Laporan untuk website admin. Hanya
// membaca. Status dan kepatuhan dihitung saat dibaca dengan fungsi
// di status.go; "sekarang" diambil dari jam yang disuntikkan agar bisa
// diuji.

import (
	"context"
	"errors"
	"time"

	"siputri/internal/repository"
)

// Aturan laporan.
const (
	// BatasBelumSinkron: lebih lama dari ini sejak sinkron terakhir, admin
	// melihat tanda "belum sinkron" (docs/02).
	BatasBelumSinkron = 24 * time.Hour
	// Paginasi daftar pengguna.
	PerHalamanBawaan = 20
	PerHalamanMaks   = 100
	// Rentang riwayat satu pengguna: bawaan 30 hari terakhir, paling
	// panjang 366 hari.
	RiwayatHariBawaan = 30
	RiwayatHariMaks   = 366
	// panjangCariMaks membatasi teks pencarian.
	panjangCariMaks = 100
)

// Batas tanggal untuk "sejak awal" dan "sampai hari ini". HitungKejadian
// memotongnya dengan masa berlaku jadwal dan hari ini.
const (
	tanggalPalingAwal  = "0001-01-01"
	tanggalPalingAkhir = "9999-12-31"
)

// ErrPenggunaTidakDitemukan: id tidak ada atau bukan akun berperan
// pengguna (misalnya akun admin).
var ErrPenggunaTidakDitemukan = errors.New("pengguna tidak ditemukan")

// Rentang adalah rentang tanggal YYYY-MM-DD dari permintaan. Nil berarti
// tidak diisi.
type Rentang struct {
	Dari   *string
	Sampai *string
}

// PenggunaLaporan adalah satu pengguna beserta hitungannya.
type PenggunaLaporan struct {
	repository.PenggunaRingkas
	BelumSinkron bool
	// StatusHariIni adalah status terburuk kejadian hari ini; nil
	// bila hari ini tidak ada kejadian.
	StatusHariIni *string
	JumlahHariIni Jumlah
	// Kepatuhan adalah hitungan kejadian pada rentang yang diminta.
	Kepatuhan Jumlah
	// SedangHaid dan HaidHariKe dihitung untuk hari ini (WIB) dari periode
	// haid yang tidak dihapus. HaidHariKe nil bila tidak sedang haid.
	SedangHaid bool
	HaidHariKe *int
}

// HalamanPengguna adalah balasan daftar pengguna.
type HalamanPengguna struct {
	Data       []PenggunaLaporan
	Halaman    int
	PerHalaman int
	Total      int
	Rentang    Rentang
}

// Ringkasan adalah angka satu tanggal untuk dasbor.
type Ringkasan struct {
	Tanggal        string
	Jumlah         Jumlah
	JumlahPengguna int
	BelumSinkron   int
	// SedangHaid: pengguna yang sedang haid pada Tanggal. PeriodeHaid:
	// semua periode haid tercatat yang tidak dihapus.
	SedangHaid  int
	PeriodeHaid int
}

// RincianPengguna adalah data satu pengguna beserta semua jadwalnya,
// termasuk yang ditutup dan dihapus.
type RincianPengguna struct {
	PenggunaLaporan
	Jadwal []repository.Jadwal
	// PeriodeHaid: riwayat periode haid, terbaru lebih dulu.
	PeriodeHaid []RiwayatHaid
}

// Riwayat adalah status setiap kejadian satu pengguna dalam satu rentang
// , beserta log mentahnya.
type Riwayat struct {
	Dari     string
	Sampai   string
	Kejadian []Kejadian
	Log      []repository.LogMinum
	Jumlah   Jumlah
}

// KepatuhanKeseluruhan adalah gabungan kejadian semua pengguna.
type KepatuhanKeseluruhan struct {
	Rentang        Rentang
	Jumlah         Jumlah
	JumlahPengguna int
}

// Laporan adalah service laporan admin.
type Laporan struct {
	repo      repository.Laporan
	sekarang  func() time.Time
	toleransi time.Duration
}

// BaruLaporan membuat service laporan. sekarang nil berarti time.Now.
func BaruLaporan(repo repository.Laporan, sekarang func() time.Time, toleransi time.Duration) *Laporan {
	if sekarang == nil {
		sekarang = time.Now
	}
	return &Laporan{repo: repo, sekarang: sekarang, toleransi: toleransi}
}

// Ringkasan menghitung kejadian semua pengguna pada satu tanggal. Tanggal
// kosong berarti hari ini (WIB). Tanggal dibaca pada zona tiap jadwal.
func (l *Laporan) Ringkasan(ctx context.Context, tanggal string) (Ringkasan, error) {
	sekarang := l.sekarang()
	if tanggal == "" {
		tanggal = hariIni(zonaCadangan, sekarang)
	} else if !tanggalSah(tanggal) {
		return Ringkasan{}, &GalatValidasi{Rincian: map[string]string{"tanggal": "format YYYY-MM-DD"}}
	}

	pengguna, err := l.repo.SemuaPengguna(ctx)
	if err != nil {
		return Ringkasan{}, err
	}
	data, err := l.muatData(ctx, pengguna, tanggal, tanggal)
	if err != nil {
		return Ringkasan{}, err
	}
	hasil := Ringkasan{Tanggal: tanggal, JumlahPengguna: len(pengguna)}
	haid, err := l.repo.PeriodeHaidPengguna(ctx, idPengguna(pengguna))
	if err != nil {
		return Ringkasan{}, err
	}
	hasil.PeriodeHaid = len(haid)
	haidPengguna := kelompokkanHaid(haid)
	for _, periode := range haidPengguna {
		if sedang, _ := SedangHaidPada(periode, tanggal); sedang {
			hasil.SedangHaid++
		}
	}
	for _, p := range pengguna {
		hariHaid := BaruHariHaid(haidPengguna[p.ID], sekarang)
		hasil.Jumlah.Gabung(HitungJumlah(HitungKejadian(data.jadwal[p.ID], data.log[p.ID], hariHaid, tanggal, tanggal, sekarang, l.toleransi)))
		if belumSinkron(p.TerakhirSinkron, sekarang) {
			hasil.BelumSinkron++
		}
	}
	return hasil, nil
}

// DaftarPengguna mengembalikan satu halaman pengguna dengan status hari
// ini dan kepatuhan pada rentang (bawaan: sejak awal sampai hari ini).
// sedangHaid nil berarti tidak disaring; selain itu hanya pengguna yang
// sedang (atau tidak sedang) haid hari ini, WIB.
func (l *Laporan) DaftarPengguna(ctx context.Context, cari string, halaman, perHalaman int, r Rentang,
	sedangHaid *bool) (HalamanPengguna, error) {
	rincian := map[string]string{}
	if len([]rune(cari)) > panjangCariMaks {
		rincian["cari"] = "terlalu panjang"
	}
	if halaman == 0 {
		halaman = 1
	}
	if perHalaman == 0 {
		perHalaman = PerHalamanBawaan
	}
	if halaman < 1 {
		rincian["halaman"] = "minimal 1"
	}
	if perHalaman < 1 || perHalaman > PerHalamanMaks {
		rincian["per_halaman"] = "antara 1 dan 100"
	}
	dari, sampai := periksaRentang(r, rincian)
	if len(rincian) > 0 {
		return HalamanPengguna{}, &GalatValidasi{Rincian: rincian}
	}

	pengguna, total, err := l.repo.DaftarPengguna(ctx, repository.SaringanPengguna{
		Cari: cari, CariNomor: PolaCariNomorHP(cari),
		SedangHaid: sedangHaid, TanggalHaid: hariIni(zonaCadangan, l.sekarang()),
		Batas: perHalaman, Lewati: (halaman - 1) * perHalaman,
	})
	if err != nil {
		return HalamanPengguna{}, err
	}
	daftar, err := l.hitungPengguna(ctx, pengguna, dari, sampai)
	if err != nil {
		return HalamanPengguna{}, err
	}
	return HalamanPengguna{Data: daftar, Halaman: halaman, PerHalaman: perHalaman, Total: total, Rentang: r}, nil
}

// RincianPengguna mengembalikan data satu pengguna, jadwalnya, status hari
// ini, dan kepatuhan sejak awal.
func (l *Laporan) RincianPengguna(ctx context.Context, id string) (RincianPengguna, error) {
	p, err := l.cariPengguna(ctx, id)
	if err != nil {
		return RincianPengguna{}, err
	}
	hasil, err := l.hitungPengguna(ctx, []repository.PenggunaRingkas{p}, tanggalPalingAwal, tanggalPalingAkhir)
	if err != nil {
		return RincianPengguna{}, err
	}
	jadwal, err := l.repo.JadwalPengguna(ctx, []string{p.ID})
	if err != nil {
		return RincianPengguna{}, err
	}
	haid, err := l.repo.PeriodeHaidPengguna(ctx, []string{p.ID})
	if err != nil {
		return RincianPengguna{}, err
	}
	return RincianPengguna{PenggunaLaporan: hasil[0], Jadwal: jadwal, PeriodeHaid: riwayatHaidDari(haid)}, nil
}

// Riwayat mengembalikan status setiap kejadian satu pengguna pada rentang.
// Bawaan: 30 hari sampai hari ini (WIB); paling panjang 366 hari.
func (l *Laporan) Riwayat(ctx context.Context, id string, r Rentang) (Riwayat, error) {
	sekarang := l.sekarang()
	rincian := map[string]string{}
	sampai := hariIni(zonaCadangan, sekarang)
	if r.Sampai != nil {
		sampai = *r.Sampai
	}
	dari := geserTanggalAman(sampai, -(RiwayatHariBawaan - 1))
	if r.Dari != nil {
		dari = *r.Dari
	}
	periksaRentang(Rentang{Dari: &dari, Sampai: &sampai}, rincian)
	if len(rincian) == 0 && geserTanggal(dari, RiwayatHariMaks-1) < sampai {
		rincian["dari"] = "rentang paling panjang 366 hari"
	}
	if len(rincian) > 0 {
		return Riwayat{}, &GalatValidasi{Rincian: rincian}
	}

	p, err := l.cariPengguna(ctx, id)
	if err != nil {
		return Riwayat{}, err
	}
	jadwal, err := l.repo.JadwalPengguna(ctx, []string{p.ID})
	if err != nil {
		return Riwayat{}, err
	}
	log, err := l.repo.LogPengguna(ctx, []string{p.ID}, dari, sampai)
	if err != nil {
		return Riwayat{}, err
	}
	haid, err := l.repo.PeriodeHaidPengguna(ctx, []string{p.ID})
	if err != nil {
		return Riwayat{}, err
	}
	kejadian := HitungKejadian(jadwal, log, BaruHariHaid(haid, sekarang), dari, sampai, sekarang, l.toleransi)
	return Riwayat{Dari: dari, Sampai: sampai, Kejadian: kejadian, Log: log, Jumlah: HitungJumlah(kejadian)}, nil
}

// Kepatuhan menghitung kepatuhan keseluruhan: total diminum semua
// pengguna dibagi total diminum + dilewati + terlewat. Bawaan
// rentang: sejak awal sampai hari ini.
func (l *Laporan) Kepatuhan(ctx context.Context, r Rentang) (KepatuhanKeseluruhan, error) {
	rincian := map[string]string{}
	dari, sampai := periksaRentang(r, rincian)
	if len(rincian) > 0 {
		return KepatuhanKeseluruhan{}, &GalatValidasi{Rincian: rincian}
	}
	pengguna, err := l.repo.SemuaPengguna(ctx)
	if err != nil {
		return KepatuhanKeseluruhan{}, err
	}
	daftar, err := l.hitungPengguna(ctx, pengguna, dari, sampai)
	if err != nil {
		return KepatuhanKeseluruhan{}, err
	}
	hasil := KepatuhanKeseluruhan{Rentang: r}
	for _, p := range daftar {
		hasil.Jumlah.Gabung(p.Kepatuhan)
		if p.Kepatuhan.KepatuhanPersen() != nil {
			hasil.JumlahPengguna++ // pengguna yang punya kejadian terhitung
		}
	}
	return hasil, nil
}

// hitungPengguna menghitung status hari ini dan kepatuhan rentang untuk
// beberapa pengguna dengan dua kueri saja (jadwal dan log), bukan kueri
// per pengguna.
func (l *Laporan) hitungPengguna(ctx context.Context, pengguna []repository.PenggunaRingkas, dari, sampai string) ([]PenggunaLaporan, error) {
	sekarang := l.sekarang()
	// Log diambil cukup lebar agar "hari ini" di zona mana pun (bisa
	// berbeda satu hari dari WIB) ikut terbaca.
	hariIniWIB := hariIni(zonaCadangan, sekarang)
	data, err := l.muatData(ctx, pengguna,
		minTanggal(dari, geserTanggal(hariIniWIB, -2)), maksTanggal(minTanggal(sampai, hariIniWIB), geserTanggal(hariIniWIB, 2)))
	if err != nil {
		return nil, err
	}
	periodeHaid, err := l.repo.PeriodeHaidPengguna(ctx, idPengguna(pengguna))
	if err != nil {
		return nil, err
	}
	haid := kelompokkanHaid(periodeHaid)

	hasil := make([]PenggunaLaporan, 0, len(pengguna))
	for _, p := range pengguna {
		jadwal, log := data.jadwal[p.ID], data.log[p.ID]
		hariHaid := BaruHariHaid(haid[p.ID], sekarang)
		hariIni := KejadianHariIni(jadwal, log, hariHaid, sekarang, l.toleransi)
		sedangHaid, haidHariKe := SedangHaidPada(haid[p.ID], hariIniWIB)
		hasil = append(hasil, PenggunaLaporan{
			SedangHaid:      sedangHaid,
			HaidHariKe:      haidHariKe,
			PenggunaRingkas: p,
			BelumSinkron:    belumSinkron(p.TerakhirSinkron, sekarang),
			StatusHariIni:   StatusTerburuk(hariIni),
			JumlahHariIni:   HitungJumlah(hariIni),
			Kepatuhan:       HitungJumlah(HitungKejadian(jadwal, log, hariHaid, dari, sampai, sekarang, l.toleransi)),
		})
	}
	return hasil, nil
}

// dataPengguna adalah jadwal dan log yang dikelompokkan per pengguna.
type dataPengguna struct {
	jadwal map[string][]repository.Jadwal
	log    map[string][]repository.LogMinum
}

// idPengguna mengambil id dari daftar pengguna.
func idPengguna(pengguna []repository.PenggunaRingkas) []string {
	id := make([]string, len(pengguna))
	for i, p := range pengguna {
		id[i] = p.ID
	}
	return id
}

func (l *Laporan) muatData(ctx context.Context, pengguna []repository.PenggunaRingkas, logDari, logSampai string) (dataPengguna, error) {
	id := idPengguna(pengguna)
	jadwal, err := l.repo.JadwalPengguna(ctx, id)
	if err != nil {
		return dataPengguna{}, err
	}
	log, err := l.repo.LogPengguna(ctx, id, logDari, logSampai)
	if err != nil {
		return dataPengguna{}, err
	}
	data := dataPengguna{jadwal: map[string][]repository.Jadwal{}, log: map[string][]repository.LogMinum{}}
	for _, j := range jadwal {
		data.jadwal[j.PenggunaID] = append(data.jadwal[j.PenggunaID], j)
	}
	for _, g := range log {
		data.log[g.PenggunaID] = append(data.log[g.PenggunaID], g)
	}
	return data, nil
}

func (l *Laporan) cariPengguna(ctx context.Context, id string) (repository.PenggunaRingkas, error) {
	p, err := l.repo.CariPengguna(ctx, id)
	if errors.Is(err, repository.ErrTidakDitemukan) {
		return p, ErrPenggunaTidakDitemukan
	}
	return p, err
}

// periksaRentang memeriksa format dan urutan rentang, lalu mengisi yang
// kosong dengan "sejak awal" dan "sampai hari ini".
func periksaRentang(r Rentang, rincian map[string]string) (dari, sampai string) {
	dari, sampai = tanggalPalingAwal, tanggalPalingAkhir
	if r.Dari != nil {
		if !tanggalSah(*r.Dari) {
			rincian["dari"] = "format YYYY-MM-DD"
		}
		dari = *r.Dari
	}
	if r.Sampai != nil {
		if !tanggalSah(*r.Sampai) {
			rincian["sampai"] = "format YYYY-MM-DD"
		}
		sampai = *r.Sampai
	}
	if len(rincian) == 0 && dari > sampai {
		rincian["sampai"] = "tidak boleh sebelum dari"
	}
	return dari, sampai
}

// geserTanggalAman menggeser tanggal bila formatnya sah; bila tidak,
// tanggal dikembalikan apa adanya agar validasi yang menolaknya.
func geserTanggalAman(tanggal string, n int) string {
	if !tanggalSah(tanggal) {
		return tanggal
	}
	return geserTanggal(tanggal, n)
}

// belumSinkron: belum pernah sinkron, atau sinkron terakhir lebih dari 24
// jam yang lalu.
func belumSinkron(terakhir *time.Time, sekarang time.Time) bool {
	return terakhir == nil || sekarang.Sub(*terakhir) > BatasBelumSinkron
}
