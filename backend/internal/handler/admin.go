package handler

// Endpoint admin (docs/05). Semua
// hanya membaca: tidak ada endpoint admin yang mengubah data pengguna
// (docs/07). Autentikasi dan peran admin diperiksa middleware di router.

import (
	"context"
	"errors"
	"log/slog"
	"net/http"
	"strconv"
	"strings"
	"time"

	"github.com/go-chi/chi/v5"

	"siputri/internal/balasan"
	"siputri/internal/repository"
	"siputri/internal/service"
)

// pesanDataTidakDitemukan dipakai untuk pengguna yang tidak ada (atau
// bukan berperan pengguna). Sengaja umum.
const pesanDataTidakDitemukan = "Data tidak ditemukan."

// LayananAdmin adalah bagian service.Laporan yang dipakai handler.
type LayananAdmin interface {
	Ringkasan(ctx context.Context, tanggal string) (service.Ringkasan, error)
	DaftarPengguna(ctx context.Context, cari string, halaman, perHalaman int, r service.Rentang,
		sedangHaid *bool) (service.HalamanPengguna, error)
	RincianPengguna(ctx context.Context, id string) (service.RincianPengguna, error)
	Riwayat(ctx context.Context, id string, r service.Rentang) (service.Riwayat, error)
	Kepatuhan(ctx context.Context, r service.Rentang) (service.KepatuhanKeseluruhan, error)
}

// Admin menangani endpoint /admin/*.
type Admin struct {
	Layanan LayananAdmin
}

// Bentuk JSON balasan. Tidak ada kolom kata sandi atau token di sini.
type (
	jumlahJSON struct {
		Diminum  int `json:"diminum"`
		Dilewati int `json:"dilewati"`
		Belum    int `json:"belum"`
		Terlewat int `json:"terlewat"`
	}
	ringkasanJSON struct {
		Tanggal        string     `json:"tanggal"`
		Kejadian       jumlahJSON `json:"kejadian"`
		JumlahPengguna int        `json:"jumlah_pengguna"`
		BelumSinkron   int        `json:"belum_sinkron_24_jam"`
		// Periode haid: pengguna yang sedang haid pada tanggal itu
		// dan semua periode tercatat yang tidak dihapus.
		SedangHaid          int `json:"sedang_haid"`
		PeriodeHaidTercatat int `json:"periode_haid_tercatat"`
	}
	penggunaAdminJSON struct {
		ID              string     `json:"id"`
		Nama            string     `json:"nama"`
		NomorHP         *string    `json:"nomor_hp"`
		KodeResponden   *string    `json:"kode_responden"`
		Aktif           bool       `json:"aktif"`
		DibuatPada      time.Time  `json:"dibuat_pada"`
		TerakhirSinkron *time.Time `json:"terakhir_sinkron"`
		BelumSinkron    bool       `json:"belum_sinkron"`
		StatusHariIni   *string    `json:"status_hari_ini"`
		HariIni         jumlahJSON `json:"hari_ini"`
		Kepatuhan       jumlahJSON `json:"kepatuhan"`
		KepatuhanPersen *float64   `json:"kepatuhan_persen"`
		SedangHaid      bool       `json:"sedang_haid"`
		HaidHariKe      *int       `json:"haid_hari_ke"`
	}
	halamanPenggunaJSON struct {
		Data       []penggunaAdminJSON `json:"data"`
		Halaman    int                 `json:"halaman"`
		PerHalaman int                 `json:"per_halaman"`
		Total      int                 `json:"total"`
		Dari       *string             `json:"dari"`
		Sampai     *string             `json:"sampai"`
	}
	// riwayatHaidJSON hanya tanggal dan lama hari.
	riwayatHaidJSON struct {
		Mulai    string  `json:"mulai"`
		Selesai  *string `json:"selesai"`
		LamaHari *int    `json:"lama_hari"`
	}
	rincianPenggunaJSON struct {
		Pengguna    penggunaAdminJSON `json:"pengguna"`
		Jadwal      []jadwalJSON      `json:"jadwal"`
		PeriodeHaid []riwayatHaidJSON `json:"periode_haid"`
	}
	kejadianJSON struct {
		Tanggal   string `json:"tanggal"`
		Jam       string `json:"jam"`
		ZonaWaktu string `json:"zona_waktu"`
		JadwalID  string `json:"jadwal_id"`
		Status    string `json:"status"`
		// Jenis: "mingguan" atau "harian" (hari haid yang dihitung).
		Jenis string `json:"jenis"`
	}
	riwayatJSON struct {
		PenggunaID      string         `json:"pengguna_id"`
		Dari            string         `json:"dari"`
		Sampai          string         `json:"sampai"`
		Kejadian        []kejadianJSON `json:"kejadian"`
		LogMinum        []logJSON      `json:"log_minum"`
		Jumlah          jumlahJSON     `json:"jumlah"`
		KepatuhanPersen *float64       `json:"kepatuhan_persen"`
	}
	kepatuhanJSON struct {
		Dari            *string    `json:"dari"`
		Sampai          *string    `json:"sampai"`
		Kejadian        jumlahJSON `json:"kejadian"`
		KepatuhanPersen *float64   `json:"kepatuhan_persen"`
		JumlahPengguna  int        `json:"jumlah_pengguna"`
	}
)

