# 05. API

REST dengan JSON. Awalan semua alamat: `/api/v1`. Nama field JSON memakai `snake_case` bahasa Indonesia, sama dengan nama kolom database.

## Aturan umum

| Hal | Aturan |
|---|---|
| Autentikasi | Header `Authorization: Bearer <access_token>` untuk semua endpoint kecuali `/auth/*` dan `/kesehatan` |
| Format waktu | ISO 8601 dengan zona, misalnya `2026-12-04T07:12:00+07:00` |
| Format tanggal | `YYYY-MM-DD` |
| Format jam | `HH:MM` |
| Halaman | Parameter `halaman` (mulai 1) dan `per_halaman` (bawaan 20, maksimal 100) |
| Hak akses | Diperiksa di server. Pengguna hanya mengakses datanya sendiri |

Masa berlaku token: access token 15 menit, refresh token 30 hari, bisa diubah lewat `UMUR_ACCESS_TOKEN` dan `UMUR_REFRESH_TOKEN`.

Access token adalah JWT HS256 berisi `pengguna_id`, `peran`, `iss` (`siputri`), `iat`, dan `exp`. Server hanya menerima HS256. Refresh token adalah teks acak 43 karakter; server hanya menyimpan hash-nya.

## Format kesalahan

```json
{
  "kesalahan": {
    "kode": "VALIDASI_GAGAL",
    "pesan": "Data yang dikirim belum sesuai. Periksa kembali isiannya.",
    "rincian": { "nomor_hp": "bukan nomor HP Indonesia yang valid (contoh: 0812 3456 7890)" }
  }
}
```

`pesan` ditulis dalam bahasa Indonesia sederhana dan aman ditampilkan ke pengguna. `rincian` opsional.

Pesan server bersifat umum untuk pemanggil API. Aplikasi dan website tidak menampilkannya apa adanya, tetapi memilih teks layar dari docs/06 berdasarkan status HTTP, `kode`, dan endpoint yang dipanggil:
- 401 dari `/auth/masuk` berarti gagal masuk: tampilkan "Nomor HP atau kata sandi tidak cocok. Coba lagi.".
- 401 dari endpoint lain berarti sesi berakhir: coba `/auth/segarkan` sekali (satu per satu); bila gagal, arahkan ke halaman masuk tanpa menghapus data lokal yang belum terkirim.

| Status HTTP | Kode | Arti |
|---|---|---|
| 400 | VALIDASI_GAGAL | Isi permintaan tidak sesuai aturan |
| 401 | TIDAK_TERAUTENTIKASI | Token tidak ada, salah, atau kedaluwarsa |
| 403 | DILARANG | Sudah masuk tetapi tidak berhak |
| 404 | TIDAK_DITEMUKAN | Data tidak ada atau bukan milik pengguna |
| 409 | SUDAH_ADA | Data kembar, misalnya nomor HP sudah terdaftar |
| 429 | TERLALU_BANYAK_PERCOBAAN | Melewati batas permintaan |
| 500 | KESALAHAN_SERVER | Kesalahan tak terduga. Jangan bocorkan rincian internal |
| 503 | LAYANAN_TIDAK_TERSEDIA | Server hidup tetapi database tidak terjangkau (dipakai `/kesehatan`) |

## Ringkasan endpoint

| Metode | Alamat | Siapa | Fungsi |
|---|---|---|---|
| GET | `/kesehatan` | Siapa saja | Memeriksa server hidup |
| POST | `/auth/daftar` | Siapa saja | Membuat akun pengguna |
| POST | `/auth/masuk` | Siapa saja | Masuk, mendapat token |
| POST | `/auth/segarkan` | Siapa saja dengan refresh token | Meminta access token baru |
| POST | `/auth/keluar` | Siapa saja dengan refresh token | Mencabut refresh token (tanpa access token) |
| GET | `/saya` | Pengguna, admin | Data akun sendiri |
| POST | `/sinkron` | Pengguna | Kirim dan terima jadwal, log, periode haid, dan jawaban `pernah_haid` |
| GET | `/admin/ringkasan` | Admin | Angka ringkasan satu tanggal |
| GET | `/admin/kepatuhan` | Admin | Kepatuhan keseluruhan satu rentang |
| GET | `/admin/pengguna` | Admin | Daftar pengguna |
| GET | `/admin/pengguna/{id}` | Admin | Rincian satu pengguna |
| GET | `/admin/pengguna/{id}/riwayat` | Admin | Riwayat satu pengguna |

