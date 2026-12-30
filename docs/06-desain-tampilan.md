# 06. Desain Tampilan

Dokumen ini berisi token warna, ukuran, halaman, dan kalimat di layar aplikasi serta website admin.

## Desain visual aplikasi

| Nama di kode (`WarnaSiputri`) | Kode | Dipakai untuk |
|---|---|---|
| `dasar` | `#FFF7F6` | Latar halaman |
| `blush` | `#FDE8EB` | Latar lembut, segmen, pil navigasi aktif, garis pemisah |
| `garis` | `#F6C6D0` | Garis kartu dan pembatas hiasan |
| `garisIsian` | `#A86F80` | Garis kolom isian (kontras 3:1) |
| `berry` | `#B3204D` | Warna utama: tombol, teks aktif, kartu pengingat |
| `tinta` | `#3A1424` | Teks utama |
| `tinta2` | `#7A4A5A` | Teks kedua |
| `diminum` dan `diminumMuda` | `#17695A`, `#DDF1EC` | Status Sudah minum |
| `terlewat` dan `terlewatMuda` | `#9A5B00`, `#FCEBD0` | Status Terlewat |
| `latarLangit` dan `latarPersik` | `#E6F3FA`, `#FFEDE6` | Latar ilustrasi materi Edukasi saja |

Kontras (rumus WCAG): putih di atas berry 6,50; berry di atas latar 6,16; berry di atas blush 5,55; tinta di atas latar 15,23; tinta2 di atas latar 6,73 dan di atas blush 6,06; hijau status di atas latarnya 5,58; cokelat Terlewat di atas latarnya 4,63. Semua lolos untuk teks biasa. Garis kolom isian memakai `garisIsian` `#A86F80`: kontrasnya 4,00 di atas putih (latar kolom) dan 3,79 di atas latar halaman, lolos batas 3 untuk batas komponen. Warna `garis` `#F6C6D0` hanya 1,51, sehingga tetap dipakai untuk garis kartu dan pembatas hiasan saja.

| Status | Ikon | Tulisan | Tampilan |
|---|---|---|---|
| diminum | centang | Sudah minum | Lingkaran hijau, ikon putih |
| terlewat | jam | Terlewat | Lingkaran cokelat muda bergaris, ikon cokelat |
| belum | titik | Belum | Lingkaran putih bergaris berry |
| dilewati | garis | Dilewati | Lingkaran blush, ikon tinta2 |

Huruf: Bricolage Grotesque untuk judul dan angka besar, Figtree untuk isi. Keduanya terpasang sebagai aset di dalam aplikasi: Bricolage Grotesque 500 sampai 700 dan Figtree 400 sampai 700.

Lisensi huruf: keduanya berlisensi SIL Open Font License 1.1 (Bricolage Grotesque © 2022 The Bricolage Grotesque Project Authors; Figtree © 2022 The Figtree Project Authors). Teks lisensinya ada di `app/assets/fonts/OFL-BricolageGrotesque.txt` dan `OFL-Figtree.txt` dan didaftarkan sebagai aset di `app/pubspec.yaml`, sehingga ikut di dalam APK sesuai syarat OFL. Lisensi ini membolehkan huruf dipakai dan disebarkan bersama aplikasi tanpa biaya, tetapi berkas huruf tidak boleh dijual sendirian, dan versi huruf yang diubah tetap harus berlisensi OFL. Aplikasi memakai berkas huruf apa adanya.

Ukuran: area sentuh minimal 48 (tombol utama 56, baris menu 52 sampai 60, sel kalender minimal 48), kartu bersudut 24 dengan garis 1,5, tombol utama setinggi 56 bersudut 28. Layar diuji otomatis pada huruf sistem 130% di layar 360 x 690 dp tanpa luapan.

