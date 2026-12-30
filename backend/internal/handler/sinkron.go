package handler

// POST /sinkron (docs/05). Handler hanya membaca JSON,
// memeriksa batas, dan menulis balasan; aturan sinkron ada di service.

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"net/http"
	"strings"
	"time"

	"siputri/internal/balasan"
	"siputri/internal/middleware"
	"siputri/internal/repository"
	"siputri/internal/service"
)

// ukuranBodySinkronMaks: 500 jadwal dan 500 log muat jauh di bawah 1 MB.
const ukuranBodySinkronMaks = 1 << 20

// LayananSinkron adalah bagian service.Sinkron yang dipakai handler.
type LayananSinkron interface {
	Sinkron(ctx context.Context, penggunaID string, p service.PermintaanSinkron) (service.HasilSinkron, error)
}

// Sinkron menangani POST /sinkron.
type Sinkron struct {
	Layanan LayananSinkron
}

// Bentuk JSON permintaan dan balasan. Nama kolom sama dengan tabel
// (docs/04) dan HP.
type (
	jadwalMasukJSON struct {
		ID             string  `json:"id"`
		Jam            string  `json:"jam"`
		ZonaWaktu      string  `json:"zona_waktu"`
		HariMinggu     *int    `json:"hari_minggu"`
		TanggalMulai   string  `json:"tanggal_mulai"`
		TanggalSelesai *string `json:"tanggal_selesai"`
		DihapusPada    *string `json:"dihapus_pada"`
		DibuatPada     string  `json:"dibuat_pada"`
		DiperbaruiPada string  `json:"diperbarui_pada"`
	}
	logMasukJSON struct {
		ID               string `json:"id"`
		JadwalID         string `json:"jadwal_id"`
		TanggalTerjadwal string `json:"tanggal_terjadwal"`
		Status           string `json:"status"`
		JumlahTunda      int    `json:"jumlah_tunda"`
		DikonfirmasiPada string `json:"dikonfirmasi_pada"`
	}
	// periodeHaidMasukJSON: zona_waktu hanya untuk memeriksa tanggal masa
	// depan dan tidak disimpan.
	periodeHaidMasukJSON struct {
		ID             string  `json:"id"`
		Mulai          string  `json:"mulai"`
		Selesai        *string `json:"selesai"`
		ZonaWaktu      string  `json:"zona_waktu"`
		DihapusPada    *string `json:"dihapus_pada"`
		DibuatPada     string  `json:"dibuat_pada"`
		DiperbaruiPada string  `json:"diperbarui_pada"`
	}
	profilMasukJSON struct {
		PernahHaid     *bool  `json:"pernah_haid"`
		DiperbaruiPada string `json:"diperbarui_pada"`
	}
	permintaanSinkron struct {
		Sejak       *string                `json:"sejak"`
		Jadwal      []jadwalMasukJSON      `json:"jadwal"`
		LogMinum    []logMasukJSON         `json:"log_minum"`
		PeriodeHaid []periodeHaidMasukJSON `json:"periode_haid"`
		Profil      *profilMasukJSON       `json:"profil"`
	}

	jadwalJSON struct {
		ID             string     `json:"id"`
		Jam            string     `json:"jam"`
		ZonaWaktu      string     `json:"zona_waktu"`
		HariMinggu     *int       `json:"hari_minggu"`
		TanggalMulai   string     `json:"tanggal_mulai"`
		TanggalSelesai *string    `json:"tanggal_selesai"`
		DihapusPada    *time.Time `json:"dihapus_pada"`
		DibuatPada     time.Time  `json:"dibuat_pada"`
		DiperbaruiPada time.Time  `json:"diperbarui_pada"`
	}
	logJSON struct {
		ID               string    `json:"id"`
		JadwalID         string    `json:"jadwal_id"`
		TanggalTerjadwal string    `json:"tanggal_terjadwal"`
		Status           string    `json:"status"`
		JumlahTunda      int       `json:"jumlah_tunda"`
		DikonfirmasiPada time.Time `json:"dikonfirmasi_pada"`
	}
	// periodeHaidJSON hanya memuat tanggal dan waktu pencatatan.
	periodeHaidJSON struct {
		ID             string     `json:"id"`
		Mulai          string     `json:"mulai"`
		Selesai        *string    `json:"selesai"`
		DihapusPada    *time.Time `json:"dihapus_pada"`
		DibuatPada     time.Time  `json:"dibuat_pada"`
		DiperbaruiPada time.Time  `json:"diperbarui_pada"`
	}
	profilJSON struct {
		PernahHaid     *bool      `json:"pernah_haid"`
		DiperbaruiPada *time.Time `json:"diperbarui_pada"`
	}
	ditolakJSON struct {
		Jenis  string `json:"jenis"`
		ID     string `json:"id"`
		Alasan string `json:"alasan"`
	}
	balasanSinkron struct {
		WaktuServer time.Time         `json:"waktu_server"`
		Jadwal      []jadwalJSON      `json:"jadwal"`
		LogMinum    []logJSON         `json:"log_minum"`
		PeriodeHaid []periodeHaidJSON `json:"periode_haid"`
		Profil      profilJSON        `json:"profil"`
		Ditolak     []ditolakJSON     `json:"ditolak"`
	}
)

