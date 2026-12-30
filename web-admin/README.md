# Website admin SIPUTRI

HTML, CSS, dan JavaScript biasa (ES modules), tanpa pustaka dan tanpa langkah build. Huruf Bricolage Grotesque dan Figtree ada di `fonts/` beserta lisensi OFL-nya.

## Isi folder

| Berkas | Isi |
|---|---|
| `index.html` | Satu-satunya halaman. Memasang Content-Security-Policy dan memuat `js/app.js` |
| `css/gaya.css` | Token warna, huruf lokal, dan gaya (mobile-first) |
| `js/konfigurasi.js` | **Satu-satunya** tempat alamat API |
| `js/api.js` | Klien API: masuk, segarkan token satu per satu, keluar, pemetaan galat |
| `js/sesi.js` | Access token di memori, refresh token di `sessionStorage` |
| `js/teks.js` | Semua teks di layar dan kalimat untuk setiap jenis galat |
| `js/dom.js` | Pembuat elemen (selalu `textContent`, tidak pernah `innerHTML`) |
| `js/format.js` | Tanggal, angka, persen, dan validasi rentang (fungsi murni) |
| `js/admin.js` | Panggilan endpoint admin dan pemeriksaan bentuk balasan |
| `js/ikon.js` | Ikon garis dan tampilan status dari aplikasi |
| `js/kerangka.js`, `js/keadaan.js` | Kepala, navigasi bawah tiga tab, keadaan memuat dan galat |
| `js/halaman-*.js`, `js/app.js` | Halaman Masuk, Ringkasan, Pengguna (daftar dan rincian), Kepatuhan, dan pemilih halaman |
| `tes/` | Tes unit dengan pengujian bawaan Node, tanpa pustaka; `tes/dom-tiruan.mjs` adalah DOM tiruan kecil untuk menguji halaman |

## Menjalankan tes

Butuh Node.js 22 atau lebih baru (hanya untuk tes, bukan untuk menjalankan website).

```powershell
cd web-admin; node --test "tes/*.test.mjs"
```

## Mencoba di komputer sendiri

Website harus dibuka lewat server statis, bukan dengan klik dua kali berkas (modul JavaScript tidak jalan dari `file://`).

1. Jalankan backend seperti biasa dengan CORS untuk origin website:
   ```powershell
   cd backend; $env:CORS_ALLOWED_ORIGIN = 'http://localhost:5500'; go run ./cmd/api
   ```
2. Di `js/konfigurasi.js`, isi `ALAMAT_API = 'http://localhost:8080'`.
3. Di terminal lain, dari akar proyek:
   ```powershell
   python -m http.server 5500 --bind 127.0.0.1 --directory web-admin
   ```
4. Buka `http://localhost:5500` dan masuk dengan akun admin pengembangan.

## Mencoba dari iPhone di Wi-Fi yang sama

1. Cari IP komputer, misalnya `ipconfig` lalu lihat "IPv4 Address" Wi-Fi (dipakai sebagai `<IP komputer>` di bawah).
2. Jalankan backend dengan origin website yang dibuka iPhone (IP komputer, port 5500):
   ```powershell
   cd backend; $env:CORS_ALLOWED_ORIGIN = 'http://<IP komputer>:5500'; go run ./cmd/api
   ```
   Log server menulis `CORS aktif untuk satu origin`. Origin harus persis sama, tanpa garis miring di akhir.
3. Di `js/konfigurasi.js`, isi `ALAMAT_API = 'http://<IP komputer>:8080'`.
4. Jalankan server statis yang bisa dijangkau dari Wi-Fi:
   ```powershell
   python -m http.server 5500 --bind 0.0.0.0 --directory web-admin
   ```
   Bila Windows menanyakan izin firewall untuk Python dan Go, izinkan untuk jaringan **Pribadi** saja.
5. Di Safari iPhone, buka `http://<IP komputer>:5500`.
6. Setelah selesai: hentikan kedua server (Ctrl+C), kembalikan `ALAMAT_API` menjadi `''`, dan hapus variabel `CORS_ALLOWED_ORIGIN` (atau tutup jendela PowerShell itu).

Catatan:
- **`http://` di Wi-Fi hanya untuk uji.** Kata sandi dan token terkirim tanpa enkripsi di jaringan itu. Jangan memakai Wi-Fi umum. Produksi wajib HTTPS lewat Caddy ([docs/09-deploy.md](../docs/09-deploy.md)).
- Content-Security-Policy di `index.html` mengizinkan `http://*:8080` hanya untuk uji ini. Bila backend memakai port lain, ubah juga baris itu. Saat deploy, baris itu dihapus ([docs/09-deploy.md](../docs/09-deploy.md)).
- Refresh token ada di `sessionStorage`: menutup tab berarti harus masuk lagi. Fitur "Duplikat tab" di peramban menyalin token itu ke tab baru; bila dua tab lalu sama-sama menyegarkan token, server menganggapnya pemakaian ulang dan mengeluarkan semua sesi admin itu. Cukup masuk lagi.

## Produksi

`ALAMAT_API` kosong. Caddy menyajikan folder ini dan meneruskan `/api/*` ke backend di domain yang sama, jadi tanpa CORS ([docs/09-deploy.md](../docs/09-deploy.md)).
