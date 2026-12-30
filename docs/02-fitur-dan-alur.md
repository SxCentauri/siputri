# 02. Fitur dan Alur

Prioritas: **Inti** wajib ada sebelum pengambilan data. **Tambahan** dikerjakan jika waktu cukup.

## Fitur aplikasi pengguna

| ID | Fitur | Penjelasan | Prioritas | Selesai bila |
|---|---|---|---|---|
| F-01 | Daftar dan masuk | Membuat akun dengan nama, nomor HP, kata sandi, dan persetujuan responden; masuk dengan nomor HP dan kata sandi | Inti | Akun dibuat, bisa masuk dan keluar, persetujuan tersimpan |
| F-02 | Jadwal minum | Menentukan hari minum mingguan, jam minum, dan tanggal mulai | Inti | Jadwal tersimpan di HP dan terkirim ke server |
| F-03 | Pengingat | Notifikasi lokal pada jam jadwal: seminggu sekali pada hari minum, setiap hari selama haid | Inti | Berbunyi tepat waktu di HP asli, tanpa internet, setelah HP dihidupkan ulang |
| F-04 | Tombol Sudah minum dan Tunda | Dapat ditekan dari notifikasi tanpa membuka aplikasi | Inti | Catatan tersimpan dengan benar dari notifikasi dan dari dalam aplikasi |
| F-05 | Riwayat dan kalender | Hari berstatus diminum, dilewati, terlewat, dan belum | Inti | Kalender cocok dengan data di server |
| F-06 | Sinkronisasi | Mengirim catatan ke server dan mengambil perubahan | Inti | Data offline terkirim setelah ada internet, tanpa duplikat |
| F-07 | Bantuan pengaturan HP | Petunjuk mematikan hemat baterai dan mengizinkan notifikasi | Inti | Halaman bantuan tersedia dan mudah dibuka |
| F-08 | Tips minum tablet | Saran singkat. Isinya diperiksa tenaga kesehatan | Tambahan | Isi sudah disetujui pemeriksa |
| F-09 | Pengingat stok | Peringatan saat tablet hampir habis | Tambahan | Pengguna bisa mengisi jumlah stok dan menerima peringatan |
| F-10 | Hari berturut-turut | Jumlah hari rutin berturut-turut di beranda | Tambahan | Hitungan cocok dengan riwayat |

## Fitur website admin

| ID | Fitur | Penjelasan | Prioritas | Selesai bila |
|---|---|---|---|---|
| A-01 | Masuk khusus admin | Akun admin dibuat pengembang, bukan lewat pendaftaran umum | Inti | Pengguna biasa tidak bisa membuka halaman atau endpoint admin |
| A-02 | Ringkasan hari ini | Jumlah kejadian diminum, belum, dan terlewat | Inti | Angka cocok dengan data mentah |
| A-03 | Daftar pengguna | Nama atau kode responden, status terbaru, pencarian | Inti | Daftar dan pencarian berfungsi di layar iPhone |
| A-04 | Riwayat per pengguna | Catatan harian dan persentase kepatuhan | Inti | Rentang tanggal bisa dipilih |
| A-05 | Waktu terakhir sinkron | Ditampilkan di daftar dan di rincian pengguna | Inti | Tanda khusus muncul jika lebih dari 24 jam |
| A-06 | Unduh laporan | Data dalam bentuk tabel (CSV) | Tambahan | File terbuka benar di Excel |

## Halaman aplikasi

| Halaman | Isi |
|---|---|
| Beranda | Pengingat berikutnya, jadwal hari ini, tombol besar Sudah minum, kalender haid |
| Jadwal | Hari dan jam minum, tiga kejadian berikutnya |
| Rekap | Kepatuhan minggu ini, kalender bulanan, dan rincian per hari |
| Bantuan | Petunjuk pengaturan HP |
| Edukasi | Materi anemia dan TTD, serta kuis |
| Profil | Data akun, Panduan penggunaan, Bantuan, keluar |
| Panduan penggunaan | Lima layar geser yang tampil sekali per akun setelah masuk, sebelum Beranda, lalu izin notifikasi dan tawaran mengatur jadwal. Bisa dibuka lagi dari Profil |

## Alur harian

