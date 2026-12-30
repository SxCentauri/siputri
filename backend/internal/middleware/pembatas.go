package middleware

// Pembatas jumlah permintaan sederhana di memori (docs/05 "Batas
// permintaan"). Ditulis sendiri tanpa pustaka karena aturannya cukup
// "paling banyak N permintaan per jendela waktu per kunci".

import (
	"net"
	"net/http"
	"strconv"
	"sync"
	"time"

	"siputri/internal/balasan"
)

// hitungan mencatat jumlah permintaan satu kunci dalam jendela yang berjalan.
type hitungan struct {
	mulai  time.Time
	jumlah int
}

// Pembatas menghitung permintaan per kunci (alamat IP atau pengguna_id)
// dengan jendela tetap: hitungan kembali nol setiap jendela berganti.
//
// Data hanya di memori satu proses. Saat server dihidupkan ulang hitungan
// hilang; itu dapat diterima untuk skala penelitian ini.
type Pembatas struct {
	batas    int
	jendela  time.Duration
	sekarang func() time.Time

	mu           sync.Mutex
	catatan      map[string]*hitungan
	terakhirSapu time.Time
}

// BaruPembatas membuat pembatas, misalnya 10 permintaan per menit.
// sekarang boleh nil (memakai time.Now).
func BaruPembatas(batas int, jendela time.Duration, sekarang func() time.Time) *Pembatas {
	if sekarang == nil {
		sekarang = time.Now
	}
	return &Pembatas{
		batas: batas, jendela: jendela, sekarang: sekarang,
		catatan: make(map[string]*hitungan),
	}
}

// Izinkan mencatat satu permintaan untuk kunci. Bila batas terlampaui,
// mengembalikan false dan lama menunggu sampai jendela berganti.
func (p *Pembatas) Izinkan(kunci string) (bool, time.Duration) {
	p.mu.Lock()
	defer p.mu.Unlock()

	kini := p.sekarang()
	p.sapu(kini)

	h, ada := p.catatan[kunci]
	if !ada || kini.Sub(h.mulai) >= p.jendela {
		p.catatan[kunci] = &hitungan{mulai: kini, jumlah: 1}
		return true, 0
	}
	if h.jumlah >= p.batas {
		return false, h.mulai.Add(p.jendela).Sub(kini)
	}
	h.jumlah++
	return true, 0
}

// sapu membuang catatan yang jendelanya sudah lewat, paling sering sekali
// per jendela, agar peta tidak terus membesar.
func (p *Pembatas) sapu(kini time.Time) {
	if kini.Sub(p.terakhirSapu) < p.jendela {
		return
	}
	for kunci, h := range p.catatan {
		if kini.Sub(h.mulai) >= p.jendela {
			delete(p.catatan, kunci)
		}
	}
	p.terakhirSapu = kini
}

// BatasiPerIP membatasi permintaan per alamat IP pengirim.
//
// Alamat diambil dari koneksi (RemoteAddr), bukan dari header
// X-Forwarded-For yang bisa dipalsukan klien. Bila nanti API berada di
// belakang reverse proxy, semua permintaan tampak dari satu IP; aturan ini
// perlu ditinjau saat deploy (docs/09).
func BatasiPerIP(p *Pembatas) func(http.Handler) http.Handler {
	return batasi(p, func(r *http.Request) string {
		host, _, err := net.SplitHostPort(r.RemoteAddr)
		if err != nil {
			return r.RemoteAddr
		}
		return host
	})
}

// BatasiPerPengguna membatasi permintaan per pengguna_id. Dipasang SETELAH
// Autentikasi.
func BatasiPerPengguna(p *Pembatas) func(http.Handler) http.Handler {
	return batasi(p, func(r *http.Request) string {
		id, _ := IdentitasDari(r.Context())
		return id.PenggunaID
	})
}

func batasi(p *Pembatas, kunciDari func(*http.Request) string) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			boleh, tunggu := p.Izinkan(kunciDari(r))
			if !boleh {
				detik := int(tunggu.Seconds() + 0.999) // bulatkan ke atas
				if detik < 1 {
					detik = 1
				}
				w.Header().Set("Retry-After", strconv.Itoa(detik))
				balasan.Gagal(w, http.StatusTooManyRequests,
					balasan.KodeTerlaluBanyak, balasan.PesanTerlaluBanyak)
				return
			}
			next.ServeHTTP(w, r)
		})
	}
}