Tidak ada endpoint untuk mendaftarkan admin. Akun admin dibuat dengan `cmd/buat-admin`.

## Rincian endpoint

### GET /kesehatan

Tanpa token. Memeriksa server hidup dan database bisa di-ping (batas waktu 2 detik). Tidak memuat rincian apa pun tentang server atau database.

Balasan 200:
```json
{ "status": "baik" }
```

Balasan 503 bila database tidak terjangkau. Penyebab rinci hanya dicatat di log server:
```json
{
  "kesalahan": {
    "kode": "LAYANAN_TIDAK_TERSEDIA",
    "pesan": "Layanan sedang tidak tersedia. Coba lagi nanti."
  }
}
```

### POST /auth/daftar

Permintaan:
```json
{
  "nama": "Contoh",
  "nomor_hp": "0812 3456 7890",
  "kata_sandi": "minimal8karakter",
  "setuju": true,
  "versi_persetujuan": "1.0"
}
```
Aturan: `setuju` harus `true`. Nama 1 sampai 100 karakter. `nomor_hp` adalah nomor seluler Indonesia (aturan di bawah), unik, disimpan dalam bentuk E.164. Field `email` tidak dibaca lagi; permintaan lama yang hanya berisi `email` ditolak 400 dengan rincian `nomor_hp` "wajib diisi". Kata sandi minimal 8 karakter, maksimal 72 byte. `versi_persetujuan` wajib, maksimal 20 karakter. Peran selalu `pengguna`; `kode_responden` tidak diisi saat daftar.

Balasan 201:
```json
{ "pengguna": { "id": "…", "nama": "Contoh", "nomor_hp": "+6281234567890", "peran": "pengguna" },
  "access_token": "…", "refresh_token": "…" }
```

Gagal: 400 `VALIDASI_GAGAL` dengan `rincian` per field (tanpa nilai isian), 409 `SUDAH_ADA` "Nomor HP sudah terdaftar. Silakan masuk." (juga bila nomor yang sama ditulis dengan bentuk lain, misalnya `0812…` dan `+62812…`), 429 bila melewati batas.

**Aturan nomor HP.** Server menerima awalan `08`, `628`, atau `+628`, boleh dengan spasi dan tanda hubung di antara angka, lalu menyimpannya sebagai `+628…`. Sesudah `+62` harus ada 9 sampai 12 angka, dimulai `8` lalu angka `1` sampai `9` (pola tersimpan `^\+628[1-9][0-9]{7,10}$`), jadi ditulis dengan awalan `0` panjangnya 10 sampai 13 angka. Isian mentah paling panjang 25 karakter. Ditolak dengan rincian `nomor_hp`: nomor telepon rumah (misalnya `021…`), awalan `080`, nomor negara lain, huruf, titik, tanda kurung, `+` di tengah, angka bukan ASCII. Tidak ada verifikasi SMS.

| Isian | Tersimpan |
|---|---|
| `0812 3456 7890`, `0812-3456-7890`, `6281234567890`, `+62 812 3456 7890` | `+6281234567890` |
| `0812345678` (terpendek) | `+62812345678` |
| `0812345678901` (terpanjang) | `+62812345678901` |
| `081234567`, `08123456789012`, `021 1234 5678`, `+62 0812 3456 7890` | Ditolak |

### POST /auth/masuk