1. Pada jam jadwal, HP menampilkan notifikasi dengan tombol **Sudah minum** dan **Tunda**.
2. Jika **Sudah minum** ditekan: log `diminum` disimpan di HP beserta waktu konfirmasi.
3. Jika **Tunda** ditekan: pengingat muncul lagi sesudah 15 menit, `jumlah_tunda` bertambah. Maksimal 3 kali.
4. Status `dilewati` didukung database dan API, tetapi aplikasi belum punya tombol untuk melewati dosis.
5. Jika tidak ada tindakan sama sekali: tidak ada log. Server menyimpulkan status dari ketiadaan log.
6. Saat ada internet, aplikasi menyinkronkan catatan ke server.
7. Admin melihat hasilnya di website.

## Kejadian jadwal

Kejadian adalah satu tablet yang dijadwalkan pada satu tanggal. Pada tanggal d untuk satu jadwal aktif:

1. Bila d hari haid yang dihitung: **satu kejadian harian** pada jam jadwal, menggantikan kejadian mingguan.
2. Selain itu, bila hari d sama dengan `hari_minggu` jadwal (1 Senin sampai 7 Minggu) dan d di dalam masa berlaku jadwal: **satu kejadian mingguan**.
3. Selain itu: tidak ada kejadian.

Hari haid yang dihitung: tanggal di dalam periode haid yang tidak dihapus (mulai sampai selesai, termasuk keduanya; periode terbuka sampai hari ini WIB) dan tidak sebelum tanggal pencatatan (tanggal WIB saat "Saya sedang haid" ditekan, `dibuat_pada`). Haid yang dicatat mundur tidak membuat hari sebelum pencatatan menjadi kejadian harian atau terlewat; kejadian mingguan pada hari itu tetap ada. Tidak ada batas jumlah hari harian; batas 31 hari per periode tetap. Jam HP tidak diperiksa server.

Tanpa jadwal aktif tidak ada kejadian, juga saat haid. Jadwal lama tanpa `hari_minggu` tidak punya kejadian mingguan, tetapi tetap punya kejadian harian saat haid. Log pada tanggal yang bukan kejadian tetap disimpan tetapi tidak dihitung.

## Aturan status

Status satu kejadian jadwal pada satu tanggal ditentukan sebagai berikut. Waktu dihitung pada zona waktu jadwal.

| Kondisi | Status |
|---|---|
| Ada log berstatus `diminum` | diminum |
| Ada log berstatus `dilewati` | dilewati |
| Tidak ada log dan sekarang sudah melewati jam jadwal ditambah toleransi | terlewat |
| Tidak ada log dan belum melewati batas itu | belum |
| Tanggal belum tiba | tidak dihitung |

Batas (jam jadwal + toleransi) berlaku walau jatuh di hari berikutnya. Contoh: jadwal 22:00 dengan toleransi 3 jam masih `belum` pada pukul 00:30 esok harinya, dan baru `terlewat` setelah 01:00. Tepat di batas masih `belum`.

Toleransi awal: **3 jam** setelah jam jadwal. Nilainya bisa diubah lewat `TOLERANSI_TERLEWAT` di backend.

Kepatuhan = jumlah kejadian `diminum` dibagi jumlah kejadian yang sudah dihitung (diminum, dilewati, terlewat), dalam rentang yang dipilih. Kejadian berstatus `belum` tidak masuk pembagi.

## Aturan jadwal

- Mengubah **jam** atau **hari minum** jadwal berarti menutup jadwal lama (mengisi `tanggal_selesai` dengan kemarin) dan membuat jadwal baru. Ini menjaga riwayat tetap benar. Jika jadwal lama baru mulai hari ini atau nanti, jadwal lama dihapus lunak dan jadwal baru memakai `tanggal_mulai` yang sama.
- Hitungan tunda sebelum log dicatat disimpan di tabel lokal `tunda` di HP, lalu disalin ke `log_minum.jumlah_tunda`.
- Mematikan pengingat berarti menutup jadwal. Menyalakan lagi berarti membuat jadwal baru.
- Setiap pengguna punya **satu jadwal aktif**: satu hari minum dan satu jam. Aplikasi tidak menawarkan tambah jadwal bila sudah ada satu. Pengguna lama yang punya lebih dari satu jadwal aktif, atau jadwal tanpa hari, diminta memilih hari dan jam lewat kartu di Beranda; satu jadwal dipertahankan dan yang lain ditutup kemarin. Data lama yang belum diubah tetap dihitung per jadwal. Dua jadwal aktif tetap tidak boleh memiliki jam yang sama.
- Jadwal baru selalu mulai hari ini.

## Status "belum sinkron"

Jika `terakhir_sinkron` pengguna lebih dari 24 jam yang lalu, admin melihat tanda "belum sinkron" di samping nama. Artinya data mungkin belum sampai, bukan berarti pengguna tidak minum.
