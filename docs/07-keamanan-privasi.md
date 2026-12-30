# 07. Keamanan dan Privasi

Data pemakaian tablet tambah darah terkait kesehatan seseorang, jadi diperlakukan sebagai data sensitif. Ketentuan hukum yang relevan antara lain UU Pelindungan Data Pribadi.

## Prinsip

1. Kumpulkan data seminimal mungkin.
2. Setiap orang hanya melihat data yang menjadi haknya.
3. Aturan hak akses diterapkan di server.
4. Rahasia tidak pernah ada di kode atau di Git.

## Data yang dikumpulkan

| Data | Perlu? | Catatan |
|---|---|---|
| Nama | Ya | Boleh inisial |
| Nomor HP | Ya | Pengenal akun untuk masuk. Tidak diverifikasi dengan SMS. Tidak dimasukkan ke laporan. Website admin menampilkannya tersamar di daftar |
| Email | **Tidak** | Tidak diminta |
| Kata sandi | Ya | Hanya disimpan dalam bentuk hash |
| Jadwal dan log minum | Ya | Inti penelitian |
| Tanggal mulai dan selesai haid, jawaban "Sudah pernah haid?" | Ya | Data kesehatan **sensitif**. Hanya tanggal; tanpa gejala, jumlah darah, catatan, atau lokasi. Tidak dicatat ke log server. Perlu disebut di lembar persetujuan |
| Kode responden | Disarankan | Kode samaran untuk laporan |
| Alamat, tanggal lahir | **Tidak** | Jangan diminta |
| Lokasi, kontak, data perangkat | **Tidak** | Jangan diminta |

## Autentikasi

| Hal | Aturan |
|---|---|
| Kata sandi | Minimal 8 karakter. Disimpan dengan bcrypt (cost 12). Jangan pernah dicatat di log |
| Token | Access token JWT HS256 berumur pendek (15 menit), ditandatangani `JWT_SECRET` minimal 32 karakter. Refresh token berumur 30 hari |
| Refresh token | Disimpan di server dalam bentuk hash SHA-256, dicabut saat keluar, diganti setiap dipakai. Token lama yang dipakai lagi mencabut semua sesi pengguna itu |
| Pesan gagal masuk | Sama untuk nomor HP yang tidak terdaftar dan kata sandi salah, juga lama balasannya (bcrypt tetap dijalankan bila nomor tidak ada) |
| Lupa kata sandi | Tidak ada pemulihan otomatis (tanpa SMS/OTP). Pengembang menjalankan `cmd/atur-sandi` di server setelah memastikan pemilik akun secara langsung; semua sesi akun itu dicabut |
| Batas percobaan | Pembatasan permintaan pada endpoint masuk dan daftar |
| Penyimpanan token di HP | `flutter_secure_storage` |
| Penyimpanan token di website | Pada `sessionStorage` atau memori, bukan `localStorage` yang bertahan lama |

## Peran dan hak akses

| Peran | Boleh |
|---|---|
| pengguna | Membaca dan mengubah jadwal dan log **miliknya sendiri** |
| admin | Membaca ringkasan dan riwayat semua pengguna. **Tidak** mengubah log pengguna |

- Akun admin dibuat dengan perintah `cmd/buat-admin` di server atau komputer pengembang. Tidak ada pendaftaran admin lewat API, dan peran tidak bisa dipilih lewat isian pendaftaran. Kata sandi admin minimal 12 karakter, diketik tanpa tampil saat perintah berjalan, tidak pernah lewat argumen, variabel lingkungan, atau berkas.
- Setiap endpoint memeriksa token dan peran. Endpoint admin menolak peran `pengguna` dengan status 403.
- Setiap akses data pengguna memeriksa `pengguna_id` cocok dengan pemilik token.
- Pada `/sinkron`, `jadwal_id` di log harus milik pengguna yang sama.

## Pengamanan teknis

| Hal | Aturan |
|---|---|
| Sambungan | HTTPS wajib. Android menolak HTTP biasa secara bawaan |
| Database | Tidak dibuka ke internet. Hanya API yang bisa mengaksesnya |
| Kueri SQL | Selalu berparameter. Dilarang menyusun SQL dengan menyambung teks |
| Validasi | Semua input divalidasi di server: tipe, panjang, dan nilai yang diizinkan |
| CORS | Produksi satu domain lewat Caddy, jadi CORS mati. Uji lokal: satu origin persis lewat `CORS_ALLOWED_ORIGIN`, tidak pernah `*` |
| Website admin | Tampilkan data dengan `textContent`, bukan `innerHTML`, untuk mencegah XSS. Pasang Content Security Policy |
| Log server | Jangan mencatat kata sandi, token, atau isi data pengguna |
| Pesan kesalahan | Jangan membocorkan rincian internal (jejak tumpukan, kueri) ke klien |
| Rahasia | Hanya di `.env` dan variabel lingkungan. `.env` ada di `.gitignore`. Sediakan `.env.example` tanpa nilai asli |
| Dependensi | Catat alasan setiap dependensi baru. Perbarui jika ada celah keamanan yang diketahui |

## Persetujuan responden

- Saat mendaftar, pengguna wajib mencentang persetujuan setelah bisa membaca isinya.
- Server menyimpan `persetujuan_pada` dan `versi_persetujuan`.
- Isi lembar persetujuan minimal: tujuan penelitian, data yang dikumpulkan, siapa yang bisa melihat, lama penyimpanan, hak untuk berhenti, dan kontak peneliti.
- Responden bisa meminta datanya dihapus.

## Laporan

- Pakai **kode responden**, bukan nama atau nomor HP, di tabel dan lampiran laporan.
- Ekspor CSV tidak memuat nomor HP, nama, atau email.
- Data mentah tidak diunggah ke tempat publik.

## Penyimpanan dan penghapusan

| Hal | Rencana |
|---|---|
| Cadangan | Harian, disimpan terpisah dari server utama. Lihat `docs/09-deploy.md` |
| Akses server | Akun terpisah dengan kunci SSH. |
| Setelah penelitian | Data dianonimkan atau dihapus. Server dimatikan |
| Penghapusan akun | Prosedur manual oleh pengembang atas permintaan responden |

## Daftar periksa sebelum pengambilan data

- [ ] HTTPS aktif di API dan website admin.
- [ ] Port database tidak terbuka dari internet.
- [ ] Tidak ada rahasia di Git (periksa riwayat commit).
- [ ] Akun admin dibuat dan kata sandinya kuat.
- [ ] Endpoint admin diuji dengan akun pengguna biasa dan ditolak.
- [ ] Pengguna A tidak bisa membaca data pengguna B (diuji).
- [ ] Cadangan berjalan dan pernah diuji dipulihkan.
- [ ] Lembar persetujuan siap dan tampil saat daftar.
- [ ] Kode responden dipakai untuk laporan.