Permintaan: `{ "nomor_hp": "…", "kata_sandi": "…" }`. Nomor dinormalkan dengan aturan yang sama seperti pendaftaran, jadi `0812…`, `62812…`, dan `+62812…` masuk ke akun yang sama. Nomor kosong atau bentuknya tidak sah dibalas 400 `VALIDASI_GAGAL` dengan rincian `nomor_hp` (nomor seperti itu tidak mungkin terdaftar, jadi tidak membocorkan apa pun). Balasan 200 sama dengan pendaftaran. Pesan kesalahan untuk nomor yang tidak terdaftar dan kata sandi salah **harus sama** agar tidak membocorkan nomor terdaftar: 401 `TIDAK_TERAUTENTIKASI` "Nomor HP atau kata sandi salah.", juga untuk akun nonaktif; bcrypt tetap dijalankan bila nomor tidak ada. Dibatasi jumlah percobaan .

Lupa kata sandi tidak punya endpoint. Pengembang menjalankan `cmd/atur-sandi` di server setelah memastikan pemilik akun secara langsung.

### POST /auth/segarkan dan /auth/keluar

Permintaan: `{ "refresh_token": "…" }`. Keduanya tanpa access token.

Segarkan mengganti refresh token lama dengan yang baru (token lama dicabut). Balasan 200 sama dengan masuk (pengguna, access token baru, refresh token baru). Token tidak dikenal, kedaluwarsa, atau milik akun nonaktif dibalas 401. Bila token yang **sudah dicabut** dipakai lagi, semua refresh token pengguna itu dicabut dan balasannya 401. Aplikasi harus menyegarkan satu per satu, tidak bersamaan.

Keluar mencabut token itu dan membalas 204 tanpa isi, juga bila token tidak dikenal atau sudah dicabut.

### GET /saya

Butuh access token. `id` diambil dari token, bukan dari permintaan. Balasan: `{ "id", "nama", "nomor_hp", "peran", "terakhir_sinkron", "pernah_haid" }`; `nomor_hp` berupa teks kosong untuk akun lama yang dibuat sebelum migrasi `000006`; `terakhir_sinkron` bernilai `null` bila belum pernah sinkron; `pernah_haid` bernilai `true`, `false`, atau `null` (belum dijawab). Bila akun pemilik token sudah tidak ada, 401.

Tidak ada endpoint untuk mengubah data diri. `pernah_haid` diubah lewat `/sinkron` (objek `profil`).

### POST /sinkron

Satu pintu untuk kirim dan terima. Hanya peran `pengguna` (admin 403). Idempoten: mengirim ulang data yang sama menghasilkan keadaan database yang sama tanpa duplikat. Seluruh permintaan diproses dalam satu transaksi.

Permintaan (nama kolom sama dengan tabel di `docs/04-database.md`):
```json
{
  "sejak": "2026-12-03T00:00:00.123456Z",
  "jadwal": [
    { "id": "uuid", "jam": "07:00", "zona_waktu": "Asia/Jakarta", "hari_minggu": 3,
      "tanggal_mulai": "2026-12-04", "tanggal_selesai": null,
      "dihapus_pada": null,
      "dibuat_pada": "2026-12-03T10:00:00+07:00",
      "diperbarui_pada": "2026-12-03T10:00:00+07:00" }
  ],
  "log_minum": [
    { "id": "uuid", "jadwal_id": "uuid", "tanggal_terjadwal": "2026-12-04",
      "status": "diminum", "jumlah_tunda": 1,
      "dikonfirmasi_pada": "2026-12-04T07:12:00+07:00" }
  ],
  "periode_haid": [
    { "id": "uuid", "mulai": "2026-12-10", "selesai": null,
      "zona_waktu": "Asia/Jakarta", "dihapus_pada": null,
      "dibuat_pada": "2026-12-10T06:00:00+07:00",
      "diperbarui_pada": "2026-12-10T06:00:00+07:00" }
  ],
  "profil": { "pernah_haid": true, "diperbarui_pada": "2026-12-09T19:00:00+07:00" }
}
```
`periode_haid` dan `profil` boleh tidak dikirim (HP lama tetap berjalan).
- `sejak` adalah `waktu_server` dari sinkron sukses sebelumnya, disimpan HP apa adanya. Kosong, `null`, atau tidak ada pada sinkron pertama (balasan berisi semua data pengguna). Format waktu salah: 400 untuk seluruh permintaan.
- `pengguna_id` selalu dari access token. Bila dikirim di isi permintaan, diabaikan.
- Jadwal yang dihapus dikirim dengan `dihapus_pada` terisi (penghapusan lunak). Jadwal yang ditutup dikirim dengan `tanggal_selesai` terisi.
- Waktu memakai ISO 8601 dengan zona (RFC 3339) dan disimpan sampai mikrodetik.

