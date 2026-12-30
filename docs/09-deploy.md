# 09. Deploy

Rancangan deploy. Server produksi belum disiapkan; selama pengembangan semuanya berjalan di komputer sendiri.

## Rencana

| Hal | Rencana |
|---|---|
| Server | Satu VPS Linux (Ubuntu LTS), RAM 2 sampai 4 GB, dengan akses root dan SSH. |
| Cara menjalankan | Docker Compose |
| Pintu masuk | Caddy sebagai reverse proxy dengan HTTPS otomatis |
| Database | PostgreSQL 18. Versi utama sama dengan di komputer pengembangan |
| Domain | Satu domain, beberapa subdomain |

## Subdomain (contoh)

| Subdomain | Tujuan |
|---|---|
| `api-ttd.contoh.my.id` | API SIPUTRI |
| `admin-ttd.contoh.my.id` | Website admin SIPUTRI, ditambah `/api/*` yang diteruskan ke API yang sama |

Ganti `contoh.my.id` dengan domain sebenarnya.

Website admin memanggil API lewat domainnya sendiri (`https://admin-ttd.contoh.my.id/api/v1/...`), sehingga peramban menganggapnya satu asal dan **CORS tidak dipakai di produksi**. `CORS_ALLOWED_ORIGIN` di `.env.production` dibiarkan kosong; variabel itu hanya untuk uji lokal. Aplikasi Android tetap boleh memakai subdomain API.

## Isolasi di server

| Hal | Aturan |
|---|---|
| Database | Satu database dan satu pengguna database khusus SIPUTRI. Hak `CONNECT` ke database lain dicabut |
| Folder | Proyek berada di folder sendiri dengan izin ketat |
| Rahasia | Berkas `.env` sendiri, nilai rahasia khusus produksi |
| Docker | Jaringan dan proyek Compose terpisah. Database tidak membuka port ke internet |
| Sumber daya | Batasi memori dan CPU tiap kontainer |
| Akses SSH | Akun dan kunci SSH sendiri untuk setiap orang. Tidak berbagi satu login |

## Berkas yang akan dibuat

| Berkas | Fungsi |
|---|---|
| `backend/Dockerfile` | Membangun image API |
| `compose.yml` (di server) | Menjalankan API, PostgreSQL, dan Caddy |
| `Caddyfile` | Mengarahkan subdomain ke API dan menyajikan `web-admin/` |
| `.env.production` (hanya di server) | Rahasia produksi. **Tidak masuk Git** |
| Skrip cadangan | Menjalankan `pg_dump` terjadwal |

Contoh isi Caddyfile (ilustrasi):

```
api-ttd.contoh.my.id {
    reverse_proxy api-ttd:8080
}

admin-ttd.contoh.my.id {
    # API lewat domain yang sama: tanpa CORS.
    handle /api/* {
        reverse_proxy api-ttd:8080
    }
    handle {
        root * /srv/admin-ttd
        file_server
    }
}
```

Alamat API di `web-admin/js/konfigurasi.js` untuk produksi adalah jalur relatif (kosong), sehingga mengikuti domain website.

## Keamanan server dasar

- Firewall hanya membuka port 22, 80, dan 443.
- Masuk SSH hanya dengan kunci. Matikan masuk dengan kata sandi dan matikan masuk langsung sebagai root.
- Pasang pembatas percobaan masuk (misalnya fail2ban) dan pembaruan keamanan otomatis.
- Port PostgreSQL tidak dibuka ke internet.

## Cadangan dan pemulihan

| Hal | Rencana |
|---|---|
| Perintah cadangan | `pg_dump -Fc` pada database SIPUTRI |
| Frekuensi | Harian |
| Tempat | Folder khusus di server, **dan** salinan di luar server secara berkala |
| Uji pemulihan | Dilakukan sekali sebelum pengambilan data dan dicatat hasilnya |
| Penyimpanan | Berkas cadangan berisi data responden. Jaga akses dan jangan unggah ke tempat publik |

## Langkah deploy (garis besar)

1. Siapkan server: perbarui sistem, buat akun, pasang kunci SSH, atur firewall.
2. Pasang Docker.
3. Arahkan subdomain (catatan DNS) ke alamat IP server.
4. Siapkan database dan pengguna database khusus.
5. Salin `compose.yml`, `Caddyfile`, dan `.env.production`.
6. Jalankan migrasi database.
7. Buat akun admin dengan `cmd/buat-admin`.
8. Jalankan Compose dan periksa HTTPS.
9. Aktifkan cadangan terjadwal dan uji pemulihan.
10. Pasang pemantau uptime sederhana.

## Daftar periksa sebelum pengambilan data

- [ ] HTTPS aktif di kedua subdomain.
- [ ] `/kesehatan` merespons dari luar.
- [ ] Port database tidak terbuka dari internet.
- [ ] Akun admin dibuat (dengan nomor HP).
- [ ] Migrasi penghapusan email dibuat dan dijalankan: kolom `email` dan indeks `pengguna_email_unik` dihapus, `nomor_hp` NOT NULL; akun lama tanpa nomor sudah diberi nomor atau dihapus.
- [ ] Cadangan berjalan dan pemulihan pernah diuji.
- [ ] Alamat API di aplikasi menunjuk ke domain produksi.
- [ ] Website admin: `ALAMAT_API` di `web-admin/js/konfigurasi.js` kosong, dan `http://*:8080` dihapus dari `connect-src` di CSP `web-admin/index.html`.
- [ ] Caddy mengirim header keamanan untuk website admin yang tidak bisa lewat `<meta>`: `Content-Security-Policy: frame-ancestors 'none'` (atau `X-Frame-Options: DENY`), `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`, `Strict-Transport-Security`.
- [ ] `CORS_ALLOWED_ORIGIN` kosong di `.env.production`.
- [ ] Batas percobaan per IP memakai alamat klien asli dari proxy tepercaya; bawaan memakai alamat koneksi, yang di belakang Caddy selalu alamat proxy.
- [ ] Rencana mematikan server dan arsip data setelah penelitian disepakati.