Halaman: Mulai, Masuk dan Daftar, Beranda, Tercatat, Jadwal, Rekap (Minggu ini dan Bulan ini), Edukasi (daftar materi, isi materi, daftar kuis, soal dan hasil kuis), Profil, dan Bantuan. Layar Edukasi memakai area sentuh 48 dp.

### Ikon SIPUTRI

Ikon dipakai apa adanya, tanpa diwarnai ulang atau dipotong.

| Tempat | Berkas dan aturan |
|---|---|
| Ikon peluncur Android | `ic_launcher.png`; ikon adaptif dengan latar `#FBB0C9` dan ikon di tengah |
| Ikon kecil notifikasi | Siluet putih `ic_stat_siputri`, warna aksen `#B3204D` |
| Layar pembuka bawaan | Latar `#FFF7F6`, ikon di tengah (Android 12 ke atas: ikon peluncur dari sistem). Tanpa teks |
| Masuk dan Daftar | `ikon-192.png` selebar 40 di samping tulisan SIPUTRI, label pembaca layar "Logo SIPUTRI". Layar Mulai tetap tetes vektor |
| Website admin | `favicon-32.png`, `ikon-192.png`, `apple-touch-icon.png` di `web-admin/aset/` |

## Halaman aplikasi

| Halaman | Isi dan catatan |
|---|---|
| Masuk dan daftar | Formulir sederhana: Nomor HP (papan ketik telepon, contoh `08xx xxxx xxxx`) dan kata sandi; daftar menambah nama. Kotak persetujuan responden yang wajib dicentang, dengan tautan membaca isinya. Pesan nomor salah muncul setelah kolom ditinggalkan atau tombol ditekan |
| Beranda | Jam minum berikutnya ("Hari ini", "Besok", atau hari dan tanggal), tombol besar **Sudah minum**, status hari ini. Kartu hari ini hanya tampil pada hari ada kejadian; hari lain menampilkan "Minum berikutnya: Kamis, 17 Desember". Pengguna lama tanpa hari minum atau dengan lebih dari satu jadwal aktif melihat kartu "Pilih hari minum TTD" (tujuh pilihan hari, jam, Simpan). Tanpa jadwal sama sekali, kartu pengingat menulis "Belum ada jadwal. Pilih hari dan jam minum TTD-mu." dengan tombol **Atur jadwal** (tinggi 56 dp) yang membuka formulir jadwal; teks kartu tidak menimpa hiasan tablet di kanan. "Pengingat berikutnya" melewati kejadian yang sudah dicatat. Di Kartu hari ini, kejadian semalam ditulis "23:56 kemarin" dalam satu baris ("kemarin" lebih kecil) dengan lencana status rata kanan |
| Kalender haid (Beranda) | Di bawah Kartu hari ini. Bila "Sudah pernah haid?" belum dijawab: kartu pertanyaan dengan Sudah, Belum, dan tombol tutup. Bila Belum: tidak ada apa pun. Bila Sudah: kartu kalender bulan ini dengan status tertulis ("Tidak sedang haid" atau "Sedang haid · hari ke-N" dan ikon tetes), sel haid berry dengan tetes putih, cincin hari ini, keterangan Haid dan Hari ini, lalu tombol "Saya sedang haid" (lembar bawah tanggal mulai) atau "Haid saya sudah selesai" (konfirmasi). Mulai hari ke-11, lembar "Apakah haidmu masih berlangsung?". Kartu hari ini menjadi "Jadwal hari ini · haid hari ke-N"; halaman Jadwal menampilkan kotak keterangan dan daftar "Jadwal minum berikutnya" dengan tanda "Saat haid". Pertanyaan "Sudah pernah haid?" juga ada di formulir Daftar, boleh dilewati |
| Jadwal | Satu jadwal aktif: "Hari minum TTD" dengan tujuh pilihan pilih-satu Sen Sel Rab Kam Jum Sab Min (minimal 48 dp, hari terpilih berwarna berry dengan tanda centang dan huruf tebal, pembaca layar menyebut "terpilih"), keterangan "Di luar haid, minum 1 tablet seminggu pada hari ini. Saat haid, minum 1 tablet setiap hari di jam yang sama.", baris jam (ketuk untuk ubah hari dan jam), tunda otomatis, lalu "Jadwal minum berikutnya" (tiga kejadian berikutnya dengan tanda Hari ini, Mingguan, atau Saat haid). Mengetuk hari hanya memilih; perubahan baru disimpan dengan tombol **Simpan hari minum** (aktif hanya bila hari berbeda dari yang tersimpan), sehingga mencoba beberapa hari tidak membuat jadwal baru. Bila hari ini sudah dicatat minum, muncul peringatan sebelum disimpan. Tombol tambah hanya saat belum ada jadwal; formulir jadwal baru wajib memilih hari. |
| Rekap | Cincin kepatuhan dan tujuh hari terakhir (Minggu ini); kalender bulanan dengan penanda status dan rincian per hari (Bulan ini) |
| Bantuan | Petunjuk pengaturan HP (hemat baterai, izin notifikasi) |
| Edukasi | Daftar 6 materi (kartu bergambar 2 kolom, tag "Materi" atau centang "Materi dibaca"), kartu "Materi dibaca n dari 6", banner Kuis anemia. Isi materi layar penuh dengan 6 segmen, bar bawah "Materi berikutnya" atau "Selesai membaca". Isi materi dan soal kuis dari `docs/11-konten-edukasi.md` apa adanya |
| Kuis | Daftar 6 kuis dengan nilai terbaik; soal dengan pilihan A, B, C dan umpan balik; hasil dengan bintang. Sesudah menjawab, huruf tetap tampil dan ikon benar atau salah ada di ujung kanan pilihan |
| Profil | Nama, nomor HP ditulis `0812 3456 7890`, tombol keluar. Di bawah data diri, kartu "Sudah pernah haid?" (Sudah, Belum) yang bisa diubah kapan saja dan dikirim lewat antrean sinkron. Kartu Pengiriman data hanya berisi status dan waktu terakhir terkirim; tombol "Coba kirim lagi" hanya tampil setelah tiga kegagalan berturut-turut. Kartu menu berisi Panduan penggunaan, Bantuan pengingat, dan Keluar. Di bawahnya, dua baris kecil rata tengah: "SIPUTRI versi {versi}" dan "Dibuat oleh" diikuti nama pembuat |