Batas, bila dilampaui seluruh permintaan ditolak 400 `VALIDASI_GAGAL`:
- isi permintaan paling besar 1 MB;
- paling banyak 500 jadwal, 500 log, dan 500 periode haid per permintaan (`rincian` menyebut `jadwal`, `log_minum`, atau `periode_haid`).

Balasan 200:
```json
{
  "waktu_server": "2026-12-04T00:15:00.123456Z",
  "jadwal": [ { "id": "…", "jam": "07:00", "zona_waktu": "…", "hari_minggu": 3, "tanggal_mulai": "…",
                "tanggal_selesai": null, "dihapus_pada": null,
                "dibuat_pada": "…", "diperbarui_pada": "…" } ],
  "log_minum": [ { "id": "…", "jadwal_id": "…", "tanggal_terjadwal": "…", "status": "…",
                   "jumlah_tunda": 0, "dikonfirmasi_pada": "…" } ],
  "periode_haid": [ { "id": "…", "mulai": "2026-12-10", "selesai": null, "dihapus_pada": null,
                      "dibuat_pada": "…", "diperbarui_pada": "…" } ],
  "profil": { "pernah_haid": true, "diperbarui_pada": "2026-12-09T12:00:00Z" },
  "ditolak": [ { "jenis": "log_minum", "id": "uuid", "alasan": "jadwal_tidak_ditemukan" } ]
}
```
- `waktu_server` diambil dari jam database (bukan jam HP) setelah baris pengguna dikunci, sehingga selalu bertambah untuk pengguna yang sama.
- `jadwal` dan `log_minum` berisi data milik pengguna itu yang **diterima server setelah** `sejak` (perbandingan dengan `diterima_server_pada`, batas `sejak` tidak ikut), ditambah versi server untuk item kiriman yang tidak diterapkan (konflik, versi lebih lama, perubahan tidak diizinkan). Tiap id paling banyak muncul sekali. Daftar kosong dikirim `[]`.
- `periode_haid` mengikuti aturan yang sama, dengan satu pengecualian: sinkron penuh (`sejak` kosong) **tidak** membawa periode yang dihapus, karena HP baru tidak membutuhkannya. Sinkron dengan `sejak` membawa penghapusan agar HP lain ikut menghapus. `zona_waktu` tidak ikut dibalas karena tidak disimpan.
- `profil` **selalu** dikirim: jawaban `pernah_haid` yang tersimpan di server dan waktunya (keduanya `null` bila belum pernah dijawab).
- `ditolak` berisi item yang tidak diterima, tanpa menggagalkan item lain. `jenis` adalah `jadwal`, `log_minum`, `periode_haid`, atau `profil` (untuk `profil`, `id` berupa teks kosong).

Aturan jadwal:
- `id` belum ada: disimpan.
- `id` milik pengguna lain: ditolak `id_tidak_dapat_dipakai`, tanpa data pemilik lain.
- `hari_minggu`: hari minum mingguan, 1 (Senin) sampai 7 (Minggu), atau `null`/tidak dikirim untuk jadwal lama tanpa hari. Klien lama yang tidak mengirimnya tetap diterima.
- `jam`, `tanggal_mulai`, `zona_waktu`, atau `hari_minggu` berbeda dari yang tersimpan: ditolak `perubahan_tidak_diizinkan`, versi server dikembalikan. Mengganti hari berarti menutup jadwal lama dan membuat jadwal baru.
- `diperbarui_pada` kiriman lebih baru: `tanggal_selesai`, `dihapus_pada`, dan `diperbarui_pada` diterapkan. Sama: tidak ada perubahan (kiriman ulang). Lebih lama: tidak diterapkan, versi server dikembalikan.

