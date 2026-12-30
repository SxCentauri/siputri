# 03. Arsitektur

## Gambaran

```
HP pengguna (Flutter)  ──HTTPS──►  API Go  ──►  PostgreSQL
  ├─ notifikasi lokal               ▲
  ├─ database lokal (drift)         │
  └─ antrean kirim (outbox)         │
                                    │
Website admin (HTML/JS) ──HTTPS─────┘
```

Aturan dasar:
- HP dan website hanya berbicara dengan API. Tidak ada yang membuka database langsung.
- Pengingat dijalankan oleh HP, tidak ada penjadwal di server.
- Server boleh sesekali tidak aktif tanpa merusak pengingat. Yang tertunda hanya sinkronisasi.

## Komponen

| Komponen | Tugas |
|---|---|
| Aplikasi Flutter | Tampilan, notifikasi lokal, penyimpanan lokal, sinkronisasi |
| API Go | Login, hak akses, penyimpanan data, perhitungan status dan ringkasan |
| PostgreSQL | Penyimpanan data tetap |
| Website admin | Menampilkan ringkasan dan riwayat dengan memanggil API |

## Teknologi

| Bagian | Pilihan |
|---|---|
| Aplikasi | Flutter, target Android |
| State management | Riverpod |
| Database lokal | drift (SQLite) |
| HTTP klien | dio |
| Notifikasi | flutter_local_notifications dan timezone |
| Penyimpanan token | flutter_secure_storage |
| Backend | Go dengan chi, pgx, golang-migrate |
| Database | PostgreSQL 18 |
| Website admin | HTML, CSS, JavaScript biasa |

## Sinkronisasi offline-first

Prinsip: **catat dulu di HP, kirim belakangan.**

1. Setiap jadwal dan log minum diberi ID unik (UUID) **di HP**, saat dibuat. Server tidak membuat ID untuk data ini.
2. Perubahan ditulis ke database lokal dan masuk antrean kirim (outbox).
3. Saat ada internet, aplikasi memanggil `POST /sinkron` membawa isi antrean, lalu menerima perubahan dari server.
4. Server memakai ID itu untuk upsert, sehingga mengirim ulang data yang sama tidak membuat duplikat.
5. Antrean dihapus hanya setelah server membalas sukses.

Aturan konflik:
- **Log minum:** unik per (`jadwal_id`, `tanggal_terjadwal`). Jika sudah ada log dengan ID berbeda untuk kombinasi yang sama, server mempertahankan yang sudah ada dan mengembalikannya ke HP. Log yang sudah tersimpan tidak pernah diubah.
- **Jadwal:** perubahan terakhir menang berdasarkan `diperbarui_pada`, hanya untuk `tanggal_selesai` dan `dihapus_pada`. Jam, tanggal mulai, dan zona tidak bisa diubah.
- **Sejak:** server membalas data yang diterimanya setelah `sejak` menurut jam database, bukan jam HP. Rincian di `docs/05-api.md`.
- **Waktu:** server menyimpan waktu dalam UTC (`timestamptz`). HP menyertakan waktu konfirmasi dengan zona waktu.

Kapan sinkron berjalan: saat aplikasi dibuka atau setelah masuk, 2 detik setelah perubahan terakhir di antrean, saat aplikasi kembali ke depan, saat koneksi kembali, setelah tombol notifikasi ditekan selagi aplikasi hidup, tiap 5 menit selama aplikasi di depan bila ada yang siap dikirim, dan lewat tombol "Coba kirim lagi" di Profil yang hanya tampil setelah tiga kegagalan berturut-turut. Kiriman yang gagal diulang setelah 15 detik, 1 menit, 5 menit, lalu tiap 15 menit; keluar membatalkannya. Hanya satu pengiriman aktif pada satu waktu. Saat aplikasi tertutup, tombol di notifikasi mencoba mengirim satu kali; bila gagal, data terkirim ketika aplikasi dibuka lagi. Penyegaran token dikunci agar aplikasi dan isolate notifikasi bergantian. Antrean dikirim paling banyak 500 item per jenis per permintaan; item yang ditolak ditangani per alasan. Setelah sukses, server memperbarui `terakhir_sinkron` pengguna.

## Pengingat di HP

- Aplikasi menjadwalkan notifikasi untuk **jendela 14 hari ke depan**, bukan selamanya.
- Jadwal notifikasi dihitung ulang setiap aplikasi dibuka dan setiap kali jadwal berubah. Pengingat yang masih tampil tetapi jadwalnya sudah diubah atau dihapus ikut ditutup.
- ID notifikasi dibuat deterministik dari (`jadwal_id`, tanggal), agar bisa dibatalkan dan dijadwalkan ulang tanpa ganda.
- Tombol aksi di notifikasi menulis ke database lokal, lalu mengantre pengiriman. Tombol diproses di isolate latar belakang dengan koneksi database sendiri (mode WAL), lalu mengabari aplikasi bila masih hidup, atau mengirim sendiri satu kali bila aplikasi tertutup.
- Risiko yang harus diuji di HP asli: izin notifikasi, izin alarm tepat waktu, mode hemat baterai, dan HP dihidupkan ulang.

## Perhitungan status di server

Status `belum`, `terlewat`, dan angka kepatuhan **dihitung di server** dari jadwal dan log, mengikuti aturan di `docs/02-fitur-dan-alur.md`. Dengan begitu admin tetap melihat status pengguna yang tidak membuka aplikasi.

## Struktur kode

```
backend/
├── cmd/api/                 titik masuk server
├── cmd/buat-admin/          perintah membuat akun admin
├── cmd/atur-sandi/          perintah mengganti kata sandi akun
├── internal/
│   ├── handler/             menerima permintaan HTTP
│   ├── service/             logika, termasuk perhitungan status
│   ├── repository/          akses database
│   ├── middleware/          autentikasi, peran, batas permintaan, CORS
│   ├── token/               access token dan refresh token
│   ├── balasan/             format balasan JSON dan galat
│   ├── config/              pengaturan dari environment
│   └── ujidb/               pembantu tes database
└── migrations/              berkas migrasi SQL

app/lib/
├── main.dart
├── core/                    tema, konfigurasi, teks
├── data/local/              drift
├── data/remote/             dio dan klien API
├── data/sync/               antrean kirim dan sinkronisasi
├── notifications/           penjadwalan dan penanganan aksi
└── features/                beranda, auth, jadwal, haid, riwayat, edukasi, panduan, bantuan, profil

web-admin/
├── index.html               satu-satunya halaman
├── css/
├── fonts/
├── js/                      klien API, halaman, dan komponen
└── tes/                     tes dengan node --test
```

## Lingkungan

| Lingkungan | Tempat | Keterangan |
|---|---|---|
| Pengembangan | Komputer sendiri | PostgreSQL lokal |
| Produksi | Server (VPS) | Belum disiapkan |

Detail server ada di `docs/09-deploy.md`.
