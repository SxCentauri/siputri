package handler

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"siputri/internal/middleware"
	"siputri/internal/service"
	"siputri/internal/token"
)

// layananPalsu meniru service.Auth dan mencatat apa yang diterimanya.
type layananPalsu struct {
	galat     error
	daftar    service.DataDaftar
	masukHP   string
	sayaID    string
	dipanggil int
}

var hasilContoh = service.HasilMasuk{
	Pengguna:     service.Profil{ID: "id-a", Nama: "Contoh", NomorHP: "+6281234567890", Peran: "pengguna"},
	AccessToken:  "access-contoh",
	RefreshToken: "refresh-contoh",
}

func (l *layananPalsu) Daftar(_ context.Context, d service.DataDaftar) (service.HasilMasuk, error) {
	l.dipanggil++
	l.daftar = d
	return hasilContoh, l.galat
}

func (l *layananPalsu) Masuk(_ context.Context, nomorHP, _ string) (service.HasilMasuk, error) {
	l.dipanggil++
	l.masukHP = nomorHP
	return hasilContoh, l.galat
}

func (l *layananPalsu) Segarkan(context.Context, string) (service.HasilMasuk, error) {
	l.dipanggil++
	return hasilContoh, l.galat
}

func (l *layananPalsu) Keluar(context.Context, string) error {
	l.dipanggil++
	return l.galat
}

func (l *layananPalsu) Saya(_ context.Context, id string) (service.Profil, error) {
	l.dipanggil++
	l.sayaID = id
	return service.Profil{ID: id, Nama: "Contoh", NomorHP: "+6281234567890", Peran: "pengguna"}, l.galat
}

var kunciTes = []byte("kunci-tes-0123456789-0123456789-xyz")

// routerTes membuat router lengkap dengan layanan palsu dan pembuat token asli.
func routerTes(l *layananPalsu) (http.Handler, *token.Pembuat) {
	pembuat := token.BaruPembuat(kunciTes, 15*time.Minute, nil)
	return Router(Dependensi{DB: &dbPalsu{}, Auth: l, Token: pembuat}), pembuat
}

func kirim(h http.Handler, metode, alamat, isi, tokenAkses string) *httptest.ResponseRecorder {
	req := httptest.NewRequest(metode, alamat, strings.NewReader(isi))
	req.Header.Set("Content-Type", "application/json")
	if tokenAkses != "" {
		req.Header.Set("Authorization", "Bearer "+tokenAkses)
	}
	rec := httptest.NewRecorder()
	h.ServeHTTP(rec, req)
	return rec
}

type isiKesalahanRinci struct {
	Kesalahan struct {
		Kode    string            `json:"kode"`
		Pesan   string            `json:"pesan"`
		Rincian map[string]string `json:"rincian"`
	} `json:"kesalahan"`
}

func bacaKesalahan(t *testing.T, rec *httptest.ResponseRecorder) isiKesalahanRinci {
	t.Helper()
	var isi isiKesalahanRinci
	if err := json.Unmarshal(rec.Body.Bytes(), &isi); err != nil || isi.Kesalahan.Kode == "" || isi.Kesalahan.Pesan == "" {
		t.Fatalf("bukan format kesalahan docs/05: %s", rec.Body.String())
	}
	return isi
}

const daftarSah = `{"nama":" Contoh ","nomor_hp":" 0812-3456-7890 ","kata_sandi":"rahasia-tes-123","setuju":true,"versi_persetujuan":"1.0"}`

