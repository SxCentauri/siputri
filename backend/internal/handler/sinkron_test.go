package handler

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"strings"
	"testing"
	"time"

	"siputri/internal/repository"
	"siputri/internal/service"
	"siputri/internal/token"
)

// sinkronPalsu meniru service.Sinkron dan mencatat permintaan yang diterima.
type sinkronPalsu struct {
	galat     error
	pengguna  string
	diterima  service.PermintaanSinkron
	dipanggil int
}

func (s *sinkronPalsu) Sinkron(_ context.Context, penggunaID string, p service.PermintaanSinkron) (service.HasilSinkron, error) {
	s.dipanggil++
	s.pengguna, s.diterima = penggunaID, p
	return service.HasilSinkron{WaktuServer: time.Date(2026, 12, 5, 3, 0, 0, 123456000, time.UTC)}, s.galat
}

func routerSinkronTes(s *sinkronPalsu) (http.Handler, *token.Pembuat) {
	pembuat := token.BaruPembuat(kunciTes, 15*time.Minute, nil)
	return Router(Dependensi{DB: &dbPalsu{}, Auth: &layananPalsu{}, Sinkron: s, Token: pembuat}), pembuat
}

func tokenUntuk(t *testing.T, p *token.Pembuat, id, peran string) string {
	t.Helper()
	teks, err := p.Terbitkan(token.Identitas{PenggunaID: id, Peran: peran})
	if err != nil {
		t.Fatal(err)
	}
	return teks
}

const alamatSinkron = "/api/v1/sinkron"

func TestSinkronHandlerBerhasil(t *testing.T) {
	s := &sinkronPalsu{}
	r, pembuat := routerSinkronTes(s)
	tok := tokenUntuk(t, pembuat, "id-dari-token", token.PeranPengguna)

	// pengguna_id di isi permintaan harus diabaikan.
	isi := `{"pengguna_id":"id-palsu","sejak":"2026-12-04T00:00:00Z",
		"jadwal":[{"id":"x","pengguna_id":"id-palsu","jam":"20:00","hari_minggu":3}],
		"log_minum":[{"id":"y","jumlah_tunda":2}]}`
	rec := kirim(r, http.MethodPost, alamatSinkron, isi, tok)
	if rec.Code != http.StatusOK {
		t.Fatalf("status = %d: %s", rec.Code, rec.Body.String())
	}
	if s.pengguna != "id-dari-token" {
		t.Errorf("pengguna_id = %q, mau dari token", s.pengguna)
	}
	if s.diterima.Sejak == nil || len(s.diterima.Jadwal) != 1 || s.diterima.LogMinum[0].JumlahTunda != 2 {
		t.Errorf("permintaan diteruskan = %+v", s.diterima)
	}
	if h := s.diterima.Jadwal[0].HariMinggu; h == nil || *h != 3 {
		t.Errorf("hari_minggu diteruskan = %v", h)
	}

	var b map[string]json.RawMessage
	if err := json.Unmarshal(rec.Body.Bytes(), &b); err != nil {
		t.Fatal(err)
	}
	for _, kunci := range []string{"jadwal", "log_minum", "ditolak"} {
		if string(b[kunci]) != "[]" {
			t.Errorf("%s = %s, mau []", kunci, b[kunci])
		}
	}
	if string(b["waktu_server"]) != `"2026-12-05T03:00:00.123456Z"` {
		t.Errorf("waktu_server = %s", b["waktu_server"])
	}
}

func TestSinkronHandlerTanpaSejak(t *testing.T) {
	for _, isi := range []string{`{}`, `{"sejak":null}`, `{"sejak":""}`} {
		s := &sinkronPalsu{}
		r, pembuat := routerSinkronTes(s)
		rec := kirim(r, http.MethodPost, alamatSinkron, isi, tokenUntuk(t, pembuat, "a", token.PeranPengguna))
		if rec.Code != http.StatusOK || s.diterima.Sejak != nil {
			t.Errorf("%s: status %d, sejak %v", isi, rec.Code, s.diterima.Sejak)
		}
	}
}