Aturan log minum. Log yang sudah tersimpan tidak pernah diubah:
- `id` milik pengguna lain: ditolak `id_tidak_dapat_dipakai`.
- `id` sudah ada dengan isi sama: tidak ada perubahan. Isi berbeda: yang tersimpan dipertahankan dan dikembalikan.
- `jadwal_id` tidak ada atau milik pengguna lain: ditolak `jadwal_tidak_ditemukan` (keduanya sama agar keberadaan data orang lain tidak bocor).
- `tanggal_terjadwal` sebelum `tanggal_mulai`, sesudah `tanggal_selesai`, atau sesudah hari ini pada zona jadwal: ditolak `tanggal_di_luar_jadwal`. Log untuk jadwal yang dihapus lunak tetap diterima bila tanggalnya sah.
- Sudah ada log lain (id berbeda) untuk `jadwal_id` dan tanggal yang sama: yang lama dipertahankan dan dikembalikan, bukan masuk `ditolak` (docs/03).
- Jadwal diproses lebih dulu, sehingga log untuk jadwal baru di kiriman yang sama diterima.

Aturan periode haid. Periode diproses sesudah log, dengan urutan: penghapusan dulu, lalu menurut `mulai`, sehingga "tutup periode lama" selalu diproses sebelum "buka periode baru" walau HP mengirimnya terbalik.
- `id` belum ada: disimpan bila lolos aturan di bawah. Bila sudah dikirim dengan `dihapus_pada` terisi (dibuat lalu dibatalkan sebelum terkirim), **tidak disimpan** dan tidak ditolak.
- `id` milik pengguna lain: ditolak `id_tidak_dapat_dipakai`, tanpa data pemilik lain.
- `id` sudah dihapus di server: kiriman tanpa `dihapus_pada` ditolak `perubahan_tidak_diizinkan` dan versi server (terhapus) dikembalikan. Penghapusan bersifat final; untuk mencatat ulang, HP membuat periode baru dengan `id` baru.
- `diperbarui_pada` kiriman lebih baru: `mulai`, `selesai`, `dihapus_pada`, dan `diperbarui_pada` diterapkan (`dibuat_pada` tetap). Sama: kiriman ulang, tidak ada perubahan. Lebih lama: tidak diterapkan, versi server dikembalikan.
- Penghapusan (`dihapus_pada` terisi) tidak memeriksa tanggal; tanggal tersimpan dibiarkan.
- `mulai` atau `selesai` sesudah hari ini pada `zona_waktu` kiriman, menurut jam server (pola yang sama dengan log minum, tanpa toleransi tambahan): ditolak `tanggal_masa_depan`. **Tidak ada batas mundur di server**: catatan lama yang tiba terlambat karena offline tetap diterima. Aplikasi juga tidak membatasi tanggal mundur .
- Tumpang tindih dengan periode lain milik pengguna yang sama yang tidak dihapus (rentang inklusif; periode terbuka berlanjut tanpa batas, jadi periode terbuka kedua selalu tumpang tindih): ditolak `periode_bertumpang_tindih`. Periode yang bertabrakan, dan versi server periode itu bila sudah ada, dikembalikan agar HP bisa menyamakan data.

Aturan `profil`: terbaru menang menurut `diperbarui_pada` jam HP, sama dengan jadwal. Kiriman dengan waktu sama atau lebih lama tidak mengubah apa pun. `pernah_haid` boleh `true`, `false`, atau `null`. `diperbarui_pada` tidak sah: ditolak `data_tidak_valid` dengan `jenis` `profil`.

