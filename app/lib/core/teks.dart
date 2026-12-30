/// Semua teks yang tampil di layar dikumpulkan di sini, dalam bahasa Indonesia.
/// Aturan kalimat ada di docs/06-desain-tampilan.md.
class Teks {
  Teks._();

  static const namaAplikasi = 'SIPUTRI';
  static const keteranganAplikasi = 'Pengingat minum tablet tambah darah';

  // Beranda
  static const judulBeranda = 'Beranda';
  static const pengingatBerikutnya = 'Pengingat berikutnya';
  static const hariIni = 'Hari ini';
  static const besok = 'Besok';
  static const berandaBelumAdaPengingat =
      'Belum ada jadwal. Pilih hari dan jam minum TTD-mu.';
  static const aturJadwal = 'Atur jadwal';

  // Halaman Jadwal
  static const judulJadwal = 'Jadwal Pengingat';
  static const belumAdaPengingat = 'Belum ada pengingat';
  static const ajakanTambah =
      'Pilih hari dan jam minum tablet agar kamu diingatkan tepat waktu.';
  static const tambahPengingat = 'Tambah pengingat';
  static const aktif = 'Aktif';
  static const setiapHari = 'Setiap hari';
  static const ubahJam = 'Ubah jam';
  static const hapus = 'Hapus';
  static const batal = 'Batal';

  // Formulir jadwal
  static const judulTambahJadwal = 'Tambah Pengingat';
  static const judulUbahJam = 'Ubah Hari dan Jam';
  static const jamMinum = 'Jam minum';
  static const pilihJam = 'Pilih jam';
  static const simpan = 'Simpan';
  static const keteranganTambah =
      'Pengingat berbunyi seminggu sekali pada hari yang dipilih, dan setiap '
      'hari saat haid.';
  static const keteranganUbahJam =
      'Hari dan jam baru berlaku mulai hari ini. Catatan minum sebelumnya '
      'tetap tersimpan.';
  static const pilihHariDulu = 'Pilih hari minum dulu.';
  static const peringatanUbahJadwal =
      'Hari ini sudah kamu catat minum. Bila jam/hari diubah, catatan hari '
      'ini tidak dihitung lagi. Tetap simpan?';
  static const tetapSimpan = 'Tetap simpan';

  // Pemilih jam
  static const pemilihJamJudul = 'Pilih jam minum';
  static const pemilihJamJam = 'Jam';
  static const pemilihJamMenit = 'Menit';
  static const pemilihJamTidakValid = 'Masukkan jam yang benar.';
  static const ok = 'OK';

  // Pesan
  static const pengingatDisimpan = 'Pengingat disimpan.';
  static const jamDiubah = 'Jadwal minum diubah.';
  static const hariMinumDiubah = 'Hari minum diubah.';
  static const simpanHariMinum = 'Simpan hari minum';
  static const hariMinumBelumDisimpan =
      'Hari baru belum tersimpan. Tekan Simpan hari minum.';
  static const pengingatDihapus = 'Pengingat dihapus.';
  static const gagalMemuat =
      'Jadwal tidak bisa dibuka. Coba tutup dan buka lagi aplikasi.';
  static const gagalMenyimpan = 'Pengingat belum tersimpan. Coba lagi.';

  static String jamSudahAda(String jam) => 'Pengingat jam $jam sudah ada.';
  static String judulHapus(String jam) => 'Hapus pengingat $jam?';
  static const isiHapus =
      'Pengingat ini tidak akan berbunyi lagi. Catatan minum sebelumnya tetap tersimpan.';
  static String labelPengingat(String jam) => 'Pengingat jam $jam, aktif';

  // Notifikasi. Isinya sengaja umum, tanpa data pribadi atau kesehatan.
  static const saluranNama = 'Pengingat minum tablet';
  static const saluranKeterangan =
      'Mengingatkanmu minum tablet tambah darah sesuai jadwal.';
  static const notifikasiJudul = 'Waktunya minum tablet';
  static const notifikasiIsi = 'Jangan lupa minum tablet tambah darahmu.';
  static const sudahMinum = 'Sudah minum';
  static const tunda15Menit = 'Tunda 15 menit';
  static const gagalSimpanJudul = 'Catatan belum tersimpan';
  static const gagalSimpanIsi = 'Buka SIPUTRI untuk mencatat minum tabletmu.';

  // Jadwal hari ini di Beranda (status: docs/06)
  static const jadwalHariIni = 'Jadwal hari ini';
  static const statusDiminum = 'Sudah minum';
  static const statusDilewati = 'Dilewati';
  static const statusTerlewat = 'Terlewat';
  static const statusBelum = 'Belum';
  static const tercatat = 'Tercatat. Terima kasih.';
  static const sudahTercatat = 'Sudah tercatat sebelumnya.';
  static const gagalMencatat = 'Catatan belum tersimpan. Coba lagi.';
  static String labelSudahMinum(String jam) => 'Sudah minum, jadwal jam $jam';
  static const kemarin = 'kemarin';
  static String jamKemarin(String jam) => '$jam $kemarin';

