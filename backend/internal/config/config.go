// Package config membaca pengaturan server dari variabel lingkungan.
//
// Nilai rahasia (DATABASE_URL yang memuat kata sandi, JWT_SECRET) tidak
// pernah dimasukkan ke pesan galat, supaya tidak ikut tercetak di log.
package config

import (
	"errors"
	"fmt"
	"net/url"
	"strconv"
	"strings"
	"time"
)

// Nilai bawaan bila variabel tidak diisi.
const (
	PortBawaan             = "8080"
	UmurAccessTokenBawaan  = 15 * time.Minute    // docs/05
	UmurRefreshTokenBawaan = 30 * 24 * time.Hour // docs/05
	// ToleransiTerlewatBawaan sama dengan service.ToleransiBawaan.
	// Ditulis ulang di sini agar paket config tidak bergantung pada service.
	ToleransiTerlewatBawaan = 3 * time.Hour
	ToleransiTerlewatMaks   = 24 * time.Hour
	// PanjangMinimalJWTSecret: kunci HS256 sebaiknya minimal 32 byte (256 bit).
	PanjangMinimalJWTSecret = 32
)

// Config berisi pengaturan yang dibutuhkan server saat ini.
type Config struct {
	// DatabaseURL adalah alamat koneksi PostgreSQL. Rahasia: jangan dicetak.
	DatabaseURL string
	// Alamat untuk http.Server, misalnya ":8080".
	Alamat string
	// JWTSecret adalah kunci penanda tangan access token. Rahasia: jangan dicetak.
	JWTSecret []byte
	// UmurAccessToken dan UmurRefreshToken adalah masa berlaku token.
	UmurAccessToken  time.Duration
	UmurRefreshToken time.Duration
	// ToleransiTerlewat: batas terlambat sebelum kejadian dianggap
	// terlewat. Dari TOLERANSI_TERLEWAT, bawaan 3 jam.
	ToleransiTerlewat time.Duration
	// CORSAsal adalah satu origin yang boleh memanggil API dari peramban,
	// misalnya "http://192.0.2.5:5500" untuk uji lokal website admin.
	// Kosong berarti CORS mati (produksi memakai satu domain).
	CORSAsal string
}

// Galat konfigurasi yang bisa diperiksa di tes.
var (
	ErrDatabaseURLKosong = errors.New("DATABASE_URL belum diisi; isi di backend/.env atau variabel lingkungan")
	ErrJWTSecretKosong   = errors.New("JWT_SECRET belum diisi; isi di backend/.env atau variabel lingkungan")
	ErrJWTSecretPendek   = fmt.Errorf("JWT_SECRET terlalu pendek; minimal %d karakter", PanjangMinimalJWTSecret)
)

// Muat membaca pengaturan lewat fungsi getenv. Di program utama yang
// diberikan adalah os.Getenv; di tes diberikan fungsi palsu, sehingga tes
// tidak bergantung pada lingkungan komputer.
func Muat(getenv func(string) string) (Config, error) {
	databaseURL := strings.TrimSpace(getenv("DATABASE_URL"))
	if databaseURL == "" {
		return Config{}, ErrDatabaseURLKosong
	}

	port, err := bacaPort(getenv("PORT"))
	if err != nil {
		return Config{}, err
	}

	rahasia, err := bacaJWTSecret(getenv("JWT_SECRET"))
	if err != nil {
		return Config{}, err
	}

	umurAccess, err := bacaDurasi("UMUR_ACCESS_TOKEN", getenv("UMUR_ACCESS_TOKEN"), UmurAccessTokenBawaan)
	if err != nil {
		return Config{}, err
	}
	umurRefresh, err := bacaDurasi("UMUR_REFRESH_TOKEN", getenv("UMUR_REFRESH_TOKEN"), UmurRefreshTokenBawaan)
	if err != nil {
		return Config{}, err
	}

	toleransi, err := bacaDurasi("TOLERANSI_TERLEWAT", getenv("TOLERANSI_TERLEWAT"), ToleransiTerlewatBawaan)
	if err != nil {
		return Config{}, err
	}
	if toleransi > ToleransiTerlewatMaks {
		return Config{}, fmt.Errorf("TOLERANSI_TERLEWAT paling lama 24h")
	}

	corsAsal, err := bacaOrigin(getenv("CORS_ALLOWED_ORIGIN"))
	if err != nil {
		return Config{}, err
	}

	return Config{
		CORSAsal:          corsAsal,
		ToleransiTerlewat: toleransi,
		DatabaseURL:       databaseURL,
		Alamat:            ":" + port,
		JWTSecret:         rahasia,
		UmurAccessToken:   umurAccess,
		UmurRefreshToken:  umurRefresh,
	}, nil
}