Alasan `data_tidak_valid` dipakai bila isi item tidak sah: `id` atau `jadwal_id` bukan UUID, `jam` bukan `HH:MM`, tanggal bukan `YYYY-MM-DD` yang ada, `tanggal_selesai` sebelum `tanggal_mulai`, `zona_waktu` bukan nama zona IANA yang dikenal (`Local` ditolak), `hari_minggu` di luar 1 sampai 7, waktu tanpa zona, `status` selain `diminum` atau `dilewati`, `jumlah_tunda` di luar 0 sampai 3; untuk periode haid: `mulai` kosong atau bukan tanggal, `selesai` sebelum `mulai`, lebih dari 31 hari (mulai dan selesai ikut dihitung), `zona_waktu` kosong atau tidak dikenal. Nilai yang salah tipe JSON (misalnya `jumlah_tunda` berupa teks) menggagalkan seluruh permintaan dengan 400. Alasan tidak memuat isi data; `id` dipantulkan paling panjang 64 karakter.

Server memperbarui `terakhir_sinkron` pengguna dengan `waktu_server` saat sinkron sukses. Kesalahan database membatalkan seluruh permintaan (500) tanpa ada yang tersimpan; HP cukup mengulang.

### Endpoint admin: aturan bersama

- Semua endpoint `/admin/*` butuh access token peran `admin`: tanpa token 401, peran `pengguna` 403. Pesan galat umum.
- Semua **hanya membaca** (GET). Metode lain ke alamat admin dibalas 404 `TIDAK_DITEMUKAN`, sehingga admin tidak bisa mengubah jadwal atau log pengguna (docs/07). `/sinkron` menolak peran admin (403).
- Yang dilaporkan hanya akun peran `pengguna`, termasuk akun nonaktif (`aktif` = false). Akun admin tidak pernah muncul; id admin dibalas 404.
- Balasan tidak pernah memuat `kata_sandi_hash`, refresh token, atau kolom persetujuan.
- Daftar kejadian mengikuti `docs/02-fitur-dan-alur.md`: satu kejadian **mingguan** pada `hari_minggu` jadwal, atau satu kejadian **harian** pada setiap hari haid yang dihitung (tanggal dalam periode yang tidak dihapus, periode terbuka sampai hari ini WIB, dan tidak sebelum tanggal WIB dari `dibuat_pada` periode), yang menggantikan kejadian mingguan hari itu. Jadwal tanpa `hari_minggu` hanya punya kejadian harian saat haid. Log pada tanggal yang bukan kejadian tidak dihitung.
- Status dihitung saat dibaca, tidak disimpan. Batas jam jadwal + toleransi (`TOLERANSI_TERLEWAT`, bawaan 3 jam) pada zona jadwal, berlaku walau jatuh di hari berikutnya; tepat di batas masih `belum`. Jadwal yang dihapus (`dihapus_pada` terisi) diabaikan seluruhnya, sama dengan Riwayat di aplikasi.
- "Hari ini" dihitung per jadwal pada zonanya. Parameter tanggal yang kosong berarti hari ini pada WIB.
- `kepatuhan_persen` = diminum / (diminum + dilewati + terlewat) x 100, dibulatkan satu angka di belakang koma; `null` bila pembaginya 0. Jumlah per status ikut dikirim agar angka bisa dicek ulang.
- `belum_sinkron` bernilai `true` bila `terakhir_sinkron` kosong (belum pernah sinkron) atau lebih dari 24 jam yang lalu.
- Tanggal memakai `YYYY-MM-DD`. Format salah, `dari` setelah `sampai`, atau angka halaman tidak sah: 400 `VALIDASI_GAGAL` dengan `rincian`.

### GET /admin/ringkasan

Parameter: `tanggal` (bawaan hari ini, WIB). Tanggal dibaca pada zona tiap jadwal; tanggal yang belum tiba di zona jadwal tidak dihitung.

Balasan:
```json
{
  "tanggal": "2026-12-04",
  "kejadian": { "diminum": 18, "dilewati": 1, "belum": 4, "terlewat": 3 },
  "jumlah_pengguna": 20,
  "belum_sinkron_24_jam": 2,
  "sedang_haid": 3,
  "periode_haid_tercatat": 41
}
```
Angka dihitung per **kejadian jadwal**, bukan per pengguna. `jumlah_pengguna` adalah semua akun peran `pengguna`; `belum_sinkron_24_jam` termasuk yang belum pernah sinkron. `sedang_haid` adalah jumlah pengguna yang sedang haid **pada `tanggal`** (aturan di bawah); `periode_haid_tercatat` adalah semua periode haid yang tidak dihapus milik akun peran `pengguna`, tidak bergantung pada `tanggal`.