### Panduan penggunaan

Tampil menggantikan Beranda, sekali per akun, setelah daftar atau masuk. Susunan tiap layar: gambar (maskot atau ikon yang sudah ada, 160 px), judul, satu atau dua kalimat, lima titik penunjuk (aktif `berry` memanjang, lainnya `garisIsian` agar kontras 3:1), tombol **Lanjut** (56 dp), dan **Lewati** (48 dp).

| Layar | Judul | Isi |
|---|---|---|
| 1 | Selamat datang | SIPUTRI mengingatkanmu minum tablet tambah darah (TTD). Lihat sebentar cara memakainya, ya. |
| 2 | Atur jadwalmu | Pilih hari minum dan jamnya di Jadwal. Di luar haid, minum 1 tablet seminggu; saat haid, 1 tablet setiap hari. |
| 3 | Catat minummu | Saat pengingat berbunyi, ketuk "Sudah minum" setelah minum TTD, atau "Tunda 15 menit" bila belum sempat. |
| 4 (Sudah pernah haid) | Kalender haid | Catat saat haidmu mulai dan selesai di Beranda. Selama haid, kamu diingatkan minum TTD setiap hari. |
| 4 (Belum) | Kalender haid | Kamu menjawab belum pernah haid, jadi kalender haid belum tampil. Nanti bila sudah, ubah jawabanmu di Profil dan kalendernya muncul di Beranda. |
| 4 (belum dijawab) | Kalender haid | Bila sudah pernah haid, pilih "Sudah" di Profil. Lalu catat di Beranda saat haidmu mulai dan selesai. |
| 5 (tombol Mulai) | Rekap dan belajar | Lihat kepatuhanmu di Rekap, lalu baca materi dan kerjakan kuis di Edukasi. Catatanmu terkirim otomatis ke tim peneliti saat ada internet. |
| Penutup, izin (hanya bila belum diizinkan) | Nyalakan pengingat | SIPUTRI perlu izin notifikasi supaya pengingat minum TTD bisa berbunyi. Setelah menekan tombol di bawah, pilih "Izinkan". (Izinkan notifikasi, Nanti saja) |
| Penutup, jadwal | Kamu siap mulai | Pilih hari dan jam minum TTD supaya SIPUTRI tahu kapan mengingatkanmu. (Atur jadwal sekarang, Ke Beranda) |
| Penutup, bila izin ditolak atau ditunda | (kotak keterangan) | Tidak apa-apa. Pengingat belum bisa berbunyi sampai notifikasi dinyalakan. Caranya ada di Bantuan pengingat. (Bantuan pengingat) |

