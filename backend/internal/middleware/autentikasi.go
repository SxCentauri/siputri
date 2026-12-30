package middleware

// Autentikasi access token dan pemeriksaan peran (docs/07).

import (
	"context"
	"net/http"
	"strings"

	"siputri/internal/balasan"
	"siputri/internal/token"
)

// PemeriksaToken adalah bagian token.Pembuat yang dibutuhkan middleware.
type PemeriksaToken interface {
	Periksa(teks string) (token.Identitas, error)
}

// kunciIdentitas adalah kunci context. Tipe tersendiri mencegah paket lain
// menimpa nilai ini secara tidak sengaja.
type kunciIdentitas struct{}

// IdentitasDari mengambil identitas pemilik token dari context. Handler
// WAJIB memakai ini untuk pengguna_id, bukan isi permintaan.
func IdentitasDari(ctx context.Context) (token.Identitas, bool) {
	id, ok := ctx.Value(kunciIdentitas{}).(token.Identitas)
	return id, ok
}

// DenganIdentitas menaruh identitas ke context. Dipakai Autentikasi dan tes.
func DenganIdentitas(ctx context.Context, id token.Identitas) context.Context {
	return context.WithValue(ctx, kunciIdentitas{}, id)
}

// Autentikasi menolak permintaan tanpa access token yang sah (401), lalu
// menaruh pengguna_id dan peran ke context.
//
// Database tidak diperiksa di sini: akun yang dinonaktifkan masih bisa
// memakai access token-nya sampai kedaluwarsa (paling lama 15 menit),
// tetapi tidak bisa menyegarkannya.
func Autentikasi(pemeriksa PemeriksaToken) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			teks, ok := ambilBearer(r.Header.Get("Authorization"))
			if !ok {
				tolakTanpaToken(w)
				return
			}
			id, err := pemeriksa.Periksa(teks)
			if err != nil {
				tolakTanpaToken(w)
				return
			}
			next.ServeHTTP(w, r.WithContext(DenganIdentitas(r.Context(), id)))
		})
	}
}

// WajibPeran hanya meneruskan permintaan dari peran yang diberikan; peran
// lain dibalas 403. Dipasang SETELAH Autentikasi.
func WajibPeran(peran string) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			id, ok := IdentitasDari(r.Context())
			if !ok {
				// Salah pasang urutan middleware; anggap belum masuk.
				tolakTanpaToken(w)
				return
			}
			if id.Peran != peran {
				balasan.Gagal(w, http.StatusForbidden, balasan.KodeDilarang, balasan.PesanDilarang)
				return
			}
			next.ServeHTTP(w, r)
		})
	}
}

// ambilBearer membaca token dari header "Authorization: Bearer <token>".
func ambilBearer(header string) (string, bool) {
	awalan, teks, ada := strings.Cut(strings.TrimSpace(header), " ")
	if !ada || !strings.EqualFold(awalan, "Bearer") {
		return "", false
	}
	teks = strings.TrimSpace(teks)
	return teks, teks != ""
}

func tolakTanpaToken(w http.ResponseWriter) {
	// Header ini memberi tahu klien bahwa endpoint butuh token Bearer.
	w.Header().Set("WWW-Authenticate", `Bearer realm="siputri"`)
	balasan.Gagal(w, http.StatusUnauthorized,
		balasan.KodeTidakTerautentikasi, balasan.PesanTidakTerautentikasi)
}