**Sedang haid pada tanggal T**: ada periode yang tidak dihapus dengan `mulai <= T` dan (`selesai` kosong atau `selesai >= T`); hari `selesai` ikut dihitung. `haid_hari_ke` = T - `mulai` + 1. Periode terbuka yang lupa ditutup tetap dihitung sedang haid, sehingga `haid_hari_ke` bisa lebih dari 31 (tanda bagi peneliti untuk menghubungi responden). Untuk daftar dan rincian pengguna, T = hari ini WIB. Hari haid yang dihitung mengubah daftar kejadian (lihat aturan bersama di atas).

### GET /admin/pengguna

Parameter:
- `cari`: dicari di nama dan kode responden (tanpa membedakan huruf besar kecil) dan di nomor HP; paling panjang 100 karakter. Tanda `%` dan `_` dicari apa adanya. Untuk nomor, spasi dan tanda hubung diabaikan; awalan `08` dicari sebagai `+628` (awal nomor), angka lain dicari di bagian mana pun (`0002`, `62857`, `+62857`). Teks yang memuat huruf tidak dicocokkan ke nomor. Email tidak dicari lagi.
- `halaman` (bawaan 1) dan `per_halaman` (bawaan 20, paling banyak 100). Halaman di luar jumlah data menghasilkan `data` kosong.
- `dari` dan `sampai`: rentang kepatuhan. Bawaan sejak awal sampai hari ini.
- `sedang_haid`: `true` hanya pengguna yang sedang haid hari ini (WIB), `false` hanya yang tidak. Kosong: tanpa saringan. Nilai lain: 400 dengan rincian `sedang_haid`. Bisa digabung dengan `cari`; `total` ikut tersaring.

Urutan menurut nama (tanpa membedakan huruf besar kecil). Balasan:
```json
{
  "data": [
    { "id": "…", "nama": "Contoh", "nomor_hp": "+6281234567890", "kode_responden": "R-001",
      "aktif": true, "dibuat_pada": "2026-12-01T03:00:00Z",
      "terakhir_sinkron": "2026-12-04T06:00:00Z", "belum_sinkron": false,
      "status_hari_ini": "belum",
      "hari_ini": { "diminum": 1, "dilewati": 0, "belum": 1, "terlewat": 0 },
      "kepatuhan": { "diminum": 25, "dilewati": 1, "belum": 1, "terlewat": 3 },
      "kepatuhan_persen": 86.2,
      "sedang_haid": true, "haid_hari_ke": 3 }
  ],
  "halaman": 1, "per_halaman": 20, "total": 20, "dari": null, "sampai": null
}
```
`nomor_hp` dikirim lengkap (E.164); penyamaran di daftar dilakukan website admin. `null` untuk akun lama tanpa nomor. `status_hari_ini` adalah status terburuk kejadian hari ini: terlewat, lalu belum, dilewati, diminum (sama dengan kalender aplikasi). `null` bila hari ini tidak ada kejadian. Dengan `terakhir_sinkron` dan `belum_sinkron`, admin bisa membedakan "belum minum" dari "data belum masuk". `haid_hari_ke` bernilai `null` bila `sedang_haid` `false`.

### GET /admin/pengguna/{id}

Balasan: `{ "pengguna": { …sama dengan satu baris daftar, kepatuhan sejak awal… }, "jadwal": [ …semua jadwal, termasuk yang ditutup dan dihapus, bentuk sama dengan /sinkron… ], "periode_haid": [ { "mulai": "2026-12-03", "selesai": null, "lama_hari": null }, { "mulai": "2026-11-01", "selesai": "2026-11-05", "lama_hari": 5 } ] }`. `periode_haid` hanya memuat periode yang tidak dihapus, terbaru lebih dulu, dan hanya tanggal: tanpa `id`, waktu pencatatan, atau `pernah_haid`. `lama_hari` = `selesai` - `mulai` + 1, `null` untuk periode yang masih berjalan. `[]` bila tidak ada. Id tidak ada, bukan UUID, atau milik admin: 404 `TIDAK_DITEMUKAN`.