  // Halaman Riwayat
  static const judulRiwayat = 'Riwayat';
  static const bukaRiwayat = 'Riwayat minum';
  static const bulanSebelumnya = 'Bulan sebelumnya';
  static const bulanBerikutnya = 'Bulan berikutnya';
  static const namaBulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  /// Senin sampai Minggu, urutan kolom kalender.
  static const namaHariSingkat = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];
  static String judulBulan(int tahun, int bulan) =>
      '${namaBulan[bulan - 1]} $tahun';

  /// [tanggal] berbentuk `YYYY-MM-DD`, mis. menjadi "10 Desember 2026".
  static String tanggalPanjang(String tanggal) {
    final bagian = tanggal.split('-');
    final bulan = int.parse(bagian[1]);
    return '${int.parse(bagian[2])} ${namaBulan[bulan - 1]} ${bagian[0]}';
  }

  static const riwayatKosongJudul = 'Belum ada riwayat';
  static const riwayatKosongIsi =
      'Riwayat minum tablet akan tampil di sini setelah kamu membuat '
      'jadwal pengingat.';
  static const riwayatGagalMemuat =
      'Riwayat tidak bisa dibuka. Coba tutup dan buka lagi aplikasi.';
  static const ketukTanggal = 'Ketuk tanggal untuk melihat rinciannya.';
  static const keterangan = 'Keterangan';
  static String kepatuhanJudul(String judulBulan) => 'Kepatuhan $judulBulan';
  static const kepatuhanBelumAdaData =
      'Belum ada data untuk dihitung pada bulan ini.';
  static String persen(int angka) => '$angka%';
  static String kepatuhanRincian(int diminum, int pembagi) =>
      'Sudah minum $diminum dari $pembagi kali.';
  static const kepatuhanCatatanBelum =
      'Jadwal yang masih berstatus Belum tidak ikut dihitung.';
  static String jumlahStatus(String status, int jumlah) => '$status: $jumlah';
  static String rincianTanggal(String tanggal) =>
      'Rincian ${tanggalPanjang(tanggal)}';
  static const hariTanpaJadwal = 'Tidak ada jadwal minum pada hari ini.';
  static const tanggalBelumTiba = 'Tanggal ini belum tiba.';
  static String labelHariKalender(String tanggal, String? status) =>
      '${tanggalPanjang(tanggal)}, ${status ?? 'tidak ada jadwal'}';

  // Izin pengingat di Beranda
  static const izinNotifikasiMati =
      'Pengingat tidak bisa berbunyi karena notifikasi dimatikan. '
      'Ketuk di sini untuk menyalakannya.';
  static const izinJudul = 'Izinkan notifikasi?';
  static const izinPenjelasan =
      'SIPUTRI memakai notifikasi untuk mengingatkanmu minum tablet '
      'sesuai jam yang kamu atur. Isi notifikasi tidak memuat data pribadi.';
  static const izinNanti = 'Nanti saja';
  static const izinLanjut = 'Lanjut';
  static const izinBukaSetelan =
      'Notifikasi masih dimatikan. Nyalakan lewat setelan HP.';
  static const bukaSetelan = 'Buka setelan';
  static const alarmTepatMati =
      'Pengingat bisa terlambat beberapa menit. '
      'Ketuk di sini untuk mengizinkan alarm tepat waktu.';

  // Halaman Bantuan. Hanya pengaturan HP; tips minum tablet
  // tidak disertakan karena perlu diperiksa tenaga kesehatan.
  static const judulBantuan = 'Bantuan';
  static const bukaBantuan = 'Bantuan pengaturan HP';
  static const lihatBantuan = 'Lihat bantuan';
  static const bantuanPembuka =
      'Bila pengingat tidak berbunyi atau terlambat, biasanya penyebabnya '
      'pengaturan HP. Periksa langkah di bawah ini. Cukup dilakukan sekali.';
  static const bantuanJudulTidakBerbunyi =
      'Kenapa pengingat saya tidak berbunyi?';

  static const langkahNotifikasiJudul = 'Izinkan notifikasi';
  static const langkahNotifikasiIsi = 'Pastikan notifikasi SIPUTRI dinyalakan.';
  static const langkahAlarmJudul = 'Izinkan Alarm dan pengingat';
  static const langkahAlarmIsi =
      'Nyalakan izin ini agar pengingat berbunyi tepat pada jamnya.';
  static const langkahBateraiJudul = 'Atur penghemat baterai';
  static const langkahBateraiIsi =
      'Pada pengaturan baterai SIPUTRI, pilih "Tidak ada pembatasan".';
  static const langkahJedaJudul = 'Matikan jeda aplikasi';
  static const langkahJedaIsi =
      'Matikan "Jeda aktivitas apl jika tidak digunakan" untuk SIPUTRI.';
  static const langkahMulaiJudul = 'Izinkan Mulai otomatis';
  static const langkahMulaiIsi =
      'Di HP Xiaomi, Oppo, Vivo, dan sejenisnya, nyalakan "Mulai otomatis" '
      'untuk SIPUTRI.';
  static const langkahPaksaJudul = 'Jangan Paksa henti';
  static const langkahPaksaIsi =
      'Hindari menekan "Paksa henti" pada SIPUTRI. Bila terlanjur, cukup '
      'buka aplikasi sekali lagi agar pengingat kembali berjalan.';

  static const bukaSetelanAplikasi = 'Buka setelan aplikasi';
  static const bukaSetelanAplikasiKeterangan =
      'Membuka Info aplikasi SIPUTRI di Setelan HP. Di sana ada pengaturan '
      'notifikasi, baterai, dan izin.';
  static const setelanTidakTerbuka =
      'Setelan tidak bisa dibuka. Buka Setelan HP, lalu cari SIPUTRI.';

  static const bantuanJudulMerek = 'Nama menu berbeda di tiap HP';
  static const bantuanIsiMerek =
      'Nama menu di atas bisa sedikit berbeda, tergantung merek HP. Bila '
      'tidak menemukannya, ketik "baterai" atau "aplikasi" di kolom cari '
      'pada Setelan HP.';
  static const bantuanJudulInternet = 'Tanpa internet tetap berbunyi';
  static const bantuanIsiInternet =
      'Pengingat disimpan di HP, jadi tetap berbunyi walau HP tidak '
      'tersambung ke internet.';
  static const bantuanJudulBukaAplikasi = 'Buka aplikasi sesekali';
  static const bantuanIsiBukaAplikasi =
      'SIPUTRI menyiapkan pengingat untuk 14 hari ke depan dan '
      'memperbaruinya setiap kali aplikasi dibuka. Bukalah aplikasi '
      'sesekali, misalnya seminggu sekali, agar pengingat terus berjalan.';

  // Masuk dan daftar
  static const judulMasuk = 'Masuk';
  static const judulDaftar = 'Daftar Akun';
  static const ajakanMasuk =
      'Masuk agar catatan minum tabletmu terkirim ke tim peneliti.';
  static const labelNama = 'Nama';
  static const labelNomorHp = 'Nomor HP';
  // Contoh di dalam kolom, sama dengan desain.
  static const contohNomorHp = '08xx xxxx xxxx';
  static const labelKataSandi = 'Kata sandi';
  static const petunjukKataSandi = 'Minimal 12 karakter.';
  static const tampilkanKataSandi = 'Tampilkan kata sandi';
  static const sembunyikanKataSandi = 'Sembunyikan kata sandi';
  static const tombolMasuk = 'Masuk';
  static const tombolDaftar = 'Daftar';
  static const keDaftar = 'Belum punya akun? Daftar';
  static const keMasuk = 'Sudah punya akun? Masuk';
  static const namaKosong = 'Isi namamu.';
  static const namaTerlaluPanjang = 'Nama paling panjang 100 karakter.';
  static const nomorHpKosong = 'Isi nomor HP-mu.';
  static const nomorHpTidakSah =
      'Nomor HP belum benar. Contoh: 0812 3456 7890.';
  static const kataSandiKosong = 'Isi kata sandimu.';
  static const kataSandiPendek = 'Kata sandi minimal 12 karakter.';
  static const kataSandiPanjang = 'Kata sandi terlalu panjang.';
  static const setujuLabel =
      'Saya sudah membaca lembar persetujuan dan bersedia ikut dalam '
      'penelitian ini.';
  static const bacaPersetujuan = 'Baca lembar persetujuan';
  static const setujuWajib = 'Centang persetujuan untuk melanjutkan.';

  // Pesan kesalahan dari server. Tanpa istilah teknis.
  // Sama untuk nomor yang tidak terdaftar dan kata sandi salah.
  static const galatGagalMasuk =
      'Nomor HP atau kata sandi tidak cocok. Coba lagi.';
  static const galatTanpaInternet =
      'Tidak tersambung ke server. Periksa internetmu, lalu coba lagi.';
  static const galatSesiBerakhir =
      'Sesimu sudah berakhir. Silakan masuk lagi. Catatanmu tetap '
      'tersimpan di HP dan pengingat tetap berbunyi.';
  static const galatNomorHpTerdaftar =
      'Nomor HP ini sudah terdaftar. Silakan masuk.';
  static const galatIsian = 'Isian belum sesuai. Periksa lagi isianmu.';
  static const galatTerlaluBanyak =
      'Terlalu banyak percobaan. Tunggu satu menit, lalu coba lagi.';
  static const galatServer = 'Server sedang bermasalah. Coba lagi nanti.';
  static const galatBukanPengguna =
      'Akun ini untuk website admin. Masuk dengan akun pengguna.';
  static const galatAkunLain =
      'HP ini menyimpan catatan milik akun lain. Untuk masuk dengan akun '
      'berbeda, hapus dulu data di HP ini.';
  static const galatAlamatServer =
      'Aplikasi belum diatur untuk tersambung ke server. Hubungi tim '
      'peneliti.';
  static const galatLain = 'Terjadi kesalahan. Coba lagi.';

  // Hapus data di HP
  static const hapusDataHp = 'Hapus data di HP ini';
  static const hapusDataJudul = 'Hapus semua data di HP ini?';
  static const hapusDataIsi =
      'Jadwal, catatan minum, dan pengingat di HP ini akan dihapus. '
      'Catatan yang sudah terkirim tetap tersimpan di server.';
  static String hapusDataBelumTerkirim(int jumlah) =>
      'Ada $jumlah catatan yang belum terkirim dan akan hilang.';
  static const hapusDataYa = 'Hapus';
  static const dataHpDihapus = 'Data di HP ini sudah dihapus. Silakan masuk.';

  // Lembar persetujuan. Masih draf sampai isinya final.
  static const judulPersetujuan = 'Lembar Persetujuan';
  static const persetujuanDraf =
      'DRAF. Isi lembar ini masih disiapkan bersama pembimbing dan akan '
      'diganti sebelum penelitian dimulai.';
  static const persetujuanBagian = [
    (
      'Tujuan penelitian',
      'Penelitian ini ingin mengetahui apakah pengingat di HP membantu '
          'kamu minum tablet tambah darah sesuai jadwal.',
    ),
    (
      'Data yang dikumpulkan',
      'Nama, nomor HP, jam pengingat, dan catatan kapan kamu menekan Sudah '
          'minum atau Tunda. Aplikasi tidak mengambil lokasi, kontak, '
          'atau foto.',
    ),
    (
      'Siapa yang bisa melihat',
      'Hanya tim peneliti. Laporan penelitian tidak menampilkan nama atau '
          'nomor HP-mu.',
    ),
    (
      'Lama penyimpanan',
      'Data disimpan selama penelitian berlangsung, lalu dihapus atau '
          'dibuat tanpa nama.',
    ),
    (
      'Hak untuk berhenti',
      'Kamu boleh berhenti kapan saja tanpa alasan dan tanpa akibat apa '
          'pun. Hubungi tim peneliti bila ingin berhenti.',
    ),
    ('Kontak peneliti', 'Akan diisi tim peneliti.'),
  ];

  // Profil dan pengiriman data
  static const judulProfil = 'Profil';
  static const bukaProfil = 'Profil dan pengiriman data';
  static const pengirimanData = 'Pengiriman data';
  static const belumPernahTerkirim = 'Data belum pernah terkirim.';
  static String terakhirTerkirim(String waktu) => 'Terakhir terkirim: $waktu.';
  static String menungguDikirim(int jumlah) =>
      '$jumlah catatan menunggu dikirim. Akan terkirim otomatis saat ada '
      'internet.';
  static const semuaTerkirim = 'Semua catatan sudah terkirim.';
  static String tidakDiterimaServer(int jumlah) =>
      '$jumlah catatan tidak diterima server. Catatan tetap tersimpan di HP. '
      'Tim peneliti bisa membantu memeriksanya.';

  /// Hanya tampil setelah beberapa kali gagal berturut-turut.
  static const cobaKirimLagi = 'Coba kirim lagi';
  static const belumTerhubungServer = 'Belum bisa terhubung ke server.';
  static const belumBisaDikirim = 'Data belum bisa dikirim.';
  static const sedangMengirim = 'Sedang mengirim...';
  static const dataTerkirim = 'Data sudah terkirim.';
  static const tanpaInternetSimpan =
      'Catatan disimpan di HP dan akan dikirim saat ada internet.';
  static const keluar = 'Keluar';
  static const keluarJudul = 'Keluar dari akun?';
  static const keluarIsi =
      'Pengingat tetap berbunyi dan catatan tetap tersimpan di HP.';
  static String keluarBelumTerkirim(int jumlah) =>
      '$jumlah catatan belum terkirim dan akan dikirim setelah kamu masuk '
      'lagi.';

  // Peringatan jam HP
  static const jamHpJudul = 'Jam di HP tidak tepat';
  static String jamHpIsi(String selisih, bool lebihCepat) =>
      'Jam di HP-mu ${lebihCepat ? 'lebih cepat' : 'lebih lambat'} '
      '$selisih dari jam yang benar. Catatan minum bisa tersimpan pada '
      'tanggal yang salah. Buka Setelan HP, cari "Tanggal dan waktu", lalu '
      'nyalakan "Otomatis".';
  static String lamaSelisih(int jam, int menit) {
    if (jam == 0) return '$menit menit';
    if (menit == 0) return '$jam jam';
    return '$jam jam $menit menit';
  }

  // Hanya muncul di versi debug.
  static const ujiNotifikasi = 'Uji notifikasi 1 menit lagi';
  static const ujiNotifikasiDijadwalkan =
      'Notifikasi uji akan muncul sekitar 1 menit lagi.';

  // Judul dan label layar.

  // Navigasi bawah
  static const navBeranda = 'Beranda';
  static const navJadwal = 'Jadwal';
  static const navRekap = 'Rekap';
  static const navEdukasi = 'Edukasi';
  static const navProfil = 'Profil';

  // Mulai
  static const mulaiSubjudul =
      'Sistem Informasi Pengingat Konsumsi TTD Remaja Putri';
  static const mulaiJudul = 'Sehat hari ini, kuat di masa depan.';
  static const mulaiIsi =
      'Pengingat minum tablet tambah darah yang tepat waktu, dengan catatan '
      'yang otomatis terkirim ke tim peneliti.';
  static const mulaiTombol = 'Mulai sekarang';
  static const labelIlustrasiMulai =
      'Dua remaja putri tersenyum. Satu memegang gelas air, satu memegang '
      'botol tablet tambah darah.';

  // Masuk dan Daftar
  static const masukJudul = 'Selamat datang';
  static const masukSubjudul = 'Masuk untuk melanjutkan pengingat minum TTD.';
  static const daftarJudul = 'Buat akunmu';
  static const daftarSubjudul = 'Daftar sekali, lalu pengingat siap dipakai.';
  static const sudahPunyaAkun = 'Sudah punya akun? ';
  static const lupaKataSandi = 'Lupa kata sandi? Hubungi peneliti SIPUTRI.';
  static const gelembungMaskot =
      'Catatanmu hanya bisa dibaca tim peneliti SIPUTRI.';

  // Beranda
  /// Senin sampai Minggu, sama urutannya dengan [namaHariSingkat].
  static const namaHariPanjang = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  static String sapaan(String nama) => 'Halo, $nama';

  /// [tanggal] `YYYY-MM-DD` menjadi mis. "Kamis, 10 Desember".
  static String tanggalDenganHari(String tanggal) {
    final t = DateTime.utc(
      int.parse(tanggal.substring(0, 4)),
      int.parse(tanggal.substring(5, 7)),
      int.parse(tanggal.substring(8, 10)),
    );
    return '${namaHariPanjang[t.weekday - 1]}, ${t.day} '
        '${namaBulan[t.month - 1]}';
  }

  static const mingguIni = 'Minggu ini';
  static const bulanIni = 'Bulan ini';
  static const lihatRekap = 'Lihat rekap';
  static String diminumDariJadwal(int diminum, int pembagi) =>
      '$diminum dari $pembagi jadwal diminum';
  static const mingguBelumAdaData =
      'Belum ada jadwal yang dihitung minggu ini.';
  static String labelKepatuhan(int? persen) =>
      persen == null ? 'Kepatuhan belum ada data' : 'Kepatuhan $persen persen';
  static const statusTerjadwal = 'Terjadwal';
  static const tidakAdaJadwal = 'tidak ada jadwal';
  static String labelHari(String hari, String keadaan) => '$hari, $keadaan';

  // Catat minum, keadaan selesai
  static const catatSelesaiJudul = 'Tercatat. Terima kasih!';

  /// [kapan] mis. "hari ini", "besok", atau "Kamis, 17 Desember".
  static String catatBerikutnya(String jam, String kapan) =>
      'Pengingat berikutnya: $jam, $kapan';
  static const hariIniKecil = 'hari ini';
  static const besokKecil = 'besok';
  static const catatInfo =
      'Catatan tersimpan di HP dan terkirim otomatis ke tim peneliti saat '
      'ada sinyal.';
  static const kembaliKeBeranda = 'Kembali ke beranda';
  static const labelMaskotGembira =
      'Maskot tetes darah tersenyum dengan tangan terangkat';
  static const labelGelas = 'Gelas air dan satu tablet';

  // Rekap
  static const judulRekap = 'Rekap pencatatan';
  static const rekapSubjudul = 'Lihat kepatuhan minum TTD-mu.';
  static const kepatuhan = 'kepatuhan';
  static const namaBulanSingkat = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// Rentang `YYYY-MM-DD`, mis. "30 Nov sampai 6 Des".
  static String rentangTanggal(String dari, String sampai) {
    String singkat(String t) =>
        '${int.parse(t.substring(8, 10))} '
        '${namaBulanSingkat[int.parse(t.substring(5, 7)) - 1]}';
    return '${singkat(dari)} sampai ${singkat(sampai)}';
  }

  // Profil
  static const bantuanPengingat = 'Bantuan pengingat';

  // Logo dan kredit pembuat
  static const logoSiputri = 'Logo SIPUTRI';
  static String versiAplikasi(String versi) => 'SIPUTRI versi $versi';
  static const dibuatOleh = 'Dimiliki oleh ';
  static const namaPembuat = 'Elin Tiani';

  // Jadwal
  static const jadwalSubjudul = 'Atur hari dan jam minum TTD.';
  static const hariMinum = 'Hari minum TTD';
  static const judulJadwalPengingat = 'Jadwal pengingat';
  static const hariMinumKeterangan =
      'Di luar haid, minum 1 tablet seminggu pada hari ini. Saat haid, minum '
      '1 tablet setiap hari di jam yang sama.';
  static String labelChipHari(String hari) => 'Hari minum $hari';
  static String minumBerikutnya(String hariTanggal) =>
      'Minum berikutnya: $hariTanggal';
  static const jenisMingguan = 'Mingguan';
  static const jenisHarian = 'Saat haid';

  // Kartu pilih hari untuk pengguna lama
  static const judulPilihHariMinum = 'Pilih hari minum TTD';
  static const isiPilihHariMinum =
      'Sekarang TTD diminum 1 tablet seminggu, pada hari yang kamu pilih. '
      'Saat haid, tetap 1 tablet setiap hari.';
  static const isiPilihHariBanyakJadwal =
      'Pengingat jam lain akan dihentikan. Catatan minum sebelumnya tetap '
      'tersimpan.';
  static const tundaOtomatis = 'Tunda otomatis';
  static const tundaOtomatisIsi = '15 menit, maks. 3 kali';
  static const tigaHariKeDepan = 'Jadwal minum berikutnya';

  // Edukasi. Isi materi dan kuis tidak di sini, melainkan di
  // lib/features/edukasi/data/ (disalin dari docs/11). Di bawah ini hanya
  // teks antarmuka.
  static const judulEdukasi = 'Edukasi anemia';
  static const edukasiSubjudul = 'Pilih materi yang ingin dibaca.';
  static const materiDibaca = 'Materi dibaca';
  static String jumlahMateriDibaca(int n) => '$n dari 6';
  static String labelKemajuanMateri(int n) => 'Materi dibaca $n dari 6';
  static const penyemangatAwal = 'Mulai dari materi pertama, yuk.';
  static const penyemangatTengah = 'Bagus! Lanjutkan ke materi berikutnya.';
  static const penyemangatSelesai = 'Hebat! Semua materi sudah kamu baca.';
  static const kuisAnemia = 'Kuis anemia';
  static const kuisBanner = '3 soal tiap materi, 18 soal semuanya';
  static const tagMateri = 'Materi';
  static const tagMateriDibaca = 'Materi dibaca';
  static String judulKartuMateri(int no, String judul) => '$no. $judul';
  static String labelKartuMateri(int no, String judul, bool dibaca) =>
      'Materi $no: $judul, ${dibaca ? 'sudah dibaca' : 'belum dibaca'}';

  // Isi materi
  static const kembaliKeDaftarMateri = 'Kembali ke daftar materi';
  static const kembali = 'Kembali';
  static String materiKe(int n) => 'Materi $n dari 6';
  static String labelSegmenMateri(int no, String judul, bool aktif) =>
      'Buka materi $no: $judul${aktif ? ', sedang dibuka' : ''}';
  static const poinPenting = 'Poin penting';
  static const ujiPemahaman = 'Uji pemahamanmu';
  static const ujiPemahamanIsi = 'Kuis 3 soal untuk materi ini';
  static String sumberMateri(String sumber) =>
      'Sumber: $sumber. Materi ini untuk edukasi, bukan pengganti '
      'pemeriksaan oleh tenaga kesehatan.';
  static const materiSebelumnya = 'Materi sebelumnya';
  static const materiBerikutnya = 'Materi berikutnya';
  static const selesaiMembaca = 'Selesai membaca';

  // Kuis
  static const kuisSubjudul = '3 soal tiap materi. Pilih jawaban A, B, atau C.';
  static String ringkasanKuis(int benar) =>
      '$benar dari 18 soal benar. Kuis boleh diulang kapan saja.';
  static const kuisBelumDikerjakan = '3 soal · belum dikerjakan';
  static String nilaiKuis(int nilai) => 'Nilai $nilai dari 3';
  static String labelBarisKuis(int no, String judul, int? nilai) =>
      'Kuis materi $no: $judul, '
      '${nilai == null ? '3 soal, belum dikerjakan' : 'nilai $nilai dari 3'}';
  static const tutupKuis = 'Tutup kuis, kembali ke daftar kuis';
  static String tagSoal(int materi, int soal) =>
      'Materi $materi · Soal $soal dari 3';
  static String labelSegmenSoal(int soal, bool aktif) =>
      'Soal $soal dari 3${aktif ? ', sedang dikerjakan' : ''}';
  static String labelPilihan(String huruf, String isi) =>
      'Pilihan $huruf: $isi';
  static const labelJawabanBenar = 'jawaban yang benar';
  static const labelPilihanmuKurangTepat = 'pilihanmu, kurang tepat';
  static const benar = 'Benar!';
  static String kurangTepat(String huruf) =>
      'Kurang tepat. Jawaban yang benar: $huruf.';
  static const umumkanBenar = 'Benar';
  static String umumkanKurangTepat(String huruf) =>
      'Kurang tepat, jawaban yang benar $huruf';
  static const soalBerikutnya = 'Soal berikutnya';
  static const lihatHasil = 'Lihat hasil';

  // Hasil kuis
  static String judulHasil(int no, String judul) => 'Materi $no: $judul';
  static String skorKuis(int skor) => '$skor dari 3 benar';
  static const hasilSempurna = 'Hebat! Semua jawabanmu benar.';
  static const hasilBagus = 'Bagus! Tinggal sedikit lagi.';
  static const hasilCobaLagi =
      'Tidak apa-apa. Baca materinya sekali lagi, lalu coba ulang kuisnya.';
  static String labelBintang(int skor) => '$skor dari 3 bintang';
  static const kuisMateriBerikutnya = 'Kuis materi berikutnya';
  static const lihatSemuaKuis = 'Lihat semua kuis';
  static const ulangiKuis = 'Ulangi kuis ini';
  static const bacaUlangMateri = 'Baca ulang materi';
  static const semuaKuis = 'Semua kuis';

  // Kalender haid
  static const kalenderHaid = 'Kalender haid';
  static const tidakSedangHaid = 'Tidak sedang haid';
  static String sedangHaidHariKe(int n) => 'Sedang haid · hari ke-$n';
  static const legendaHaid = 'Haid';
  static String labelKalenderHaid(String judulBulan) => 'Kalender $judulBulan';
  static String labelSelHaid(String tanggal, bool hariIni, bool haid) =>
      '${tanggalPanjang(tanggal)}'
      '${hariIni ? ', hari ini' : ''}'
      '${haid ? ', tercatat haid' : ''}';
  static String infoSedangHaid(String mulai) =>
      'Haid mulai ${tanggalSingkat(mulai)}. Selama haid, TTD diminum setiap '
      'hari. Tekan tombol di bawah bila haidmu sudah selesai.';
  // Sama dengan dialog selesai dan halaman Jadwal: di luar haid jadwalnya
  // mingguan.
  static String infoHaidTerakhir(String mulai, String selesai, int lama) =>
      'Haid terakhir: ${tanggalSingkat(mulai)} sampai '
      '${tanggalSingkat(selesai)} ($lama hari). Jadwal TTD kembali ke hari '
      'minum mingguanmu.';
  static const infoBelumAdaHaid = 'Tekan tombol di bawah saat haidmu mulai.';
  static const sayaSedangHaid = 'Saya sedang haid';
  static const haidSayaSudahSelesai = 'Haid saya sudah selesai';

  // Kartu jadwal hari ini saat haid
  static String jadwalHariIniHaid(int n) => 'Jadwal hari ini · haid hari ke-$n';
  static const minumSetiapHariSaatHaid =
      'Selama haid, minum 1 tablet TTD setiap hari.';

  // Lembar "Kapan haidmu mulai?"
  static const kapanHaidMulai = 'Kapan haidmu mulai?';
  static const tanggalMulaiHaid = 'Tanggal mulai haid';
  static const hariIniDalamKurung = '(hari ini)';
  static const petunjukTanggalMulaiHaid =
      'Ketuk kolom ini untuk memilih tanggal lain. Boleh hari ini atau tanggal '
      'yang sudah lewat. Tanggal yang belum tiba tidak bisa dipilih.';
  static String labelKolomTanggalMulai(String tanggal, bool hariIni) =>
      'Tanggal mulai haid, ${tanggalPanjang(tanggal)}'
      '${hariIni ? ', hari ini' : ''}. Ketuk untuk memilih tanggal lain.';
  static const pilihTanggalMulaiHaid = 'Pilih tanggal mulai haid';

  // Dialog "Haidmu sudah selesai?"
  static const haidmuSudahSelesai = 'Haidmu sudah selesai?';
  static String isiKonfirmasiSelesai(String hariIni, String mulai, int lama) =>
      'Tanggal selesai: ${tanggalSingkat(hariIni)} (hari ini). Haid tercatat '
      '$lama hari, mulai ${tanggalSingkat(mulai)}. Setelah ini jadwal TTD '
      'kembali ke hari minum mingguanmu.';
  static const yaSudahSelesai = 'Ya, sudah selesai';
  static const belum = 'Belum';

  // Lembar haid lebih dari 10 hari
  static const haidMasihBerlangsung = 'Apakah haidmu masih berlangsung?';
  static String isiHaidMasihBerlangsung(int hari, String mulai) =>
      'Sudah $hari hari sejak haid dimulai pada ${tanggalSingkat(mulai)}. Bila '
      'haidmu sudah selesai, tekan "Sudah selesai" supaya jadwal TTD kembali '
      'ke hari minum mingguanmu.';
  static const masihBerlangsung = 'Masih berlangsung';
  static const sudahSelesai = 'Sudah selesai';

  // Pesan kesalahan kalender haid
  static const haidTanggalBelumTiba =
      'Tanggal itu belum tiba. Pilih hari ini atau tanggal yang sudah lewat.';
  static const haidMasihBerjalan =
      'Haidmu masih tercatat berlangsung. Tandai selesai dulu.';
  static const haidTidakBerjalan = 'Tidak ada haid yang sedang tercatat.';
  static const haidSelesaiSebelumMulai =
      'Tanggal selesai tidak boleh sebelum tanggal mulai.';
  static const haidTerlaluLama =
      'Satu kali haid paling lama 31 hari. Pilih tanggal mulai yang lebih '
      'dekat.';
  static const haidTerlaluLamaTutup =
      'Haid ini sudah tercatat lebih dari 31 hari, jadi tidak bisa ditutup '
      'hari ini. Hapus catatan haid ini, lalu catat lagi dengan tanggal '
      'mulai yang benar.';
  static const haidBertumpangTindih =
      'Tanggal itu sudah termasuk haid sebelumnya. Pilih tanggal sesudah haid '
      'terakhir selesai.';
  static const haidTidakDitemukan = 'Catatan haid itu tidak ditemukan.';
  static const haidGagalDisimpan = 'Catatan haid belum tersimpan. Coba lagi.';
  static const hapusCatatanHaid = 'Hapus catatan haid ini';
  static const judulHapusCatatanHaid = 'Hapus catatan haid ini?';
  static String isiHapusCatatanHaid(String mulai) =>
      'Catatan haid mulai ${tanggalSingkat(mulai)} akan dihapus dari HP ini '
      'dan dari server.';
  static const catatanHaidDihapus = 'Catatan haid dihapus.';
  static const haidDitolakServer =
      'Ada catatan haid yang tidak diterima server, biasanya karena tanggalnya '
      'bertabrakan dengan catatan dari HP lain. Periksa kalender di atas.';

  // "Sudah pernah haid?"
  static const sudahPernahHaid = 'Sudah pernah haid?';
  static const sudah = 'Sudah';
  static const keteranganPernahHaid =
      'Dipakai untuk menampilkan kalender haid di Beranda.';
  // Kalimat netral: website admin tidak menampilkan jawaban ini, jadi
  // tidak menyebut siapa yang melihatnya.
  static const keteranganPernahHaidBeranda =
      'Jawabanmu dipakai untuk menampilkan kalender haid di Beranda.';
  static const keteranganPernahHaidProfil =
      'Jawabanmu dipakai untuk menampilkan kalender haid di Beranda. Bisa '
      'diubah kapan saja.';
  static const jawabanDisimpan = 'Jawaban disimpan.';
  static const jawabanGagalDisimpan = 'Jawaban belum tersimpan. Coba lagi.';
  static const tutupTanyaNanti = 'Tutup, tanya nanti';

  // Jadwal saat haid
  static const keteranganJadwalSaatHaid =
      'Selama haid, minum 1 tablet TTD setiap hari. Setelah haid selesai, '
      'jadwal kembali ke hari minum mingguanmu.';
  static String keteranganJadwalHaid(int n) =>
      '${sedangHaidHariKe(n)}. $keteranganJadwalSaatHaid';

  // Panduan penggunaan untuk pengguna baru
  static const panduanPenggunaan = 'Panduan penggunaan';
  static const panduanLanjut = 'Lanjut';
  static const panduanLewati = 'Lewati';
  static const panduanMulai = 'Mulai';
  static String labelLayarPanduan(
    int nomor,
    int jumlah,
    String judul,
    String isi,
  ) => 'Layar $nomor dari $jumlah. $judul. $isi';

  static const panduanSelamatDatangJudul = 'Selamat datang';
  static const panduanSelamatDatangIsi =
      'SIPUTRI mengingatkanmu minum tablet tambah darah (TTD). Lihat sebentar '
      'cara memakainya, ya.';
  static const panduanJadwalJudul = 'Atur jadwalmu';
  static const panduanJadwalIsi =
      'Pilih hari minum dan jamnya di Jadwal. Di luar haid, minum 1 tablet '
      'seminggu; saat haid, 1 tablet setiap hari.';
  static const panduanCatatJudul = 'Catat minummu';
  static const panduanCatatIsi =
      'Saat pengingat berbunyi, ketuk "$sudahMinum" setelah minum TTD, atau '
      '"$tunda15Menit" bila belum sempat.';
  static const panduanHaidJudul = 'Kalender haid';
  static const panduanHaidIsiSudah =
      'Catat saat haidmu mulai dan selesai di Beranda. Selama haid, kamu '
      'diingatkan minum TTD setiap hari.';
  // Kalendernya ada di Beranda; yang ada di Profil adalah jawabannya.
  static const panduanHaidIsiBelum =
      'Kamu menjawab belum pernah haid, jadi kalender haid belum tampil. '
      'Nanti bila sudah, ubah jawabanmu di Profil dan kalendernya muncul di '
      'Beranda.';
  static const panduanHaidIsiBelumDijawab =
      'Bila sudah pernah haid, pilih "$sudah" di Profil. Lalu catat di '
      'Beranda saat haidmu mulai dan selesai.';
  static const panduanRekapJudul = 'Rekap dan belajar';
  static const panduanRekapIsi =
      'Lihat kepatuhanmu di Rekap, lalu baca materi dan kerjakan kuis di '
      'Edukasi. Catatanmu terkirim otomatis ke tim peneliti saat ada '
      'internet.';

  // Penutup panduan: izin notifikasi dan tawaran mengatur jadwal
  static const panduanIzinJudul = 'Nyalakan pengingat';
  static const panduanIzinIsi =
      'SIPUTRI perlu izin notifikasi supaya pengingat minum TTD bisa '
      'berbunyi. Setelah menekan tombol di bawah, pilih "Izinkan".';
  static const panduanIzinkan = 'Izinkan notifikasi';
  static const panduanIzinDitolak =
      'Tidak apa-apa. Pengingat belum bisa berbunyi sampai notifikasi '
      'dinyalakan. Caranya ada di Bantuan pengingat.';
  static const panduanSiapJudul = 'Kamu siap mulai';
  static const panduanSiapIsi =
      'Pilih hari dan jam minum TTD supaya SIPUTRI tahu kapan '
      'mengingatkanmu.';
  static const panduanAturJadwal = 'Atur jadwal sekarang';
  static const panduanKeBeranda = 'Ke Beranda';

  /// [tanggal] `YYYY-MM-DD`, mis. menjadi "5 Des 2026".
  static String tanggalSingkat(String tanggal) {
    final bagian = tanggal.split('-');
    return '${int.parse(bagian[2])} '
        '${namaBulanSingkat[int.parse(bagian[1]) - 1]} ${bagian[0]}';
  }
}