// Sinkron menangani POST /sinkron. pengguna_id diambil dari access token.
func (h Sinkron) Sinkron(w http.ResponseWriter, r *http.Request) {
	id, ok := middleware.IdentitasDari(r.Context())
	if !ok {
		balasan.Gagal(w, http.StatusUnauthorized,
			balasan.KodeTidakTerautentikasi, balasan.PesanTidakTerautentikasi)
		return
	}
	var p permintaanSinkron
	if !bacaJSONBatas(w, r, &p, ukuranBodySinkronMaks) {
		return
	}
	permintaan, rincian := ubahPermintaanSinkron(p)
	if len(rincian) > 0 {
		balasan.GagalRinci(w, http.StatusBadRequest,
			balasan.KodeValidasiGagal, balasan.PesanValidasiGagal, rincian)
		return
	}

	hasil, err := h.Layanan.Sinkron(r.Context(), id.PenggunaID, permintaan)
	switch {
	case err == nil:
		balasan.JSON(w, http.StatusOK, balasanSinkronDari(hasil))
	case errors.Is(err, service.ErrPenggunaTidakAda):
		// Akun dihapus atau dinonaktifkan setelah token terbit.
		balasan.Gagal(w, http.StatusUnauthorized,
			balasan.KodeTidakTerautentikasi, balasan.PesanTidakTerautentikasi)
	default:
		// Galat dari repository hanya memuat SQLSTATE, tanpa isi data.
		slog.Error("galat sinkron", "galat", err)
		balasan.Gagal(w, http.StatusInternalServerError,
			balasan.KodeKesalahanServer, balasan.PesanKesalahanServer)
	}
}

// ubahPermintaanSinkron memeriksa bagian yang menggagalkan seluruh
// permintaan (sejak dan batas jumlah item). Isi setiap item diperiksa
// service satu per satu.
func ubahPermintaanSinkron(p permintaanSinkron) (service.PermintaanSinkron, map[string]string) {
	rincian := map[string]string{}
	var hasil service.PermintaanSinkron

	if p.Sejak != nil && strings.TrimSpace(*p.Sejak) != "" {
		t, err := time.Parse(time.RFC3339Nano, strings.TrimSpace(*p.Sejak))
		if err != nil {
			rincian["sejak"] = "format waktu tidak sah"
		} else {
			hasil.Sejak = &t
		}
	}
	batas := fmt.Sprintf("maksimal %d item per permintaan", service.BatasItemSinkron)
	if len(p.Jadwal) > service.BatasItemSinkron {
		rincian["jadwal"] = batas
	}
	if len(p.LogMinum) > service.BatasItemSinkron {
		rincian["log_minum"] = batas
	}
	if len(p.PeriodeHaid) > service.BatasItemSinkron {
		rincian["periode_haid"] = batas
	}
	if len(rincian) > 0 {
		return hasil, rincian
	}

	for _, j := range p.Jadwal {
		hasil.Jadwal = append(hasil.Jadwal, service.JadwalMasuk(j))
	}
	for _, l := range p.LogMinum {
		hasil.LogMinum = append(hasil.LogMinum, service.LogMasuk(l))
	}
	for _, h := range p.PeriodeHaid {
		hasil.PeriodeHaid = append(hasil.PeriodeHaid, service.PeriodeHaidMasuk(h))
	}
	if p.Profil != nil {
		profil := service.ProfilMasuk(*p.Profil)
		hasil.Profil = &profil
	}
	return hasil, nil
}

// balasanSinkronDari mengubah hasil service menjadi JSON. Daftar kosong
// dikirim sebagai [] (bukan null) agar HP tidak perlu memeriksa null.
func balasanSinkronDari(h service.HasilSinkron) balasanSinkron {
	b := balasanSinkron{
		WaktuServer: h.WaktuServer.UTC(),
		Jadwal:      []jadwalJSON{},
		LogMinum:    []logJSON{},
		PeriodeHaid: []periodeHaidJSON{},
		Profil:      profilJSONDari(h.Profil),
		Ditolak:     []ditolakJSON{},
	}
	for _, j := range h.Jadwal {
		b.Jadwal = append(b.Jadwal, jadwalJSONDari(j))
	}
	for _, l := range h.LogMinum {
		b.LogMinum = append(b.LogMinum, logJSONDari(l))
	}
	for _, p := range h.PeriodeHaid {
		b.PeriodeHaid = append(b.PeriodeHaid, periodeHaidJSONDari(p))
	}
	for _, d := range h.Ditolak {
		b.Ditolak = append(b.Ditolak, ditolakJSON(d))
	}
	return b
}

func periodeHaidJSONDari(p repository.PeriodeHaid) periodeHaidJSON {
	return periodeHaidJSON{
		ID: p.ID, Mulai: p.Mulai, Selesai: p.Selesai, DihapusPada: utcAtauNil(p.DihapusPada),
		DibuatPada: p.DibuatPada.UTC(), DiperbaruiPada: p.DiperbaruiPada.UTC(),
	}
}

func profilJSONDari(p repository.PernahHaid) profilJSON {
	return profilJSON{PernahHaid: p.Nilai, DiperbaruiPada: utcAtauNil(p.DiperbaruiPada)}
}

// utcAtauNil mengubah waktu ke UTC, atau tetap nil.
func utcAtauNil(t *time.Time) *time.Time {
	if t == nil {
		return nil
	}
	utc := t.UTC()
	return &utc
}

func jadwalJSONDari(j repository.Jadwal) jadwalJSON {
	var dihapus *time.Time
	if j.DihapusPada != nil {
		utc := j.DihapusPada.UTC()
		dihapus = &utc
	}
	return jadwalJSON{
		ID: j.ID, Jam: j.Jam, ZonaWaktu: j.ZonaWaktu, HariMinggu: j.HariMinggu,
		TanggalMulai: j.TanggalMulai, TanggalSelesai: j.TanggalSelesai,
		DihapusPada: dihapus, DibuatPada: j.DibuatPada.UTC(), DiperbaruiPada: j.DiperbaruiPada.UTC(),
	}
}
