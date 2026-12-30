# 04. Database

PostgreSQL 18. Semua nama tabel dan kolom memakai huruf kecil dengan garis bawah (`snake_case`) dan bahasa Indonesia sesuai glosarium di `docs/01-ringkasan-proyek.md`.

## Hubungan antar tabel

```
pengguna 1 ──── * jadwal 1 ──── * log_minum
    │                                  ▲
    ├──── * log_minum ─────────────────┘
    ├──── * periode_haid
    └──── * refresh_token
```

Satu pengguna punya banyak jadwal. Satu jadwal punya banyak log minum (satu per tanggal). Log minum juga menyimpan `pengguna_id` agar pencarian per pengguna cepat.

## Tabel `pengguna`

| Kolom | Tipe | Aturan |
|---|---|---|
| id | uuid | Kunci utama, bawaan `gen_random_uuid()` |
| nama | text | Wajib. Boleh inisial |
| nomor_hp | text | Pengenal akun untuk masuk. Unik. Bentuk E.164 `+628…` (9 sampai 12 angka sesudah `+62`), dinormalkan server dan dijaga `CHECK`. Boleh kosong hanya untuk akun yang dibuat sebelum migrasi `000006`; kode selalu mengisinya |
| email | text | **Tidak dipakai lagi** sejak migrasi `000006`. Boleh kosong; akun baru tidak mengisinya. Indeks unik `lower(email)` masih ada. Kolom ini dihapus dengan migrasi terpisah sebelum rilis produksi |
| kata_sandi_hash | text | Wajib. Hasil bcrypt, bukan kata sandi asli |
| peran | text | `pengguna` atau `admin`. Bawaan `pengguna` |
| kode_responden | text | Opsional dan unik. Kode samaran untuk laporan |
| persetujuan_pada | timestamptz | Waktu pengguna menyetujui lembar persetujuan |
| versi_persetujuan | text | Versi teks persetujuan yang disetujui |
| terakhir_sinkron | timestamptz | Waktu server terakhir menerima sinkron dari pengguna |
| aktif | boolean | Bawaan `true`. `false` berarti tidak bisa masuk |
| dibuat_pada | timestamptz | Bawaan `now()` |
| diperbarui_pada | timestamptz | Bawaan `now()` |
| pernah_haid | boolean | Jawaban "Sudah pernah haid?". `NULL` = belum dijawab (migrasi `000007`) |
| pernah_haid_diperbarui_pada | timestamptz | Waktu jawaban diubah menurut jam HP, untuk aturan terbaru menang di `/sinkron`. `NULL` bila belum pernah dikirim |

## Tabel `jadwal`

| Kolom | Tipe | Aturan |
|---|---|---|
| id | uuid | Kunci utama. **Dibuat di HP** |
| pengguna_id | uuid | Wajib. Mengacu ke `pengguna`, hapus berantai |
| jam | time | Wajib. Jam minum, misalnya 07:00 |
| zona_waktu | text | Wajib. Bawaan `Asia/Jakarta`. Nama zona IANA. Aplikasi mengisinya dengan zona HP saat jadwal dibuat |
| hari_minggu | smallint | Boleh kosong. Hari minum mingguan, 1 (Senin) sampai 7 (Minggu), `CHECK` 1 sampai 7. Kosong untuk jadwal lama (tidak ada kejadian mingguan, hanya harian saat haid). Tidak boleh diubah; mengganti hari berarti jadwal baru. Migrasi `000008` |
| tanggal_mulai | date | Wajib |
| tanggal_selesai | date | Kosong berarti masih berjalan |
| dihapus_pada | timestamptz | Penghapusan lunak, agar sinkronisasi bisa menyebarkan penghapusan |
| dibuat_pada | timestamptz | Bawaan `now()` |
| diperbarui_pada | timestamptz | Bawaan `now()`, dipakai untuk aturan konflik |
| diterima_server_pada | timestamptz | Wajib, bawaan `now()`. Waktu server terakhir menerima perubahan jadwal ini; dipakai `sejak` pada `/sinkron` (migrasi 000005) |

Aturan: pasangan (`id`, `pengguna_id`) unik agar bisa dirujuk `log_minum`. `jam`, `tanggal_mulai`, dan `zona_waktu` tidak diubah setelah dibuat; `/sinkron` menolak perubahannya. Mengubah jam berarti menutup jadwal lama dan membuat jadwal baru (lihat `docs/02-fitur-dan-alur.md`).

## Tabel `log_minum`

| Kolom | Tipe | Aturan |
|---|---|---|
| id | uuid | Kunci utama. **Dibuat di HP** |
| pengguna_id | uuid | Wajib. Mengacu ke `pengguna` |
| jadwal_id | uuid | Wajib. Mengacu ke `jadwal` milik pengguna yang sama: kunci asing gabungan (`jadwal_id`, `pengguna_id`) ke `jadwal (id, pengguna_id)`, hapus berantai |
| tanggal_terjadwal | date | Wajib. Tanggal kejadian pada zona waktu jadwal |
| status | text | `diminum` atau `dilewati` |
| jumlah_tunda | integer | Bawaan 0. Antara 0 dan 3 |
| dikonfirmasi_pada | timestamptz | Wajib. Waktu pengguna menekan tombol |
| diterima_server_pada | timestamptz | Bawaan `now()` |

Aturan unik: (`jadwal_id`, `tanggal_terjadwal`) tidak boleh kembar.

Indeks untuk `/sinkron` (migrasi 000005): (`pengguna_id`, `diterima_server_pada`) pada `jadwal` dan pada `log_minum`.