func TestDaftarHandler(t *testing.T) {
	t.Run("berhasil 201", func(t *testing.T) {
		l := &layananPalsu{}
		r, _ := routerTes(l)
		rec := kirim(r, http.MethodPost, "/api/v1/auth/daftar", daftarSah, "")
		if rec.Code != http.StatusCreated {
			t.Fatalf("status = %d: %s", rec.Code, rec.Body.String())
		}
		var isi balasanMasuk
		if err := json.Unmarshal(rec.Body.Bytes(), &isi); err != nil || isi.AccessToken == "" || isi.Pengguna.ID == "" {
			t.Fatalf("balasan tidak lengkap: %s", rec.Body.String())
		}
		if strings.Contains(rec.Body.String(), "kata_sandi") {
			t.Error("balasan memuat kata sandi")
		}
		if l.daftar.Nama != "Contoh" || l.daftar.NomorHP != "+6281234567890" {
			t.Errorf("isian tidak dirapikan: %+v", l.daftar)
		}
		if !strings.Contains(rec.Body.String(), `"nomor_hp":"+6281234567890"`) || strings.Contains(rec.Body.String(), `"email"`) {
			t.Errorf("balasan harus memuat nomor_hp dan tanpa email: %s", rec.Body.String())
		}
	})

	tes := []struct {
		nama       string
		isi        string
		galat      error
		mauStatus  int
		mauKode    string
		mauRincian string
	}{
		{"JSON rusak", `{"nama":`, nil, 400, "VALIDASI_GAGAL", ""},
		{"isi tambahan setelah JSON", daftarSah + `{}`, nil, 400, "VALIDASI_GAGAL", ""},
		{"tidak setuju", strings.Replace(daftarSah, `"setuju":true`, `"setuju":false`, 1), nil, 400, "VALIDASI_GAGAL", "setuju"},
		{"kata sandi pendek", strings.Replace(daftarSah, "rahasia-tes-123", "pendek", 1), nil, 400, "VALIDASI_GAGAL", "kata_sandi"},
		{"nomor HP kosong", strings.Replace(daftarSah, " 0812-3456-7890 ", "", 1), nil, 400, "VALIDASI_GAGAL", "nomor_hp"},
		{"nomor HP telepon rumah", strings.Replace(daftarSah, " 0812-3456-7890 ", "021-1234-5678", 1), nil, 400, "VALIDASI_GAGAL", "nomor_hp"},
		{"email bukan pengganti nomor HP", strings.Replace(daftarSah, `"nomor_hp":" 0812-3456-7890 "`, `"email":"contoh@contoh.test"`, 1), nil, 400, "VALIDASI_GAGAL", "nomor_hp"},
		{"nomor HP kembar", daftarSah, service.ErrNomorHPSudahAda, 409, "SUDAH_ADA", ""},
		{"galat tak terduga", daftarSah, errors.New("PostgreSQL menolak (SQLSTATE 08006)"), 500, "KESALAHAN_SERVER", ""},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			l := &layananPalsu{galat: tt.galat}
			r, _ := routerTes(l)
			rec := kirim(r, http.MethodPost, "/api/v1/auth/daftar", tt.isi, "")
			if rec.Code != tt.mauStatus {
				t.Fatalf("status = %d, mau %d: %s", rec.Code, tt.mauStatus, rec.Body.String())
			}
			k := bacaKesalahan(t, rec)
			if k.Kesalahan.Kode != tt.mauKode {
				t.Errorf("kode = %q, mau %q", k.Kesalahan.Kode, tt.mauKode)
			}
			if tt.mauRincian != "" && k.Kesalahan.Rincian[tt.mauRincian] == "" {
				t.Errorf("rincian %q kosong: %v", tt.mauRincian, k.Kesalahan.Rincian)
			}
			for _, bocor := range []string{"rahasia-tes", "pendek", "SQLSTATE", "PostgreSQL", "021-1234", "3456-7890"} {
				if strings.Contains(rec.Body.String(), bocor) {
					t.Errorf("balasan memuat %q: %s", bocor, rec.Body.String())
				}
			}
		})
	}
}

// Pesan gagal masuk harus identik untuk nomor HP tidak terdaftar dan kata
// sandi salah. Service mengembalikan galat yang sama untuk keduanya (diuji
// di service); di sini dipastikan balasan HTTP-nya sama sampai ke byte.
func TestMasukGagalIdentik(t *testing.T) {
	kirimMasuk := func(isi string) *httptest.ResponseRecorder {
		r, _ := routerTes(&layananPalsu{galat: service.ErrKredensialSalah})
		return kirim(r, http.MethodPost, "/api/v1/auth/masuk", isi, "")
	}
	nomorSalah := kirimMasuk(`{"nomor_hp":"0812 9999 9999","kata_sandi":"rahasia-tes-123"}`)
	sandiSalah := kirimMasuk(`{"nomor_hp":"0812 3456 7890","kata_sandi":"sandi-salah-999"}`)

	if nomorSalah.Code != http.StatusUnauthorized || sandiSalah.Code != http.StatusUnauthorized {
		t.Fatalf("status = %d dan %d, mau 401", nomorSalah.Code, sandiSalah.Code)
	}
	if nomorSalah.Body.String() != sandiSalah.Body.String() {
		t.Errorf("balasan berbeda:\n%s\n%s", nomorSalah.Body.String(), sandiSalah.Body.String())
	}
	if k := bacaKesalahan(t, nomorSalah); k.Kesalahan.Pesan != PesanMasukGagal {
		t.Errorf("pesan = %q", k.Kesalahan.Pesan)
	}
	if strings.Contains(nomorSalah.Body.String(), "9999") {
		t.Error("balasan memantulkan nomor")
	}
}