Pembaca layar membaca tiap layar sebagai satu kesatuan ("Layar 2 dari 5", judul, isi), lalu Lanjut, lalu Lewati; layar baru langsung dibacakan.

## Halaman website admin

| Halaman | Isi dan catatan |
|---|---|
| Masuk | Nomor HP (papan ketik telepon, boleh diawali 0812, 812, atau +62 812) dan kata sandi |
| Ringkasan | Empat angka ringkas (diminum, dilewati, belum, terlewat) dan jumlah belum sinkron |
| Pengguna | Daftar dengan pencarian nomor HP dan kotak centang "Hanya yang sedang haid hari ini". Kartu berisi nomor tersamar `+62 812 **** 7890`, status hari ini, kepatuhan, tanda sinkron, dan lencana "Sedang haid · hari ke-N" berikon. Di layar kecil, baris berubah menjadi kartu |
| Rincian pengguna | Kepatuhan, waktu terakhir sinkron, "Hari minum TTD" (hari, jam, zona), "Riwayat haid" (hanya dilihat), dan "Kejadian jadwal" per hari dengan label Mingguan atau Saat haid |

Website harus nyaman di Safari iPhone: tanpa tabel yang meluber ke samping, tombol cukup besar, dan tidak memerlukan kursor.

## Kalimat di layar

Aturan:
- Bahasa Indonesia sederhana. Tanpa istilah teknis.
- Kalimat pendek, menyapa langsung, ramah, tidak menggurui.
- Kesalahan menjelaskan apa yang terjadi dan apa yang bisa dilakukan.
- Isi notifikasi tidak memuat data pribadi atau kesehatan selain pengingat umum.

Contoh:

| Tempat | Teks |
|---|---|
| Judul notifikasi | Waktunya minum tablet tambah darah |
| Isi notifikasi | Jangan lupa minum tablet tambah darahmu.  |
| Tombol notifikasi | Sudah minum, Tunda 15 menit |
| Konfirmasi | Tercatat. Terima kasih. |
| Tanpa internet | Catatan disimpan di HP dan akan dikirim saat ada internet. |
| Kata sandi salah | Nomor HP atau kata sandi tidak cocok. Coba lagi. |
| Nomor HP tidak sah | Nomor HP belum benar. Contoh: 0812 3456 7890. |
| Nomor HP sudah terdaftar | Nomor HP ini sudah terdaftar. Silakan masuk. |
| Lupa kata sandi | Lupa kata sandi? Hubungi peneliti SIPUTRI. |
| Notifikasi dimatikan | Pengingat tidak bisa berbunyi karena notifikasi dimatikan. Ketuk di sini untuk menyalakannya. |
| Kartu kemajuan Edukasi | Materi dibaca 2 dari 6. Bagus! Lanjutkan ke materi berikutnya. (awal: "Mulai dari materi pertama, yuk."; semua: "Hebat! Semua materi sudah kamu baca.") |
| Sumber materi | Sumber: Pedoman Kemenkes (2016); Buku Saku Kemenkes (2023). Materi ini untuk edukasi, bukan pengganti pemeriksaan oleh tenaga kesehatan. |
| Ringkasan kuis | 2 dari 18 soal benar. Kuis boleh diulang kapan saja. |
| Umpan balik kuis | Benar! atau Kurang tepat. Jawaban yang benar: C. |
| Mengubah jadwal yang hari ini sudah dicatat | Hari ini sudah kamu catat minum. Bila jam/hari diubah, catatan hari ini tidak dihitung lagi. Tetap simpan? (Batal, Tetap simpan) |
| Hasil kuis | 3: Hebat! Semua jawabanmu benar. 2: Bagus! Tinggal sedikit lagi. 0-1: Tidak apa-apa. Baca materinya sekali lagi, lalu coba ulang kuisnya. |
| Pertanyaan haid | Sudah pernah haid? (Sudah, Belum). Jawabanmu dipakai untuk menampilkan kalender haid di Beranda. |
| Status kalender haid | Tidak sedang haid / Sedang haid · hari ke-3 |
| Tombol haid | Saya sedang haid / Haid saya sudah selesai |
| Lembar mulai haid | Kapan haidmu mulai? Tanggal mulai haid (bawaan hari ini). Boleh hari ini atau tanggal yang sudah lewat. Tanggal yang belum tiba tidak bisa dipilih. |
| Konfirmasi selesai | Haidmu sudah selesai? Tanggal selesai: 10 Des 2026 (hari ini). Haid tercatat 3 hari, mulai 8 Des 2026. Setelah ini jadwal TTD kembali ke hari minum mingguanmu. |
| Haid lebih dari 10 hari | Apakah haidmu masih berlangsung? (Masih berlangsung, Sudah selesai) |
| Haid lebih dari 31 hari | Satu kali haid paling lama 31 hari. Pilih tanggal mulai yang lebih dekat. Saat menutup: tawaran "Hapus catatan haid ini" |
| Haid bertabrakan | Tanggal itu sudah termasuk haid sebelumnya. Pilih tanggal sesudah haid terakhir selesai. |
| Jadwal saat haid | Selama haid, minum 1 tablet TTD setiap hari. Setelah haid selesai, jadwal kembali ke hari minum mingguanmu. |
| Kartu kalender setelah haid selesai | Haid terakhir: 8 Des sampai 10 Des (3 hari). Jadwal TTD kembali ke hari minum mingguanmu. |
| Semua terkirim (Profil) | Semua catatan sudah terkirim. |
| Menunggu dikirim (Profil) | 2 catatan menunggu dikirim. Akan terkirim otomatis saat ada internet. |
| Gagal kirim 3 kali berturut-turut (Profil) | Belum bisa terhubung ke server. (sebab lain: Data belum bisa dikirim.) Tombol: Coba kirim lagi |
| Belum sinkron (admin) | Data terakhir diterima 2 hari lalu. Status mungkin belum terbaru. |

**Tanggal dan jam.** Semua nama hari dan bulan berbahasa Indonesia, termasuk pemilih tanggal dan jam bawaan Flutter, apa pun bahasa HP. Panjang: "Kamis, 10 Desember 2026" (tahun boleh dihilangkan untuk tanggal dekat). Singkat: "10 Des 2026". Jam 24 jam dengan titik dua: "07:00". Minggu dimulai hari Senin.

## Gerak

Semua gerak memakai token di `app/lib/core/gerak.dart`. Hanya widget bawaan Flutter, tanpa paket animasi.

