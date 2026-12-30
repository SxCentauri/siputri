package token

import (
	"encoding/base64"
	"errors"
	"strings"
	"testing"
	"time"

	"github.com/golang-jwt/jwt/v5"
)

// Kunci palsu khusus tes (bukan kunci asli).
var (
	kunciTes  = []byte("kunci-tes-0123456789-0123456789-xyz")
	kunciLain = []byte("kunci-lain-0123456789-0123456789-xyz")
	idTes     = Identitas{PenggunaID: "00000000-0000-4000-8000-00000000000a", Peran: PeranPengguna}
)

// jam membuat fungsi waktu yang bisa dimajukan di tes.
func jam(awal time.Time) (func() time.Time, func(time.Duration)) {
	kini := awal
	return func() time.Time { return kini }, func(d time.Duration) { kini = kini.Add(d) }
}

func TestTerbitkanLaluPeriksa(t *testing.T) {
	sekarang, _ := jam(time.Date(2026, 12, 4, 7, 0, 0, 0, time.UTC))
	p := BaruPembuat(kunciTes, 15*time.Minute, sekarang)

	teks, err := p.Terbitkan(idTes)
	if err != nil {
		t.Fatal(err)
	}
	got, err := p.Periksa(teks)
	if err != nil {
		t.Fatalf("token sah ditolak: %v", err)
	}
	if got != idTes {
		t.Errorf("identitas = %+v, mau %+v", got, idTes)
	}
}

func TestPeriksaMenolak(t *testing.T) {
	sekarang, majukan := jam(time.Date(2026, 12, 4, 7, 0, 0, 0, time.UTC))
	p := BaruPembuat(kunciTes, 15*time.Minute, sekarang)
	sah, err := p.Terbitkan(idTes)
	if err != nil {
		t.Fatal(err)
	}

	// Token dengan tanda tangan kunci lain.
	lain, _ := BaruPembuat(kunciLain, 15*time.Minute, sekarang).Terbitkan(idTes)

	// Token "alg: none" tanpa tanda tangan.
	tanpaTandaTangan, err := jwt.NewWithClaims(jwt.SigningMethodNone, klaimTes(sekarang(), PeranPengguna)).
		SignedString(jwt.UnsafeAllowNoneSignatureType)
	if err != nil {
		t.Fatal(err)
	}

	// Token HS512 dengan kunci yang benar: algoritma tetap tidak diizinkan.
	hs512, err := jwt.NewWithClaims(jwt.SigningMethodHS512, klaimTes(sekarang(), PeranPengguna)).SignedString(kunciTes)
	if err != nil {
		t.Fatal(err)
	}

	// Token dengan peran yang tidak dikenal, ditandatangani kunci benar.
	peranAneh, _ := jwt.NewWithClaims(jwt.SigningMethodHS256, klaimTes(sekarang(), "superadmin")).SignedString(kunciTes)

	// Token tanpa exp.
	tanpaExp := klaimTes(sekarang(), PeranPengguna)
	tanpaExp.ExpiresAt = nil
	tanpaKedaluwarsa, _ := jwt.NewWithClaims(jwt.SigningMethodHS256, tanpaExp).SignedString(kunciTes)

	// Isi diubah (peran dinaikkan) tanpa menandatangani ulang.
	bagian := strings.Split(sah, ".")
	isiPalsu := base64.RawURLEncoding.EncodeToString([]byte(
		`{"pengguna_id":"` + idTes.PenggunaID + `","peran":"admin","iss":"siputri","exp":9999999999}`))
	diubah := bagian[0] + "." + isiPalsu + "." + bagian[2]

	tes := map[string]string{
		"kosong":                        "",
		"bukan JWT":                     "bukan-token",
		"tanda tangan salah":            lain,
		"alg none":                      tanpaTandaTangan,
		"algoritma HS512":               hs512,
		"peran tidak dikenal":           peranAneh,
		"tanpa exp":                     tanpaKedaluwarsa,
		"isi diubah tanpa tanda tangan": diubah,
	}
	for nama, teks := range tes {
		t.Run(nama, func(t *testing.T) {
			if _, err := p.Periksa(teks); !errors.Is(err, ErrTokenTidakSah) {
				t.Errorf("galat = %v, mau ErrTokenTidakSah", err)
			}
		})
	}

	t.Run("kedaluwarsa", func(t *testing.T) {
		majukan(15*time.Minute + time.Second)
		if _, err := p.Periksa(sah); !errors.Is(err, ErrTokenTidakSah) {
			t.Errorf("token kedaluwarsa diterima: %v", err)
		}
	})
}

func klaimTes(kini time.Time, peran string) klaim {
	return klaim{
		PenggunaID: idTes.PenggunaID,
		Peran:      peran,
		RegisteredClaims: jwt.RegisteredClaims{
			Issuer:    Penerbit,
			IssuedAt:  jwt.NewNumericDate(kini),
			ExpiresAt: jwt.NewNumericDate(kini.Add(time.Hour)),
		},
	}
}

func TestBuatRefreshToken(t *testing.T) {
	asli, hash, err := BuatRefreshToken()
	if err != nil {
		t.Fatal(err)
	}
	if len(asli) != 43 { // 32 byte dalam base64url tanpa padding
		t.Errorf("panjang token = %d, mau 43", len(asli))
	}
	if hash != HashRefreshToken(asli) || len(hash) != 64 {
		t.Errorf("hash tidak cocok atau panjangnya salah")
	}
	if strings.Contains(hash, asli) {
		t.Error("hash memuat token asli")
	}
	asli2, _, _ := BuatRefreshToken()
	if asli == asli2 {
		t.Error("dua token acak sama")
	}
}