func TestSinkronHandlerDitolak(t *testing.T) {
	banyak := func(kunci string, n int) string {
		item := make([]string, n)
		for i := range item {
			item[i] = `{}`
		}
		return fmt.Sprintf(`{%q:[%s]}`, kunci, strings.Join(item, ","))
	}
	tes := []struct {
		nama       string
		isi        string
		peran      string
		tanpaToken bool
		galat      error
		mauStatus  int
		mauKode    string
		mauRincian string
	}{
		{"tanpa token", `{}`, "", true, nil, 401, "TIDAK_TERAUTENTIKASI", ""},
		{"peran admin", `{}`, token.PeranAdmin, false, nil, 403, "DILARANG", ""},
		{"jadwal melebihi batas", banyak("jadwal", service.BatasItemSinkron+1), token.PeranPengguna, false, nil, 400, "VALIDASI_GAGAL", "jadwal"},
		{"log melebihi batas", banyak("log_minum", service.BatasItemSinkron+1), token.PeranPengguna, false, nil, 400, "VALIDASI_GAGAL", "log_minum"},
		{"sejak tidak sah", `{"sejak":"kemarin"}`, token.PeranPengguna, false, nil, 400, "VALIDASI_GAGAL", "sejak"},
		{"isi terlalu besar", `{"jadwal":[{"id":"` + strings.Repeat("a", ukuranBodySinkronMaks) + `"}]}`, token.PeranPengguna, false, nil, 400, "VALIDASI_GAGAL", ""},
		{"JSON rusak", `{"jadwal":`, token.PeranPengguna, false, nil, 400, "VALIDASI_GAGAL", ""},
		{"jumlah_tunda bukan angka", `{"log_minum":[{"jumlah_tunda":"dua"}]}`, token.PeranPengguna, false, nil, 400, "VALIDASI_GAGAL", ""},
		{"akun sudah tidak ada", `{}`, token.PeranPengguna, false, service.ErrPenggunaTidakAda, 401, "TIDAK_TERAUTENTIKASI", ""},
		{"galat database", `{}`, token.PeranPengguna, false, errors.New("PostgreSQL menolak (SQLSTATE 08006)"), 500, "KESALAHAN_SERVER", ""},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			s := &sinkronPalsu{galat: tt.galat}
			r, pembuat := routerSinkronTes(s)
			tok := ""
			if !tt.tanpaToken {
				tok = tokenUntuk(t, pembuat, "a", tt.peran)
			}
			rec := kirim(r, http.MethodPost, alamatSinkron, tt.isi, tok)
			if rec.Code != tt.mauStatus {
				t.Fatalf("status = %d, mau %d: %.200s", rec.Code, tt.mauStatus, rec.Body.String())
			}
			k := bacaKesalahan(t, rec)
			if k.Kesalahan.Kode != tt.mauKode {
				t.Errorf("kode = %q, mau %q", k.Kesalahan.Kode, tt.mauKode)
			}
			if tt.mauRincian != "" && k.Kesalahan.Rincian[tt.mauRincian] == "" {
				t.Errorf("rincian %q kosong: %v", tt.mauRincian, k.Kesalahan.Rincian)
			}
			if tt.galat == nil && s.dipanggil != 0 {
				t.Error("service tetap dipanggil")
			}
			if strings.Contains(rec.Body.String(), "SQLSTATE") {
				t.Error("balasan membocorkan galat database")
			}
		})
	}
}

// hari_minggu ikut di balasan, kosong ditulis null.
func TestJadwalJSONHariMinggu(t *testing.T) {
	rabu := 3
	for _, tt := range []struct {
		hari *int
		mau  string
	}{{&rabu, `"hari_minggu":3`}, {nil, `"hari_minggu":null`}} {
		isi, err := json.Marshal(jadwalJSONDari(repository.Jadwal{ID: "x", HariMinggu: tt.hari}))
		if err != nil {
			t.Fatal(err)
		}
		if !strings.Contains(string(isi), tt.mau) {
			t.Errorf("JSON = %s, mau berisi %s", isi, tt.mau)
		}
	}
}
