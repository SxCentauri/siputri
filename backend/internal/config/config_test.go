package config

import (
	"errors"
	"strings"
	"testing"
)

// Nilai palsu yang berperan sebagai rahasia. Tidak boleh muncul di pesan galat.
const (
	urlRahasia = "postgres://siputri_app:RAHASIA-JANGAN-BOCOR@localhost:5432/siputri"
	jwtRahasia = "RAHASIA-JWT-0123456789-0123456789-abcdef"
)

// dasar mengembalikan isi lingkungan minimal yang sah, ditambah nilai lain.
func dasar(tambahan map[string]string) map[string]string {
	isi := map[string]string{"DATABASE_URL": urlRahasia, "JWT_SECRET": jwtRahasia}
	for k, v := range tambahan {
		isi[k] = v
	}
	return isi
}

// lingkungan membuat getenv palsu dari peta, agar tes tidak bergantung
// pada variabel lingkungan komputer.
func lingkungan(isi map[string]string) func(string) string {
	return func(nama string) string { return isi[nama] }
}

func TestMuat(t *testing.T) {
	tes := []struct {
		nama      string
		isi       map[string]string
		mauAlamat string
		mauGalat  bool
		galatSama error
	}{
		{
			nama:      "lengkap",
			isi:       dasar(map[string]string{"PORT": "9000"}),
			mauAlamat: ":9000",
		},
		{
			nama:      "PORT kosong memakai bawaan",
			isi:       dasar(nil),
			mauAlamat: ":" + PortBawaan,
		},
		{
			nama:      "DATABASE_URL kosong ditolak",
			isi:       map[string]string{"PORT": "9000", "JWT_SECRET": jwtRahasia},
			mauGalat:  true,
			galatSama: ErrDatabaseURLKosong,
		},
		{
			nama:      "DATABASE_URL hanya spasi ditolak",
			isi:       map[string]string{"DATABASE_URL": "   "},
			mauGalat:  true,
			galatSama: ErrDatabaseURLKosong,
		},
		{
			nama:     "PORT bukan angka ditolak",
			isi:      dasar(map[string]string{"PORT": "abc"}),
			mauGalat: true,
		},
		{
			nama:     "PORT di luar rentang ditolak",
			isi:      dasar(map[string]string{"PORT": "70000"}),
			mauGalat: true,
		},
		{
			nama:      "JWT_SECRET kosong ditolak",
			isi:       map[string]string{"DATABASE_URL": urlRahasia},
			mauGalat:  true,
			galatSama: ErrJWTSecretKosong,
		},
		{
			nama:      "JWT_SECRET pendek ditolak",
			isi:       dasar(map[string]string{"JWT_SECRET": "RAHASIA-pendek"}),
			mauGalat:  true,
			galatSama: ErrJWTSecretPendek,
		},
		{
			nama:     "UMUR_ACCESS_TOKEN tidak sah ditolak",
			isi:      dasar(map[string]string{"UMUR_ACCESS_TOKEN": "abc"}),
			mauGalat: true,
		},
		{
			nama:     "UMUR_REFRESH_TOKEN negatif ditolak",
			isi:      dasar(map[string]string{"UMUR_REFRESH_TOKEN": "-5m"}),
			mauGalat: true,
		},
	}

	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			cfg, err := Muat(lingkungan(tt.isi))

			if tt.mauGalat {
				if err == nil {
					t.Fatal("seharusnya galat, ternyata tidak")
				}
				if tt.galatSama != nil && !errors.Is(err, tt.galatSama) {
					t.Errorf("galat = %v, mau %v", err, tt.galatSama)
				}
				// Pesan galat tidak boleh memuat isi variabel.
				if strings.Contains(err.Error(), "RAHASIA") ||
					strings.Contains(err.Error(), "abc") ||
					strings.Contains(err.Error(), "70000") {
					t.Errorf("pesan galat membocorkan nilai: %q", err.Error())
				}
				return
			}
			if err != nil {
				t.Fatalf("galat tak terduga: %v", err)
			}
			if cfg.Alamat != tt.mauAlamat {
				t.Errorf("Alamat = %q, mau %q", cfg.Alamat, tt.mauAlamat)
			}
			if cfg.DatabaseURL != urlRahasia {
				t.Error("DatabaseURL tidak terbaca")
			}
			if string(cfg.JWTSecret) != jwtRahasia {
				t.Error("JWTSecret tidak terbaca")
			}
		})
	}
}