### GET /admin/pengguna/{id}/riwayat

Parameter: `dari` dan `sampai`. Bawaan: 30 hari sampai hari ini (WIB). Rentang paling panjang 366 hari.

Balasan:
```json
{
  "pengguna_id": "…", "dari": "2026-11-06", "sampai": "2026-12-05",
  "kejadian": [ { "tanggal": "2026-12-01", "jam": "07:00", "zona_waktu": "Asia/Jakarta",
                  "jadwal_id": "…", "status": "diminum", "jenis": "mingguan" } ],
  "log_minum": [ { "id": "…", "jadwal_id": "…", "tanggal_terjadwal": "…", "status": "…",
                   "jumlah_tunda": 0, "dikonfirmasi_pada": "…" } ],
  "jumlah": { "diminum": 25, "dilewati": 1, "belum": 1, "terlewat": 3 },
  "kepatuhan_persen": 86.2
}
```
`kejadian` urut menurut tanggal lalu jam. `jenis` adalah `mingguan` atau `harian` (hari haid yang dihitung). `log_minum` adalah log mentah pada rentang itu, termasuk log untuk jadwal yang sudah dihapus dan log pada tanggal yang bukan kejadian (keduanya tidak ikut dihitung).

### GET /admin/kepatuhan

Kepatuhan keseluruhan semua pengguna. Parameter `dari` dan `sampai`, bawaan sejak awal sampai hari ini. Dihitung dari gabungan kejadian: total diminum semua pengguna dibagi total diminum + dilewati + terlewat.

Balasan:
```json
{ "dari": null, "sampai": null,
  "kejadian": { "diminum": 120, "dilewati": 4, "belum": 6, "terlewat": 20 },
  "kepatuhan_persen": 83.3, "jumlah_pengguna": 18 }
```
`jumlah_pengguna` adalah pengguna yang punya minimal satu kejadian terhitung pada rentang itu.

## Batas permintaan

| Endpoint | Batas |
|---|---|
| `/auth/masuk` dan `/auth/daftar` | 10 per menit per alamat IP |
| Endpoint bertoken | 120 per menit per pengguna |
| `/auth/segarkan`, `/auth/keluar`, `/kesehatan` | Tidak dibatasi |

Melewati batas dibalas 429 `TERLALU_BANYAK_PERCOBAAN` dengan header `Retry-After` (detik). Batas `/auth/masuk` dan `/auth/daftar` dihitung bersama.

## CORS

Di produksi website admin dan API berada di satu domain lewat Caddy (`/api/*` diteruskan ke API), sehingga tidak butuh CORS. Aplikasi Android tidak terpengaruh CORS.

Untuk uji lokal, variabel `CORS_ALLOWED_ORIGIN` boleh diisi **satu** origin persis, misalnya `http://192.0.2.5:5500`. Kosong berarti CORS mati. Nilai `*`, jalur, query, atau beberapa origin ditolak saat server dinyalakan. Bila origin permintaan sama persis:

| Header | Nilai |
|---|---|
| `Access-Control-Allow-Origin` | origin itu |
| `Access-Control-Expose-Headers` | `Retry-After` (agar website membaca jeda dari balasan 429) |
| `Vary` | `Origin` (dipasang untuk semua permintaan selama CORS aktif) |

Preflight (`OPTIONS` dengan `Access-Control-Request-Method`) dari origin itu dibalas 204 dengan `Access-Control-Allow-Methods: GET, POST`, `Access-Control-Allow-Headers: Authorization, Content-Type`, dan `Access-Control-Max-Age: 600`. Tanpa `Access-Control-Allow-Credentials` karena tidak ada cookie. Origin lain tidak mendapat header CORS apa pun dan diteruskan ke router seperti biasa. Token dan peran tetap diperiksa; CORS bukan pengganti hak akses.