// Ringkasan menangani GET /admin/ringkasan?tanggal=.
func (h Admin) Ringkasan(w http.ResponseWriter, r *http.Request) {
	hasil, err := h.Layanan.Ringkasan(r.Context(), strings.TrimSpace(r.URL.Query().Get("tanggal")))
	if err != nil {
		tulisGalatAdmin(w, err)
		return
	}
	balasan.JSON(w, http.StatusOK, ringkasanJSON{
		Tanggal: hasil.Tanggal, Kejadian: jumlahJSONDari(hasil.Jumlah),
		JumlahPengguna: hasil.JumlahPengguna, BelumSinkron: hasil.BelumSinkron,
		SedangHaid: hasil.SedangHaid, PeriodeHaidTercatat: hasil.PeriodeHaid,
	})
}

// DaftarPengguna menangani GET /admin/pengguna?cari=&halaman=&per_halaman=&dari=&sampai=.
func (h Admin) DaftarPengguna(w http.ResponseWriter, r *http.Request) {
	q := r.URL.Query()
	rincian := map[string]string{}
	halaman := bacaAngka(q.Get("halaman"), "halaman", rincian)
	perHalaman := bacaAngka(q.Get("per_halaman"), "per_halaman", rincian)
	sedangHaid := bacaBoolean(q.Get("sedang_haid"), "sedang_haid", rincian)
	if len(rincian) > 0 {
		balasan.GagalRinci(w, http.StatusBadRequest, balasan.KodeValidasiGagal, balasan.PesanValidasiGagal, rincian)
		return
	}
	hasil, err := h.Layanan.DaftarPengguna(r.Context(), strings.TrimSpace(q.Get("cari")), halaman, perHalaman, bacaRentang(r), sedangHaid)
	if err != nil {
		tulisGalatAdmin(w, err)
		return
	}
	b := halamanPenggunaJSON{
		Data: []penggunaAdminJSON{}, Halaman: hasil.Halaman, PerHalaman: hasil.PerHalaman,
		Total: hasil.Total, Dari: hasil.Rentang.Dari, Sampai: hasil.Rentang.Sampai,
	}
	for _, p := range hasil.Data {
		b.Data = append(b.Data, penggunaAdminJSONDari(p))
	}
	balasan.JSON(w, http.StatusOK, b)
}

// RincianPengguna menangani GET /admin/pengguna/{id}.
func (h Admin) RincianPengguna(w http.ResponseWriter, r *http.Request) {
	hasil, err := h.Layanan.RincianPengguna(r.Context(), chi.URLParam(r, "id"))
	if err != nil {
		tulisGalatAdmin(w, err)
		return
	}
	b := rincianPenggunaJSON{
		Pengguna: penggunaAdminJSONDari(hasil.PenggunaLaporan), Jadwal: []jadwalJSON{},
		PeriodeHaid: []riwayatHaidJSON{},
	}
	for _, j := range hasil.Jadwal {
		b.Jadwal = append(b.Jadwal, jadwalJSONDari(j))
	}
	for _, h := range hasil.PeriodeHaid {
		b.PeriodeHaid = append(b.PeriodeHaid, riwayatHaidJSON(h))
	}
	balasan.JSON(w, http.StatusOK, b)
}

// Riwayat menangani GET /admin/pengguna/{id}/riwayat?dari=&sampai=.
func (h Admin) Riwayat(w http.ResponseWriter, r *http.Request) {
	id := chi.URLParam(r, "id")
	hasil, err := h.Layanan.Riwayat(r.Context(), id, bacaRentang(r))
	if err != nil {
		tulisGalatAdmin(w, err)
		return
	}
	b := riwayatJSON{
		PenggunaID: id, Dari: hasil.Dari, Sampai: hasil.Sampai,
		Kejadian: []kejadianJSON{}, LogMinum: []logJSON{},
		Jumlah: jumlahJSONDari(hasil.Jumlah), KepatuhanPersen: hasil.Jumlah.KepatuhanPersen(),
	}
	for _, k := range hasil.Kejadian {
		b.Kejadian = append(b.Kejadian, kejadianJSON{
			Tanggal: k.Tanggal, Jam: k.Jam, ZonaWaktu: k.ZonaWaktu, JadwalID: k.JadwalID, Status: k.Status,
			Jenis: jenisKejadianJSON(k.Harian),
		})
	}
	for _, l := range hasil.Log {
		b.LogMinum = append(b.LogMinum, logJSONDari(l))
	}
	balasan.JSON(w, http.StatusOK, b)
}