func TestMuatUmurToken(t *testing.T) {
	cfg, err := Muat(lingkungan(dasar(nil)))
	if err != nil {
		t.Fatalf("galat tak terduga: %v", err)
	}
	if cfg.UmurAccessToken != UmurAccessTokenBawaan || cfg.UmurRefreshToken != UmurRefreshTokenBawaan {
		t.Errorf("umur bawaan = %v/%v, mau 15m/720h", cfg.UmurAccessToken, cfg.UmurRefreshToken)
	}

	cfg, err = Muat(lingkungan(dasar(map[string]string{
		"UMUR_ACCESS_TOKEN": "5m", "UMUR_REFRESH_TOKEN": "48h",
	})))
	if err != nil {
		t.Fatalf("galat tak terduga: %v", err)
	}
	if cfg.UmurAccessToken.String() != "5m0s" || cfg.UmurRefreshToken.String() != "48h0m0s" {
		t.Errorf("umur = %v/%v, mau 5m/48h", cfg.UmurAccessToken, cfg.UmurRefreshToken)
	}
}

func TestMuatToleransiTerlewat(t *testing.T) {
	tes := []struct {
		nilai    string
		mau      string
		mauGalat bool
	}{
		{"", "3h0m0s", false},
		{"2h30m", "2h30m0s", false},
		{"24h", "24h0m0s", false},
		{"25h", "", true},
		{"0s", "", true},
		{"-1h", "", true},
		{"abc", "", true},
	}
	for _, tt := range tes {
		cfg, err := Muat(lingkungan(dasar(map[string]string{"TOLERANSI_TERLEWAT": tt.nilai})))
		if tt.mauGalat {
			if err == nil {
				t.Errorf("%q: seharusnya galat", tt.nilai)
			} else if strings.Contains(err.Error(), "abc") {
				t.Errorf("%q: pesan galat membocorkan nilai", tt.nilai)
			}
			continue
		}
		if err != nil || cfg.ToleransiTerlewat.String() != tt.mau {
			t.Errorf("%q: toleransi = %v (%v), mau %s", tt.nilai, cfg.ToleransiTerlewat, err, tt.mau)
		}
	}
}

func TestMuatCORSAllowedOrigin(t *testing.T) {
	tes := []struct {
		nilai    string
		mau      string
		mauGalat bool
	}{
		{"", "", false},
		{"   ", "", false},
		{"http://192.0.2.5:5500", "http://192.0.2.5:5500", false},
		{"https://admin.contoh.test", "https://admin.contoh.test", false},
		{" http://localhost:5500 ", "http://localhost:5500", false},
		{"HTTP://LocalHost:5500", "http://localhost:5500", false},
		{"*", "", true},
		{"http://*.contoh.test", "", true},
		{"http://192.0.2.5:5500/", "", true},
		{"http://192.0.2.5:5500/admin", "", true},
		{"http://192.0.2.5:5500?a=1", "", true},
		{"http://192.0.2.5:5500#x", "", true},
		{"http://a@192.0.2.5:5500", "", true},
		{"ftp://192.0.2.5", "", true},
		{"192.0.2.5:5500", "", true},
		{"http://a.test,http://b.test", "", true},
		{"null", "", true},
	}
	for _, tt := range tes {
		cfg, err := Muat(lingkungan(dasar(map[string]string{"CORS_ALLOWED_ORIGIN": tt.nilai})))
		if tt.mauGalat {
			if !errors.Is(err, ErrOriginTidakSah) {
				t.Errorf("%q: galat = %v, mau ErrOriginTidakSah", tt.nilai, err)
			}
			continue
		}
		if err != nil || cfg.CORSAsal != tt.mau {
			t.Errorf("%q: CORSAsal = %q (%v), mau %q", tt.nilai, cfg.CORSAsal, err, tt.mau)
		}
	}
}