// Nomor dinormalkan handler sebelum diteruskan ke service.
func TestMasukMenormalkanNomorHP(t *testing.T) {
	for _, bentuk := range []string{"0812-3456-7890", "62 812 3456 7890", "+6281234567890"} {
		l := &layananPalsu{}
		r, _ := routerTes(l)
		rec := kirim(r, http.MethodPost, "/api/v1/auth/masuk",
			`{"nomor_hp":"`+bentuk+`","kata_sandi":"rahasia-tes-123"}`, "")
		if rec.Code != http.StatusOK || l.masukHP != "+6281234567890" {
			t.Errorf("%q: status %d, diteruskan %q", bentuk, rec.Code, l.masukHP)
		}
	}
}

func TestMasukNomorHPTidakSah(t *testing.T) {
	l := &layananPalsu{}
	r, _ := routerTes(l)
	rec := kirim(r, http.MethodPost, "/api/v1/auth/masuk", `{"nomor_hp":"021 1234 5678","kata_sandi":"rahasia-tes-123"}`, "")
	if rec.Code != http.StatusBadRequest || l.dipanggil != 0 {
		t.Fatalf("status = %d, layanan dipanggil %d kali", rec.Code, l.dipanggil)
	}
	k := bacaKesalahan(t, rec)
	if k.Kesalahan.Kode != "VALIDASI_GAGAL" || k.Kesalahan.Rincian["nomor_hp"] == "" {
		t.Errorf("kesalahan = %+v", k.Kesalahan)
	}
	if strings.Contains(rec.Body.String(), "1234") {
		t.Error("balasan memantulkan nomor")
	}
}

func TestMasukIsianKosong(t *testing.T) {
	l := &layananPalsu{}
	r, _ := routerTes(l)
	rec := kirim(r, http.MethodPost, "/api/v1/auth/masuk", `{"nomor_hp":"","kata_sandi":""}`, "")
	if rec.Code != http.StatusBadRequest || l.dipanggil != 0 {
		t.Fatalf("status = %d, layanan dipanggil %d kali", rec.Code, l.dipanggil)
	}
}

func TestSegarkanDanKeluarHandler(t *testing.T) {
	tes := []struct {
		nama      string
		alamat    string
		isi       string
		galat     error
		mauStatus int
	}{
		{"segarkan berhasil", "/api/v1/auth/segarkan", `{"refresh_token":"abc"}`, nil, 200},
		{"segarkan token tidak sah", "/api/v1/auth/segarkan", `{"refresh_token":"abc"}`, service.ErrSesiTidakSah, 401},
		{"segarkan tanpa token", "/api/v1/auth/segarkan", `{}`, nil, 400},
		{"segarkan token terlalu panjang", "/api/v1/auth/segarkan", `{"refresh_token":"` + strings.Repeat("a", 201) + `"}`, nil, 400},
		{"keluar berhasil", "/api/v1/auth/keluar", `{"refresh_token":"abc"}`, nil, 204},
		{"keluar tanpa token", "/api/v1/auth/keluar", `{"refresh_token":"  "}`, nil, 400},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			r, _ := routerTes(&layananPalsu{galat: tt.galat})
			rec := kirim(r, http.MethodPost, tt.alamat, tt.isi, "")
			if rec.Code != tt.mauStatus {
				t.Fatalf("status = %d, mau %d: %s", rec.Code, tt.mauStatus, rec.Body.String())
			}
			if tt.mauStatus >= 400 {
				bacaKesalahan(t, rec)
			}
		})
	}
}

