package middleware

import "net/http"

// Nilai header CORS. Hanya yang dipakai website admin: GET dan POST,
// header Authorization (Bearer) dan Content-Type (JSON). Tanpa cookie,
// jadi Access-Control-Allow-Credentials tidak dipasang.
const (
	corsMetode        = "GET, POST"
	corsHeader        = "Authorization, Content-Type"
	corsHeaderTerbuka = "Retry-After" // agar website bisa membaca jeda dari balasan 429
	corsUmurPreflight = "600"         // detik; peramban boleh menyimpan hasil preflight 10 menit
)

// CORS mengizinkan satu origin persis memanggil API dari peramban.
//
// Bila asal kosong, middleware ini tidak melakukan apa pun: produksi memakai
// satu domain lewat Caddy, sehingga tidak butuh CORS. Origin lain tidak
// mendapat header apa pun dan peramban akan menolak balasannya. Pemeriksaan
// token dan peran tetap berjalan seperti biasa; CORS bukan pengganti hak
// akses.
func CORS(asal string) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		if asal == "" {
			return next
		}
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			// Balasan berbeda per Origin, jadi cache perantara harus
			// membedakannya.
			w.Header().Add("Vary", "Origin")

			if r.Header.Get("Origin") != asal {
				next.ServeHTTP(w, r)
				return
			}

			h := w.Header()
			h.Set("Access-Control-Allow-Origin", asal)
			h.Set("Access-Control-Expose-Headers", corsHeaderTerbuka)

			if adalahPreflight(r) {
				h.Set("Access-Control-Allow-Methods", corsMetode)
				h.Set("Access-Control-Allow-Headers", corsHeader)
				h.Set("Access-Control-Max-Age", corsUmurPreflight)
				w.WriteHeader(http.StatusNoContent)
				return
			}
			next.ServeHTTP(w, r)
		})
	}
}

// adalahPreflight: permintaan OPTIONS yang dikirim peramban sebelum
// permintaan sebenarnya selalu membawa Access-Control-Request-Method.
func adalahPreflight(r *http.Request) bool {
	return r.Method == http.MethodOptions && r.Header.Get("Access-Control-Request-Method") != ""
}