Status `belum` dan `terlewat` **tidak disimpan**. Keduanya dihitung dari ketiadaan log (lihat `docs/02-fitur-dan-alur.md`).

## Tabel `periode_haid`

Data kesehatan yang sensitif. Hanya tanggal yang disimpan: tanpa gejala, jumlah darah, catatan bebas, atau lokasi. Migrasi `000007`.

| Kolom | Tipe | Aturan |
|---|---|---|
| id | uuid | Kunci utama. **Dibuat di HP**, dipakai untuk idempotensi |
| pengguna_id | uuid | Wajib. Mengacu ke `pengguna`, hapus berantai |
| mulai | date | Wajib. Tanggal lokal pengguna (bukan waktu, agar tidak bergeser zona) |
| selesai | date | Hari terakhir haid, ikut dihitung. Kosong berarti masih berjalan |
| dihapus_pada | timestamptz | Penghapusan lunak untuk membatalkan salah tekan. Final: periode yang dihapus tidak bisa dihidupkan lagi |
| dibuat_pada | timestamptz | Dari HP. Tidak berubah setelah tersimpan |
| diperbarui_pada | timestamptz | Dari HP, dipakai aturan terbaru menang |
| diterima_server_pada | timestamptz | Wajib, bawaan `now()`. Waktu server terakhir menerima perubahan; dipakai `sejak` pada `/sinkron` (sama dengan jadwal) |

Aturan:
- `CHECK`: `selesai >= mulai`, dan `selesai - mulai <= 30` (paling lama 31 hari, mulai dan selesai ikut dihitung).
- Indeks unik parsial `periode_haid_satu_terbuka` pada `pengguna_id` `WHERE selesai IS NULL AND dihapus_pada IS NULL`: satu periode terbuka per pengguna.
- Periode milik satu pengguna yang tidak dihapus tidak boleh tumpang tindih (rentang tanggal inklusif; periode terbuka berlanjut tanpa batas). Dijaga pemicu `periode_haid_tidak_tumpang_tindih` (fungsi PL/pgSQL `periode_haid_cegah_tumpang_tindih`, SQLSTATE `23P01`) karena batasan `EXCLUDE` untuk kolom uuid butuh ekstensi `btree_gist`. `/sinkron` sudah memeriksanya lebih dulu; pemicu adalah pengaman terakhir.
- Indeks (`pengguna_id`, `diterima_server_pada`) untuk `/sinkron` dan (`pengguna_id`, `mulai`) untuk laporan admin.

## Tabel `refresh_token`

| Kolom | Tipe | Aturan |
|---|---|---|
| id | uuid | Kunci utama |
| pengguna_id | uuid | Wajib. Mengacu ke `pengguna`, hapus berantai |
| token_hash | text | Wajib dan unik. Hash token, bukan token asli |
| kedaluwarsa_pada | timestamptz | Wajib |
| dicabut_pada | timestamptz | Terisi saat keluar atau token diganti |
| dibuat_pada | timestamptz | Bawaan `now()` |

## Daftar migrasi

Berkas di `backend/migrations/` adalah acuan yang berlaku.

| Migrasi | Isi |
|---|---|
| `000001` sampai `000004` | Tabel `pengguna`, `jadwal`, `log_minum`, dan `refresh_token` |
| `000005` | Kolom `jadwal.diterima_server_pada` dan indeks perubahan per pengguna untuk `/sinkron` |
| `000006` | Nomor HP sebagai pengenal akun: kolom `pengguna.nomor_hp`, `CHECK` format, indeks unik, `email` boleh NULL. Kolom `email` belum dihapus |
| `000007` | Kalender haid: tabel `periode_haid` beserta batasan, indeks, dan pemicu tumpang tindih; kolom `pengguna.pernah_haid` dan `pengguna.pernah_haid_diperbarui_pada`. Down menghapus tabel, fungsi, dan kedua kolom (`IF EXISTS`, aman di database bersih) |
| `000008` | Kolom `jadwal.hari_minggu` |

Migrasi turun `000006` mengisi email yang kosong dengan alamat pengganti `hp628…@nomor-hp.invalid` (domain `.invalid` tidak pernah ada, RFC 2606) supaya `NOT NULL` bisa dipasang lagi tanpa menghapus akun, lalu menghapus kolom `nomor_hp`.

**Langkah berikutnya (belum dibuat):** migrasi baru yang menghapus kolom `email` dan indeks `pengguna_email_unik`, dan menjadikan `nomor_hp` `NOT NULL` setelah semua akun lama punya nomor atau dihapus.

## Aturan migrasi

- Alat: golang-migrate. Berkas berada di `backend/migrations/`.
- Penamaan: `000001_buat_tabel_pengguna.up.sql` dan `000001_buat_tabel_pengguna.down.sql`. Nomor berurutan.
- Migrasi yang sudah dijalankan **tidak boleh diubah**. Buat migrasi baru.
- Setiap migrasi `up` punya pasangan `down` yang membalikkannya.
- Tes migrasi (`backend/internal/repository/migrasi_test.go`) menjalankan semua up, down, lalu up lagi, dan menguji batasan, hanya terhadap database `siputri_test` lewat `TEST_DATABASE_URL`. Tanpa variabel itu tes dilewati.
- Jangan menaruh data responden di berkas migrasi. Akun admin dibuat dengan perintah `cmd/buat-admin`, bukan lewat migrasi.

## Pengguna database

Satu pengguna database khusus untuk aplikasi (bukan `postgres`), dengan hak seperlunya pada database SIPUTRI saja. Detail ada di `docs/09-deploy.md`.