func TestEndpointTerlindungi(t *testing.T) {
	l := &layananPalsu{}
	r, pembuat := routerTes(l)
	tokenPengguna, _ := pembuat.Terbitkan(token.Identitas{PenggunaID: "id-a", Peran: token.PeranPengguna})
	tokenAdmin, _ := pembuat.Terbitkan(token.Identitas{PenggunaID: "id-admin", Peran: token.PeranAdmin})

	tes := []struct {
		nama      string
		alamat    string
		token     string
		mauStatus int
		mauKode   string
	}{
		{"saya tanpa token", "/api/v1/saya", "", 401, "TIDAK_TERAUTENTIKASI"},
		{"saya token rusak", "/api/v1/saya", "rusak", 401, "TIDAK_TERAUTENTIKASI"},
		{"saya dengan token", "/api/v1/saya", tokenPengguna, 200, ""},
		{"admin tanpa token", "/api/v1/admin/ringkasan", "", 401, "TIDAK_TERAUTENTIKASI"},
		{"admin dengan peran pengguna", "/api/v1/admin/ringkasan", tokenPengguna, 403, "DILARANG"},
		{"admin dasar dengan peran pengguna", "/api/v1/admin", tokenPengguna, 403, "DILARANG"},
		{"admin dengan peran admin, alamat tidak dikenal", "/api/v1/admin/tidak-ada", tokenAdmin, 404, "TIDAK_DITEMUKAN"},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			rec := kirim(r, http.MethodGet, tt.alamat, "", tt.token)
			if rec.Code != tt.mauStatus {
				t.Fatalf("status = %d, mau %d: %s", rec.Code, tt.mauStatus, rec.Body.String())
			}
			if tt.mauKode != "" && bacaKesalahan(t, rec).Kesalahan.Kode != tt.mauKode {
				t.Errorf("kode salah: %s", rec.Body.String())
			}
		})
	}
}

// pengguna_id untuk /saya diambil dari token, bukan dari permintaan.
func TestSayaMemakaiIDDariToken(t *testing.T) {
	l := &layananPalsu{}
	r, pembuat := routerTes(l)
	tokenA, _ := pembuat.Terbitkan(token.Identitas{PenggunaID: "id-a", Peran: token.PeranPengguna})

	req := httptest.NewRequest(http.MethodGet, "/api/v1/saya?pengguna_id=id-b", strings.NewReader(`{"pengguna_id":"id-b"}`))
	req.Header.Set("Authorization", "Bearer "+tokenA)
	req.Header.Set("X-Pengguna-Id", "id-b")
	rec := httptest.NewRecorder()
	r.ServeHTTP(rec, req)

	if rec.Code != http.StatusOK || l.sayaID != "id-a" {
		t.Fatalf("status %d, service menerima id %q, mau id-a", rec.Code, l.sayaID)
	}
	var isi map[string]any
	_ = json.Unmarshal(rec.Body.Bytes(), &isi)
	if _, ada := isi["terakhir_sinkron"]; !ada {
		t.Error("field terakhir_sinkron tidak ada (docs/05)")
	}
}

func TestBatasMasukDanDaftar(t *testing.T) {
	l := &layananPalsu{galat: service.ErrKredensialSalah}
	pembuat := token.BaruPembuat(kunciTes, 15*time.Minute, nil)
	r := Router(Dependensi{
		DB: &dbPalsu{}, Auth: l, Token: pembuat,
		PembatasMasuk: middleware.BaruPembatas(2, time.Minute, nil),
	})
	isi := `{"nomor_hp":"081234567890","kata_sandi":"salah-salah"}`
	kirim(r, http.MethodPost, "/api/v1/auth/masuk", isi, "")
	kirim(r, http.MethodPost, "/api/v1/auth/daftar", daftarSah, "")
	rec := kirim(r, http.MethodPost, "/api/v1/auth/masuk", isi, "")
	if rec.Code != http.StatusTooManyRequests {
		t.Fatalf("status = %d, mau 429", rec.Code)
	}
	if bacaKesalahan(t, rec).Kesalahan.Kode != "TERLALU_BANYAK_PERCOBAAN" {
		t.Error("kode salah")
	}
	if l.dipanggil != 2 {
		t.Errorf("layanan dipanggil %d kali, mau 2", l.dipanggil)
	}
	// Segarkan tidak ikut dibatasi pembatas masuk.
	if rec := kirim(r, http.MethodPost, "/api/v1/auth/segarkan", `{"refresh_token":"abc"}`, ""); rec.Code == http.StatusTooManyRequests {
		t.Error("segarkan ikut dibatasi")
	}
}