// Kepatuhan menangani GET /admin/kepatuhan?dari=&sampai=.
func (h Admin) Kepatuhan(w http.ResponseWriter, r *http.Request) {
	hasil, err := h.Layanan.Kepatuhan(r.Context(), bacaRentang(r))
	if err != nil {
		tulisGalatAdmin(w, err)
		return
	}
	balasan.JSON(w, http.StatusOK, kepatuhanJSON{
		Dari: hasil.Rentang.Dari, Sampai: hasil.Rentang.Sampai,
		Kejadian: jumlahJSONDari(hasil.Jumlah), KepatuhanPersen: hasil.Jumlah.KepatuhanPersen(),
		JumlahPengguna: hasil.JumlahPengguna,
	})
}

// bacaRentang membaca parameter dari dan sampai. Kosong berarti tidak
// diisi; formatnya diperiksa service.
func bacaRentang(r *http.Request) service.Rentang {
	var hasil service.Rentang
	if s := strings.TrimSpace(r.URL.Query().Get("dari")); s != "" {
		hasil.Dari = &s
	}
	if s := strings.TrimSpace(r.URL.Query().Get("sampai")); s != "" {
		hasil.Sampai = &s
	}
	return hasil
}

// bacaAngka membaca parameter bilangan bulat. Kosong berarti 0 (bawaan
// service); bukan angka dicatat di rincian.
func bacaAngka(nilai, nama string, rincian map[string]string) int {
	nilai = strings.TrimSpace(nilai)
	if nilai == "" {
		return 0
	}
	n, err := strconv.Atoi(nilai)
	if err != nil || n < 1 {
		rincian[nama] = "harus angka 1 atau lebih"
	}
	return n
}

// bacaBoolean membaca parameter true atau false. Kosong berarti tidak
// disaring (nil); nilai lain dicatat di rincian.
func bacaBoolean(nilai, nama string, rincian map[string]string) *bool {
	switch strings.TrimSpace(nilai) {
	case "":
		return nil
	case "true":
		benar := true
		return &benar
	case "false":
		salah := false
		return &salah
	default:
		rincian[nama] = "harus true atau false"
		return nil
	}
}

// tulisGalatAdmin menerjemahkan galat service menjadi balasan HTTP.
func tulisGalatAdmin(w http.ResponseWriter, err error) {
	var galatValidasi *service.GalatValidasi
	switch {
	case errors.As(err, &galatValidasi):
		balasan.GagalRinci(w, http.StatusBadRequest,
			balasan.KodeValidasiGagal, balasan.PesanValidasiGagal, galatValidasi.Rincian)
	case errors.Is(err, service.ErrPenggunaTidakDitemukan):
		balasan.Gagal(w, http.StatusNotFound, balasan.KodeTidakDitemukan, pesanDataTidakDitemukan)
	default:
		// Galat repository hanya memuat SQLSTATE, tanpa isi data.
		slog.Error("galat admin", "galat", err)
		balasan.Gagal(w, http.StatusInternalServerError,
			balasan.KodeKesalahanServer, balasan.PesanKesalahanServer)
	}
}

func jumlahJSONDari(j service.Jumlah) jumlahJSON {
	return jumlahJSON{Diminum: j.Diminum, Dilewati: j.Dilewati, Belum: j.Belum, Terlewat: j.Terlewat}
}

func penggunaAdminJSONDari(p service.PenggunaLaporan) penggunaAdminJSON {
	var sinkron *time.Time
	if p.TerakhirSinkron != nil {
		utc := p.TerakhirSinkron.UTC()
		sinkron = &utc
	}
	return penggunaAdminJSON{
		ID: p.ID, Nama: p.Nama, NomorHP: p.NomorHP, KodeResponden: p.KodeResponden,
		Aktif: p.Aktif, DibuatPada: p.DibuatPada.UTC(), TerakhirSinkron: sinkron,
		BelumSinkron: p.BelumSinkron, StatusHariIni: p.StatusHariIni,
		HariIni: jumlahJSONDari(p.JumlahHariIni), Kepatuhan: jumlahJSONDari(p.Kepatuhan),
		KepatuhanPersen: p.Kepatuhan.KepatuhanPersen(),
		SedangHaid:      p.SedangHaid, HaidHariKe: p.HaidHariKe,
	}
}

func logJSONDari(l repository.LogMinum) logJSON {
	return logJSON{
		ID: l.ID, JadwalID: l.JadwalID, TanggalTerjadwal: l.TanggalTerjadwal,
		Status: l.Status, JumlahTunda: l.JumlahTunda, DikonfirmasiPada: l.DikonfirmasiPada.UTC(),
	}
}

// jenisKejadianJSON menamai jenis kejadian untuk website admin.
func jenisKejadianJSON(harian bool) string {
	if harian {
		return "harian"
	}
	return "mingguan"
}
