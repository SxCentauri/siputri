// Pola resmi drift untuk CHECK, mis. `status.isIn(...)` di dalam getter
// `status`, dianggap lint sebagai getter yang memanggil dirinya sendiri.
// Drift hanya membaca kode ini saat generate, jadi aman diabaikan.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

// Tabel lokal di HP. Kolom mengikuti docs/04-database.md, dengan perbedaan
// berikut:
// - Tanggal disimpan sebagai teks `YYYY-MM-DD` dan jam sebagai teks `HH:MM`.
// - Waktu (DateTime) selalu disimpan dalam UTC.
// - Tidak ada `pengguna_id` dan `diterima_server_pada`: isi database di HP
//   selalu milik satu pengguna, dan kedua kolom itu diisi oleh server.

/// Cerminan tabel `jadwal` di server.
class Jadwal extends Table {
  /// UUID v4 yang dibuat di HP.
  TextColumn get id => text()();
  TextColumn get jam => text()();
  TextColumn get zonaWaktu =>
      text().withDefault(const Constant('Asia/Jakarta'))();
  TextColumn get tanggalMulai => text()();

  /// Kosong berarti jadwal masih berjalan.
  TextColumn get tanggalSelesai => text().nullable()();

  /// Hari minum mingguan: 1 (Senin) sampai 7 (Minggu), sama dengan server.
  /// Kosong untuk jadwal lama yang belum memilih hari. Tidak pernah diubah;
  /// mengganti hari berarti jadwal baru.
  IntColumn get hariMinggu =>
      integer().nullable().check(hariMinggu.isBetweenValues(1, 7))();

  /// Penghapusan lunak, agar penghapusan bisa dikirim ke server.
  DateTimeColumn get dihapusPada => dateTime().nullable()();
  DateTimeColumn get dibuatPada => dateTime()();
  DateTimeColumn get diperbaruiPada => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (tanggal_selesai IS NULL OR tanggal_selesai >= tanggal_mulai)',
  ];
}

/// Cerminan tabel `log_minum` di server.
/// Status `belum` dan `terlewat` tidak disimpan, melainkan dihitung.
class LogMinum extends Table {
  TextColumn get id => text()();
  TextColumn get jadwalId => text().references(Jadwal, #id)();
  TextColumn get tanggalTerjadwal => text()();
  TextColumn get status =>
      text().check(status.isIn(const ['diminum', 'dilewati']))();
  IntColumn get jumlahTunda => integer()
      .withDefault(const Constant(0))
      .check(jumlahTunda.isBetweenValues(0, 3))();
  DateTimeColumn get dikonfirmasiPada => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  /// Satu jadwal hanya punya satu log per tanggal.
  @override
  List<Set<Column>> get uniqueKeys => [
    {jadwalId, tanggalTerjadwal},
  ];
}

/// Hitungan tunda sebelum pengguna mencatat log. Hanya ada di HP.
/// Saat log dicatat, nilainya disalin ke `log_minum.jumlah_tunda`.
class Tunda extends Table {
  TextColumn get jadwalId => text().references(Jadwal, #id)();
  TextColumn get tanggalTerjadwal => text()();
  IntColumn get jumlahTunda =>
      integer().check(jumlahTunda.isBetweenValues(0, 3))();

  @override
  Set<Column> get primaryKey => {jadwalId, tanggalTerjadwal};
}

/// Antrean kirim (outbox): daftar data yang berubah dan belum terkirim ke server.
/// Isinya hanya penunjuk. Data terbaru dibaca dari tabelnya saat sinkron.
class AntreanKirim extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// `jadwal`, `log_minum`, `periode_haid`, atau `profil`.
  TextColumn get jenis => text().check(
    jenis.isIn(const ['jadwal', 'log_minum', 'periode_haid', 'profil']),
  )();
  TextColumn get dataId => text()();
  DateTimeColumn get dibuatPada => dateTime()();

  /// Alasan dari daftar `ditolak` balasan /sinkron terakhir untuk entri ini.
  /// Kosong bila belum pernah ditolak.
  TextColumn get alasanDitolak => text().nullable()();

  /// Berapa kali entri ini ditolak server. Dipakai untuk berhenti mengirim
  /// ulang alasan yang mungkin sementara.
  IntColumn get jumlahDitolak => integer().withDefault(const Constant(0))();