| Token | Nilai | Dipakai untuk |
|---|---|---|
| cepat | 150 ms | Efek tekan kembali, transisi keluar halaman |
| sedang | 250 ms | Pindah tab, transisi halaman, pil, chip, lembar bawah, pesan |
| lambat | 400 ms | Cincin Rekap terisi, bar kemajuan Edukasi |
| tekan | 100 ms, skala 0,97 | Tombol dan kartu yang bisa diketuk |
| jeda berurutan | 50 ms per unsur, paling banyak 6 unsur | Masuk bertahap |
| mengapung | 1,8 detik sekali naik atau turun, 6 kali lalu diam, geser 2,5% | Maskot dan logo |
| Kurva masuk | `easeOutCubic` | Unsur yang muncul |
| Kurva pindah | `easeInOut` | Perpindahan antar keadaan |

Tidak ada satu gerak yang lebih dari 400 ms, kecuali mengapung yang pelan dan berhenti sendiri. Tidak ada animasi yang berulang tanpa henti.

| Tempat | Gerak |
|---|---|
| Beranda, Jadwal, Rekap, Profil | Kartu masuk bertahap (pudar dan naik 12 px), sekali saat layar dibuka |
| Navigasi bawah | Isi tab berganti dengan pudar-silang; pil latar bergeser ke tab aktif; ikon aktif membesar sedikit |
| Tombol dan kartu | Mengecil ke 0,97 selama ditekan |
| Catat minum | Getar ringan (`HapticFeedback.lightImpact`), layar Tercatat dengan maskot muncul memantul lalu mengapung, pil status di Kartu hari ini berganti halus, angka hitungan bergerak ke nilai baru. Getar tidak terjadi dari tombol notifikasi (proses latar belakang) |
| Maskot | Mengapung pelan enam kali lalu diam (sekitar 11 detik) di Mulai, Masuk, Daftar, Tercatat, dan keadaan kosong (Jadwal, Rekap, Edukasi); bergerak lagi saat layar dibuka ulang, tidak saat isi layar berubah |
| Mulai | Logo memudar dan membesar dari 0,9 lalu mengapung |
| Rekap | Cincin persen terisi dari 0 (400 ms); sel kalender memudar masuk per bulan; sel terpilih berganti bingkai halus |
| Kalender haid | Lembar bawah membuka dan menutup dengan kurva halus; tanda tetes muncul memantul; tulisan status berganti halus |
| Pilihan hari | Chip berganti warna, centang muncul memantul |
| Kuis | Pilihan benar berdenyut kecil dengan centang; pilihan salah bergetar dua kali; bar kemajuan bergerak |
| Panduan penggunaan | Layar bergeser 250 ms dan titik penunjuk memanjang; maskot di layar 1 mengapung enam kali. Dengan Hapus animasi, tombol dan geseran jari langsung berpindah |
| Edukasi | Daftar masuk bertahap; isi materi dibuka dengan transisi halaman yang sama |
| Masuk dan Daftar | Pil Masuk/Daftar bergeser antar layar; pesan galat memudar dan turun; ikon mata berganti halus |
| Semua halaman | Buka dan tutup halaman: pudar dan geser kecil dari bawah (250 ms masuk, 150 ms keluar) |

Aturan "Hapus animasi" (pengaturan aksesibilitas Android, `MediaQuery.disableAnimations`):
- Tidak ada gerak sama sekali: setiap layar langsung tampil di keadaan akhir, termasuk cincin, angka, dan transisi halaman.
- Maskot dan logo diam sejak awal.
- Getar ringan tetap ada, karena bukan gerak di layar.

Selama mengapung, ticker tidak menggambar saat layar tertutup halaman lain atau aplikasi di latar belakang. Di tes otomatis mengapung dimatikan lewat `test/flutter_test_config.dart` (`Gerak.berulangAktif`), kecuali tes gerak yang menyalakannya sendiri.

## Aksesibilitas

- Pastikan kontras mengikuti tabel di atas.
- Ikon penting punya label teks untuk pembaca layar.
- Jangan mengandalkan warna saja.
- Uji dengan ukuran huruf sistem yang diperbesar.
