# 08. Pengujian

## Tes otomatis

| Bagian | Perintah | Cakupan |
|---|---|---|
| Aplikasi | `cd app; flutter analyze; flutter test` | Aturan status dan kejadian, jendela pengingat 14 hari, antrean dan sinkronisasi (server tiruan), migrasi database lokal, tampilan termasuk huruf sistem 130%, gerak, dan area sentuh |
| Backend | `cd backend; go vet ./...; go test ./...` | Autentikasi, hak akses, sinkronisasi, perhitungan status dan kepatuhan, konfigurasi, CORS, pembatas permintaan |
| Website admin | `cd web-admin; node --test "tes/*.test.mjs"` | Klien API, penyegaran token, format, halaman dengan DOM tiruan, dan aturan keamanan (CSP, tanpa `innerHTML`) |

### Tes database backend

Tes yang memakai PostgreSQL hanya berjalan bila `TEST_DATABASE_URL` terisi, dan menolak database selain `siputri_test`. Tes ini menjalankan migrasi naik dan turun, jadi isi database itu akan terhapus. Tanpa variabel itu, tes dilewati.

### Kasus uji bersama

`docs/kasus-uji/kejadian-jadwal.json` dipakai tes Go dan tes Dart sekaligus, sehingga server dan aplikasi tidak bisa memakai aturan kejadian yang berbeda.

## Uji di HP Android

Pengingat bergantung pada sistem Android, jadi perlu dicoba di HP asli:

1. Pengingat berbunyi tepat waktu tanpa internet dan saat layar mati.
2. Tombol **Sudah minum** dan **Tunda 15 menit** bekerja saat aplikasi terbuka dan tertutup.
3. Pengingat tetap berbunyi setelah HP dihidupkan ulang.
4. Pengingat dengan mode hemat baterai aktif dan tidak aktif.
5. Mencatat tanpa internet, lalu menyambung lagi: data terkirim satu kali tanpa duplikat.
6. Mengganti jam: pengingat lama tertutup dan pengingat baru terjadwal.
7. Pembaca layar TalkBack, huruf sistem terbesar, dan Hapus animasi.

## Uji website admin

1. Akun pengguna biasa ditolak di halaman masuk admin dan di semua endpoint `/admin/*`.
2. Angka Ringkasan, Kepatuhan, dan riwayat cocok dengan data di database.
3. Data berubah sendiri dalam 30 detik selama tab terlihat.
4. Tampilan di layar HP (Android dan iPhone Safari) tidak meluber ke samping.