  /// Kapan terakhir ditolak (UTC), untuk jeda sebelum dicoba lagi.
  DateTimeColumn get ditolakPada => dateTime().nullable()();
}

/// Satu baris saja (id selalu 1) untuk menyimpan keadaan sinkron.
class PengaturanSinkron extends Table {
  IntColumn get id =>
      integer().withDefault(const Constant(1)).check(id.equals(1))();

  /// Nilai `waktu_server` dari sinkron sukses terakhir, disimpan apa adanya
  /// seperti yang dikirim server. Kosong sebelum sinkron pertama.
  TextColumn get sejak => text().nullable()();

  /// Id akun pemilik data di HP ini, diisi saat pertama kali masuk atau
  /// daftar. Akun lain tidak bisa masuk sebelum data dihapus.
  /// Tetap tersimpan setelah keluar.
  TextColumn get pemilikId => text().nullable()();

  /// Waktu HP saat sinkron terakhir berhasil (UTC), untuk ditampilkan.
  DateTimeColumn get terakhirSinkron => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Kemajuan Edukasi per akun: materi yang sudah dibaca dan nilai kuis
/// terbaik. Hanya ada di HP dan tidak dikirim ke server. Kuncinya
/// memakai id pengguna agar dua akun di satu HP tidak tercampur.
class KemajuanEdukasi extends Table {
  TextColumn get penggunaId => text()();

  /// Nomor materi 1 sampai 6 (sama dengan nomor kuisnya).
  IntColumn get nomorMateri =>
      integer().check(nomorMateri.isBetweenValues(1, 6))();

  /// Kapan materi pertama kali selesai dibaca (UTC). Kosong bila belum.
  DateTimeColumn get dibacaPada => dateTime().nullable()();

  /// Nilai terbaik kuis materi ini (0 sampai 3). Kosong bila belum pernah
  /// mengerjakan. Hanya pernah naik.
  IntColumn get nilaiTerbaik =>
      integer().nullable().check(nilaiTerbaik.isBetweenValues(0, 3))();

  @override
  Set<Column> get primaryKey => {penggunaId, nomorMateri};
}

/// Periode haid per akun. Hanya tanggal mulai dan selesai:
/// tanpa gejala, catatan, atau lokasi. Tanggal disimpan sebagai teks
/// `YYYY-MM-DD` (tanggal lokal HP, tanpa jam), jadi tidak bergeser zona.
/// Kuncinya memakai id pengguna agar akun lain di HP yang sama tidak bisa
/// melihatnya. Perubahan yang belum terkirim ditandai lewat antrean kirim
/// (jenis `periode_haid`), sama dengan jadwal.
class PeriodeHaid extends Table {
  /// UUID v4 yang dibuat di HP.
  TextColumn get id => text()();
  TextColumn get penggunaId => text()();
  TextColumn get mulai => text()();

  /// Kosong berarti haid masih berjalan.
  TextColumn get selesai => text().nullable()();

  /// Penghapusan lunak untuk membatalkan salah tekan.
  DateTimeColumn get dihapusPada => dateTime().nullable()();
  DateTimeColumn get dibuatPada => dateTime()();
  DateTimeColumn get diperbaruiPada => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (selesai IS NULL OR selesai >= mulai)',
  ];
}

/// Data diri akun yang disimpan di HP. Saat ini hanya
/// jawaban "Sudah pernah haid?".
class ProfilPengguna extends Table {
  TextColumn get penggunaId => text()();

  /// `true` Sudah, `false` Belum, kosong bila belum dijawab.
  BoolColumn get pernahHaid => boolean().nullable()();

  /// Kapan jawaban terakhir diubah (UTC). Server memakai "terbaru menang".
  DateTimeColumn get diperbaruiPada => dateTime().nullable()();

  /// Kartu "Sudah pernah haid?" di Beranda sudah ditutup (tombol X).
  /// Hanya di HP, tidak dikirim ke server.
  BoolColumn get kartuTanyaDitutup =>
      boolean().withDefault(const Constant(false))();

  /// Panduan penggunaan sudah pernah tampil sendiri untuk akun ini.
  /// Hanya di HP, tidak dikirim ke server.
  BoolColumn get panduanDitampilkan =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {penggunaId};
}