// bacaPort memeriksa bahwa PORT berupa angka 1 sampai 65535.
func bacaPort(nilai string) (string, error) {
	nilai = strings.TrimSpace(nilai)
	if nilai == "" {
		return PortBawaan, nil
	}
	angka, err := strconv.Atoi(nilai)
	if err != nil || angka < 1 || angka > 65535 {
		// Nilai PORT bukan rahasia, tetapi tetap tidak dicetak agar
		// aturannya sederhana: pesan galat konfigurasi tanpa isi variabel.
		return "", fmt.Errorf("PORT harus berupa angka 1 sampai 65535")
	}
	return strconv.Itoa(angka), nil
}

// bacaJWTSecret menolak kunci kosong atau terlalu pendek, karena kunci
// pendek bisa ditebak dan siapa pun bisa membuat token palsu.
func bacaJWTSecret(nilai string) ([]byte, error) {
	nilai = strings.TrimSpace(nilai)
	if nilai == "" {
		return nil, ErrJWTSecretKosong
	}
	if len(nilai) < PanjangMinimalJWTSecret {
		return nil, ErrJWTSecretPendek
	}
	return []byte(nilai), nil
}

// ErrOriginTidakSah dipakai bila CORS_ALLOWED_ORIGIN bukan satu origin.
var ErrOriginTidakSah = errors.New("CORS_ALLOWED_ORIGIN harus satu origin lengkap, misalnya http://192.0.2.5:5500 (tanpa garis miring di akhir, tanpa *)")

// bacaOrigin menerima kosong (CORS mati) atau tepat satu origin:
// skema http atau https, host, dan port opsional, tanpa jalur, query,
// atau tanda bintang. Origin dari peramban selalu berbentuk ini, jadi
// nilai lain tidak akan pernah cocok dan lebih baik ditolak saat server
// dinyalakan.
func bacaOrigin(nilai string) (string, error) {
	nilai = strings.TrimSpace(nilai)
	if nilai == "" {
		return "", nil
	}
	u, err := url.Parse(nilai)
	if err != nil || (u.Scheme != "http" && u.Scheme != "https") || u.Host == "" ||
		u.Path != "" || u.RawQuery != "" || u.Fragment != "" || u.User != nil ||
		u.Opaque != "" || strings.Contains(nilai, "*") || strings.HasSuffix(nilai, "?") {
		return "", ErrOriginTidakSah
	}
	// Peramban mengirim skema dan host dalam huruf kecil.
	return u.Scheme + "://" + strings.ToLower(u.Host), nil
}

// bacaDurasi membaca durasi format Go, misalnya "15m" atau "720h"
// (30 hari; format Go tidak mengenal satuan hari).
func bacaDurasi(nama, nilai string, bawaan time.Duration) (time.Duration, error) {
	nilai = strings.TrimSpace(nilai)
	if nilai == "" {
		return bawaan, nil
	}
	d, err := time.ParseDuration(nilai)
	if err != nil || d <= 0 {
		return 0, fmt.Errorf("%s harus berupa durasi positif, misalnya 15m atau 720h", nama)
	}
	return d, nil
}
