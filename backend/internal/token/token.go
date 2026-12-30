// Package token membuat dan memeriksa token masuk.
//
// Access token: JWT HS256 berumur pendek berisi pengguna_id dan peran.
// Refresh token: 32 byte acak dari generator kriptografis. Server hanya
// menyimpan hash SHA-256-nya, sehingga isi tabel refresh_token tidak bisa
// dipakai untuk masuk bila database bocor.
package token

import (
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"fmt"
	"time"

	"github.com/golang-jwt/jwt/v5"
)

// Penerbit dipakai sebagai klaim "iss", agar token dari sistem lain yang
// kebetulan memakai kunci sama tetap ditolak.
const Penerbit = "siputri"

// Peran yang dikenal (docs/04, kolom pengguna.peran).
const (
	PeranPengguna = "pengguna"
	PeranAdmin    = "admin"
)

// ErrTokenTidakSah dikembalikan untuk semua alasan token ditolak
// (rusak, tanda tangan salah, algoritma lain, kedaluwarsa). Alasan rinci
// tidak dibedakan karena klien cukup tahu harus masuk atau menyegarkan lagi.
var ErrTokenTidakSah = errors.New("token tidak sah")

// Identitas adalah isi access token yang dipakai server.
type Identitas struct {
	PenggunaID string
	Peran      string
}

// klaim adalah isi JWT. Nama field JSON memakai snake_case Indonesia.
type klaim struct {
	PenggunaID string `json:"pengguna_id"`
	Peran      string `json:"peran"`
	jwt.RegisteredClaims
}

// Pembuat menerbitkan dan memeriksa access token.
type Pembuat struct {
	rahasia  []byte
	umur     time.Duration
	sekarang func() time.Time
}

// BaruPembuat membuat Pembuat. sekarang boleh nil (memakai time.Now);
// tes memberikan jam palsu untuk menguji kedaluwarsa.
func BaruPembuat(rahasia []byte, umur time.Duration, sekarang func() time.Time) *Pembuat {
	if sekarang == nil {
		sekarang = time.Now
	}
	return &Pembuat{rahasia: rahasia, umur: umur, sekarang: sekarang}
}

// Terbitkan membuat access token untuk satu pengguna.
func (p *Pembuat) Terbitkan(id Identitas) (string, error) {
	kini := p.sekarang()
	isi := klaim{
		PenggunaID: id.PenggunaID,
		Peran:      id.Peran,
		RegisteredClaims: jwt.RegisteredClaims{
			Issuer:    Penerbit,
			IssuedAt:  jwt.NewNumericDate(kini),
			ExpiresAt: jwt.NewNumericDate(kini.Add(p.umur)),
		},
	}
	teks, err := jwt.NewWithClaims(jwt.SigningMethodHS256, isi).SignedString(p.rahasia)
	if err != nil {
		return "", fmt.Errorf("menandatangani access token: %w", err)
	}
	return teks, nil
}

// Periksa memvalidasi access token dan mengembalikan identitasnya.
//
// Hanya HS256 yang diterima (WithValidMethods), sehingga token "alg: none"
// atau algoritma lain ditolak sebelum tanda tangan diperiksa. Klaim exp wajib.
func (p *Pembuat) Periksa(teks string) (Identitas, error) {
	isi := &klaim{}
	_, err := jwt.ParseWithClaims(teks, isi,
		func(*jwt.Token) (any, error) { return p.rahasia, nil },
		jwt.WithValidMethods([]string{jwt.SigningMethodHS256.Alg()}),
		jwt.WithExpirationRequired(),
		jwt.WithIssuer(Penerbit),
		jwt.WithTimeFunc(p.sekarang),
	)
	if err != nil {
		return Identitas{}, ErrTokenTidakSah
	}
	if isi.PenggunaID == "" || !PeranSah(isi.Peran) {
		return Identitas{}, ErrTokenTidakSah
	}
	return Identitas{PenggunaID: isi.PenggunaID, Peran: isi.Peran}, nil
}

// PeranSah memeriksa bahwa peran termasuk yang dikenal.
func PeranSah(peran string) bool {
	return peran == PeranPengguna || peran == PeranAdmin
}

// panjangRefreshToken: 32 byte = 256 bit acak, mustahil ditebak.
const panjangRefreshToken = 32

// BuatRefreshToken membuat refresh token acak beserta hash-nya. Token asli
// hanya dikirim ke klien; yang disimpan di database adalah hash.
func BuatRefreshToken() (asli, hash string, err error) {
	b := make([]byte, panjangRefreshToken)
	if _, err := rand.Read(b); err != nil {
		return "", "", fmt.Errorf("membuat refresh token: %w", err)
	}
	asli = base64.RawURLEncoding.EncodeToString(b)
	return asli, HashRefreshToken(asli), nil
}

// HashRefreshToken menghitung hash SHA-256 (heksadesimal) dari refresh token.
//
// SHA-256 dipakai, bukan bcrypt, karena server perlu MENCARI token lewat
// hash-nya, dan token sudah acak 256 bit sehingga tidak perlu diperlambat
// seperti kata sandi buatan manusia.
func HashRefreshToken(asli string) string {
	h := sha256.Sum256([]byte(asli))
	return hex.EncodeToString(h[:])
}
