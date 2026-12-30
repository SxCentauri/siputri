# SIPUTRI

**Pengingat dan pencatatan konsumsi tablet tambah darah untuk remaja putri.**

![Flutter](https://img.shields.io/badge/Flutter-Android-02569B?logo=flutter&logoColor=white)
![Go](https://img.shields.io/badge/Go-1.27-00ADD8?logo=go&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-18-4169E1?logo=postgresql&logoColor=white)
![JavaScript](https://img.shields.io/badge/JavaScript-tanpa%20framework-F7DF1E?logo=javascript&logoColor=black)

SIPUTRI (Sistem Informasi Pengingat Konsumsi TTD Remaja Putri) membantu remaja putri minum tablet tambah darah (TTD) secara teratur. Tablet yang diminum mingguan mudah terlupa, dan catatan di kertas sulit dipantau. Aplikasi Android SIPUTRI mengingatkan pada hari dan jam yang dipilih, mencatat minum dengan satu ketukan walau tanpa internet, lalu mengirim catatan ke server saat ada sinyal. Peneliti memantau kepatuhan lewat website admin.

## Tampilan

Semua nama, nomor, dan catatan pada gambar adalah data contoh.

### Aplikasi Android

<table>
  <tr>
    <td align="center"><img src="docs/gambar/aplikasi-masuk.png" width="180" alt="Halaman masuk dengan nomor HP dan kata sandi"><br>Masuk</td>
    <td align="center"><img src="docs/gambar/aplikasi-panduan.png" width="180" alt="Salah satu layar panduan pengguna baru"><br>Panduan</td>
    <td align="center"><img src="docs/gambar/aplikasi-beranda.png" width="180" alt="Beranda dengan pengingat berikutnya dan jadwal hari ini"><br>Beranda</td>
    <td align="center"><img src="docs/gambar/aplikasi-jadwal.png" width="180" alt="Pengaturan hari dan jam minum"><br>Jadwal</td>
    <td align="center"><img src="docs/gambar/aplikasi-tercatat.png" width="180" alt="Konfirmasi setelah mencatat minum"><br>Tercatat</td>
  </tr>
  <tr>
    <td align="center"><img src="docs/gambar/aplikasi-kalender-haid.png" width="180" alt="Kalender haid di Beranda"><br>Kalender haid</td>
    <td align="center"><img src="docs/gambar/aplikasi-rekap.png" width="180" alt="Rekap pencatatan satu bulan"><br>Rekap</td>
    <td align="center"><img src="docs/gambar/aplikasi-edukasi.png" width="180" alt="Daftar materi edukasi anemia"><br>Edukasi</td>
    <td align="center"><img src="docs/gambar/aplikasi-kuis.png" width="180" alt="Soal kuis anemia"><br>Kuis</td>
    <td align="center"><img src="docs/gambar/aplikasi-profil.png" width="180" alt="Profil dan status pengiriman data"><br>Profil</td>
  </tr>
</table>

### Website admin

<table>
  <tr>
    <td align="center"><img src="docs/gambar/web-ringkasan.png" width="400" alt="Ringkasan pencatatan pada satu tanggal"><br>Ringkasan</td>
    <td align="center"><img src="docs/gambar/web-pengguna.png" width="400" alt="Daftar pengguna dengan nomor HP tersamar"><br>Pengguna</td>
  </tr>
  <tr>
    <td align="center"><img src="docs/gambar/web-rincian-pengguna.png" width="400" alt="Rincian satu pengguna"><br>Rincian pengguna</td>
    <td align="center"><img src="docs/gambar/web-kepatuhan.png" width="400" alt="Kepatuhan pada rentang tanggal"><br>Kepatuhan</td>
  </tr>
</table>

Halaman masuk admin: [web-masuk.png](docs/gambar/web-masuk.png).

## Fitur utama

**Aplikasi remaja putri**

- Pengingat lokal untuk 14 hari ke depan yang tetap berbunyi tanpa internet, dengan tombol **Sudah minum** dan **Tunda 15 menit** (paling banyak 3 kali).
- Hari minum mingguan dan jam yang bisa diubah kapan saja.
- Kalender haid yang mengubah pengingat menjadi harian selama haid.
- Rekap mingguan dan bulanan beserta persentase kepatuhan.
- Enam materi edukasi anemia dan kuis 18 soal.
- Panduan untuk pengguna baru dan bantuan pengaturan baterai HP.
- Pengiriman catatan otomatis di latar belakang, tanpa tombol khusus.

**Website admin peneliti**

- Ringkasan harian: jumlah pengguna, status minum, keterlambatan pengiriman data, dan jumlah yang sedang haid.
- Daftar pengguna dengan pencarian nomor HP dan saringan haid.
- Rincian per pengguna: kepatuhan, hari minum, riwayat haid, dan kejadian per tanggal.
- Kepatuhan semua responden pada rentang tanggal.
- Data diperbarui otomatis setiap 30 detik. Seluruh halaman hanya untuk melihat.

**Keamanan dan privasi**

- Kata sandi disimpan sebagai hash bcrypt, token diputar setiap kali disegarkan.
- Nomor HP tersamar di website admin dan nama tidak ditampilkan.
- Isi notifikasi tidak memuat data pribadi atau kesehatan.

## Aturan jadwal

| Keadaan | Jadwal minum |
|---|---|
| Di luar haid | 1 tablet seminggu pada hari yang dipilih |
| Saat haid | 1 tablet setiap hari pada jam yang sama, dihitung sejak haid dicatat |

- Satu pengguna memiliki satu jadwal aktif.
- Kejadian tanpa catatan dihitung **Terlewat** setelah lewat 3 jam dari jam minum (nilai bawaan server).
- Kepatuhan = Sudah minum ÷ (Sudah minum + Dilewati + Terlewat). Status **Belum** tidak ikut dihitung.
- Data haid yang disimpan hanya tanggal mulai dan tanggal selesai.

Aturan lengkap ada di [docs/02-fitur-dan-alur.md](docs/02-fitur-dan-alur.md).

## Arsitektur

```mermaid
flowchart LR
  subgraph HP["HP Android"]
    UI["Aplikasi Flutter"] <--> DB[("Database lokal<br>drift / SQLite")]
    DB --> ANTREAN["Antrean kirim<br>(outbox)"]
    DB --> NOTIF["Pengingat lokal<br>14 hari"]
    NOTIF -- "Sudah minum / Tunda" --> DB
  end
  subgraph SERVER["Server"]
    API["Backend Go<br>API /api/v1"] <--> PG[("PostgreSQL")]
  end
  WEB["Website admin<br>HTML, CSS, JavaScript"]
  ANTREAN -- "POST /sinkron" --> API
  API -- "perubahan terbaru" --> DB
  WEB -- "GET /admin/*" --> API
```

Setiap perubahan ditulis ke database lokal dulu, lalu masuk antrean kirim. Tampilan selalu membaca data lokal, sehingga aplikasi tetap berfungsi tanpa sinyal. ID dibuat di HP dan sinkronisasi aman diulang, jadi kiriman ganda tidak membuat catatan ganda.

| Bagian | Teknologi |
|---|---|
| Aplikasi | Dart SDK ^3.14.0, Flutter, Riverpod ^3.5.0, drift ^2.35.4, dio ^5.11.1, flutter_local_notifications ^23.0.4, flutter_secure_storage ^11.2.0 |
| Backend | Go 1.27.4, chi 5.5.0, pgx 5.13.0, golang-jwt 5.4.0, x/crypto 0.59.0 |
| Database | PostgreSQL 18, migrasi dengan golang-migrate |
| Website admin | HTML, CSS, dan JavaScript (ES modules) tanpa framework dan tanpa build |

## Struktur folder

```
.
├── app/                 Aplikasi Android (Flutter)
│   ├── lib/
│   │   ├── core/        Tema, teks, aturan status dan kejadian
│   │   ├── data/        Database lokal, klien API, sinkronisasi
│   │   ├── features/    Halaman per fitur
│   │   └── notifications/
│   └── test/
├── backend/             API (Go)
│   ├── cmd/             api, buat-admin, atur-sandi
│   ├── internal/        handler, service, repository, middleware
│   ├── migrations/      Migrasi PostgreSQL
│   └── scripts/
├── web-admin/           Website admin statis
│   ├── css/  js/  fonts/  gambar/
│   └── tes/
└── docs/                Dokumentasi dan gambar
```

## Cara menjalankan

Perintah ditulis untuk Windows PowerShell dan dijalankan dari akar proyek, setiap blok di jendela baru kecuali disebutkan lain.

### Prasyarat

- Flutter dengan Dart 3.14 atau lebih baru, dan Android SDK
- Go 1.27.4 atau lebih baru
- PostgreSQL 18
- [golang-migrate](https://github.com/golang-migrate/migrate) dengan dukungan `postgres`
- Python 3 (server statis untuk uji lokal) dan Node.js 22 atau lebih baru (hanya untuk tes website admin)

### 1. Backend

Buat database, salin contoh pengaturan, lalu isi `DATABASE_URL` dan `JWT_SECRET` di `backend/.env`:

```powershell
createdb -U postgres siputri
Copy-Item backend/.env.example backend/.env
```

Muat pengaturan, jalankan migrasi, dan buat akun admin (nomor HP dan kata sandi diketik saat berjalan):

```powershell
.\backend\scripts\muat-env.ps1
migrate -path backend/migrations -database $env:DATABASE_URL up
cd backend
go run ./cmd/buat-admin
go run ./cmd/api
```

Periksa dari jendela lain:

```powershell
Invoke-RestMethod http://localhost:8080/api/v1/kesehatan
```

### 2. Aplikasi Android

HP dan komputer berada di jaringan Wi-Fi yang sama. Ganti `<IP komputer>` dengan alamat komputer:

```powershell
cd app
flutter pub get
flutter run --dart-define=API_BASE_URL=http://<IP komputer>:8080
```

HTTP hanya diterima pada mode debug. Versi rilis wajib memakai alamat HTTPS:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://<domain API>
```

### 3. Website admin

1. Isi `CORS_ALLOWED_ORIGIN=http://localhost:5500` di `backend/.env`, lalu jalankan ulang backend.
2. Ubah `ALAMAT_API` di `web-admin/js/konfigurasi.js` menjadi `'http://localhost:8080'`. Nilai ini harus kembali kosong (`''`) untuk produksi.
3. Jalankan server statis, lalu buka `http://localhost:5500`:

```powershell
python -m http.server 5500 --bind 127.0.0.1 --directory web-admin
```

Panduan tiap bagian: [app](app/README.md), [backend](backend/README.md), [web-admin](web-admin/README.md). Pemasangan di server: [docs/09-deploy.md](docs/09-deploy.md).

## Pengujian

| Bagian | Perintah | Jumlah tes |
|---|---|---|
| Aplikasi | `cd app; flutter analyze; flutter test` | 562 |
| Backend | `cd backend; go vet ./...; go test ./...` | 111 (ditambah 14 tes database) |
| Website admin | `cd web-admin; node --test "tes/*.test.mjs"` | 253 |

Tes yang memakai PostgreSQL dilewati bila `TEST_DATABASE_URL` kosong. Cara menjalankannya ada di [backend/README.md](backend/README.md). Aturan kejadian jadwal diuji di Go dan Dart dengan berkas kasus yang sama, [docs/kasus-uji/kejadian-jadwal.json](docs/kasus-uji/kejadian-jadwal.json).

## Keamanan dan privasi

- **Kata sandi:** hash bcrypt dengan cost 12.
- **Sesi:** access token JWT berumur 15 menit. Refresh token diganti setiap dipakai dan hanya hash-nya yang disimpan di server; pemakaian ulang token lama mencabut semua sesi akun itu.
- **Hak akses:** peran dan kepemilikan data selalu diperiksa di server.
- **Pembatasan permintaan:** 10 per menit per alamat IP untuk masuk dan daftar, 120 per menit per pengguna untuk endpoint bertoken.
- **Website admin:** Content-Security-Policy ketat tanpa skrip pihak ketiga, tanpa `innerHTML`, nomor HP tersamar.
- **Aplikasi:** token disimpan dengan `flutter_secure_storage`.
- **Repositori:** tidak memuat kata sandi, kunci, atau data pribadi. Data penelitian tidak disertakan. Nama dan nomor pada tes serta gambar adalah data contoh.

Rincian ada di [docs/07-keamanan-privasi.md](docs/07-keamanan-privasi.md).

## Status proyek

Siap uji, belum dirilis untuk produksi.

- [x] Aplikasi Android, backend, dan website admin dengan fitur utama
- [x] Tes otomatis di ketiga bagian
- [ ] Uji lanjutan di berbagai HP Android, TalkBack, dan Safari iPhone
- [ ] Penyelesaian isi lembar persetujuan responden
- [ ] Pemasangan di server dengan HTTPS

## Pengembang

**Akhmat Qavidhufahmi**
Program Studi Informatika, Universitas Bengkulu
GitHub: [@SxCentauri](https://github.com/SxCentauri)

Hak cipta dilindungi. SIPUTRI dimiliki oleh Elin Tiani dan dikembangkan oleh Akhmat Qavidhufahmi.

Huruf Bricolage Grotesque dan Figtree dipakai dengan SIL Open Font License 1.1; salinan lisensinya ada di `app/assets/fonts/` dan `web-admin/fonts/`. Paket pihak ketiga mengikuti lisensinya masing-masing.
