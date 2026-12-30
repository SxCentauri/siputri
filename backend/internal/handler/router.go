package handler

import (
	"net/http"
	"time"

	"github.com/go-chi/chi/v5"

	"siputri/internal/balasan"
	"siputri/internal/middleware"
	"siputri/internal/token"
)

// Batas permintaan (docs/05).
const (
	BatasMasukDaftarPerMenit = 10  // per alamat IP, untuk /auth/masuk dan /auth/daftar
	BatasUmumPerMenit        = 120 // per pengguna, untuk endpoint bertoken
)

// Dependensi adalah semua yang dibutuhkan router.
type Dependensi struct {
	DB      PemeriksaDatabase
	Auth    LayananAuth
	Sinkron LayananSinkron
	Admin   LayananAdmin
	Token   middleware.PemeriksaToken
	// Pembatas boleh nil; Router mengisinya dengan bawaan (PembatasBawaan).
	PembatasMasuk *middleware.Pembatas
	PembatasUmum  *middleware.Pembatas
	// CORSAsal: satu origin yang diizinkan memanggil dari peramban.
	// Kosong berarti tanpa CORS.
	CORSAsal string
}

// PembatasBawaan mengisi pembatas yang masih kosong sesuai docs/05.
func (d *Dependensi) PembatasBawaan() {
	if d.PembatasMasuk == nil {
		d.PembatasMasuk = middleware.BaruPembatas(BatasMasukDaftarPerMenit, time.Minute, nil)
	}
	if d.PembatasUmum == nil {
		d.PembatasUmum = middleware.BaruPembatas(BatasUmumPerMenit, time.Minute, nil)
	}
}

// Router menyusun semua alamat API. Semua alamat berawalan /api/v1
// (docs/05-api.md).
func Router(d Dependensi) http.Handler {
	d.PembatasBawaan()
	auth := Auth{Layanan: d.Auth}
	sinkron := Sinkron{Layanan: d.Sinkron}
	admin := Admin{Layanan: d.Admin}

	r := chi.NewRouter()
	// Pencatat di luar Pemulih, supaya balasan 500 karena panic ikut tercatat.
	r.Use(middleware.Pencatat)
	r.Use(middleware.Pemulih)
	// CORS sebelum routing, agar preflight OPTIONS dijawab sebelum dicari
	// rutenya (rute hanya punya GET dan POST). Tanpa efek bila CORSAsal kosong.
	r.Use(middleware.CORS(d.CORSAsal))

	r.NotFound(tidakDitemukan)
	// Metode yang tidak tersedia (misalnya POST ke endpoint admin yang hanya
	// membaca) dibalas sama dengan alamat tidak dikenal, dalam format JSON
	// docs/05. Harus dipasang sebelum Route agar ikut ke sub-router.
	r.MethodNotAllowed(tidakDitemukan)

	r.Route("/api/v1", func(r chi.Router) {
		r.Method(http.MethodGet, "/kesehatan",
			Kesehatan{DB: d.DB, BatasWaktu: BatasWaktuKesehatan})

		// /auth/* tanpa access token (docs/05). Masuk dan daftar dibatasi
		// lebih ketat per IP untuk menahan tebakan kata sandi.
		r.Route("/auth", func(r chi.Router) {
			r.With(middleware.BatasiPerIP(d.PembatasMasuk)).Post("/daftar", auth.Daftar)
			r.With(middleware.BatasiPerIP(d.PembatasMasuk)).Post("/masuk", auth.Masuk)
			r.Post("/segarkan", auth.Segarkan)
			r.Post("/keluar", auth.Keluar)
		})

		// Semua endpoint lain wajib access token.
		r.Group(func(r chi.Router) {
			r.Use(middleware.Autentikasi(d.Token))
			r.Use(middleware.BatasiPerPengguna(d.PembatasUmum))

			r.Get("/saya", auth.Saya)

			// /sinkron hanya untuk peran pengguna: admin tidak punya jadwal
			// dan tidak boleh menulis log pengguna.
			r.With(middleware.WajibPeran(token.PeranPengguna)).Post("/sinkron", sinkron.Sinkron)

			// /admin/* hanya untuk peran admin (403 untuk yang lain).
			r.Route("/admin", func(r chi.Router) {
				r.Use(middleware.WajibPeran(token.PeranAdmin))
				// Semua endpoint admin hanya membaca (docs/07).
				r.Get("/ringkasan", admin.Ringkasan)
				r.Get("/kepatuhan", admin.Kepatuhan)
				r.Get("/pengguna", admin.DaftarPengguna)
				r.Get("/pengguna/{id}", admin.RincianPengguna)
				r.Get("/pengguna/{id}/riwayat", admin.Riwayat)
				// Penangkap ini memastikan middleware di atas tetap berjalan
				// untuk alamat lain di bawah /admin (chi melewati middleware
				// sub-router untuk alamat tanpa rute), sehingga 401/403
				// diperiksa sebelum 404.
				r.HandleFunc("/*", tidakDitemukan)
			})
		})
	})
	return r
}

func tidakDitemukan(w http.ResponseWriter, _ *http.Request) {
	balasan.Gagal(w, http.StatusNotFound, balasan.KodeTidakDitemukan, balasan.PesanTidakDitemukan)
}
