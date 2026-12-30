# Aplikasi Android SIPUTRI

Aplikasi Flutter untuk pengguna: pengingat minum TTD, pencatatan, kalender haid, rekap, edukasi, dan kuis. Semua data dibaca dan ditulis ke database lokal dulu, lalu dikirim ke server saat ada internet.

## Struktur

| Folder | Isi |
|---|---|
| `lib/core/` | Tema, teks bahasa Indonesia, konfigurasi, aturan status dan kejadian |
| `lib/data/local/` | Tabel dan akses database lokal (drift) |
| `lib/data/remote/` | Klien API (dio) |
| `lib/data/sync/` | Antrean kirim dan sinkronisasi |
| `lib/notifications/` | Penjadwalan pengingat dan tombol notifikasi |
| `lib/features/` | Halaman per fitur |
| `test/` | Tes unit dan tes tampilan |

## Menjalankan

```powershell
cd app
flutter pub get
flutter run --dart-define=API_BASE_URL=http://<IP komputer>:8080
```

HTTP hanya diterima pada mode debug. Versi rilis wajib HTTPS:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://<domain API>
```

## Memeriksa

```powershell
flutter analyze
flutter test
```

Setelah mengubah `lib/data/local/tabel.dart`, buat ulang kode drift dengan `dart run build_runner build`. Berkas `*.g.dart` ikut disimpan di Git dan tidak diubah dengan tangan.
