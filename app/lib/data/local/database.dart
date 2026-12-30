import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tabel.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    Jadwal,
    LogMinum,
    Tunda,
    AntreanKirim,
    PengaturanSinkron,
    KemajuanEdukasi,
    PeriodeHaid,
    ProfilPengguna,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Dipakai tes untuk membuka database di memori.
  AppDatabase(super.executor);

  /// Database sebenarnya di HP, berkas `siputri.sqlite`.
  AppDatabase.bawaan() : super(driftDatabase(name: 'siputri'));

  @override
  /// Versi 2: kolom penanda item ditolak di antrean kirim dan pemilik data
  /// di pengaturan sinkron.
  /// Versi 3: tabel kemajuan Edukasi.
  /// Versi 4: kalender haid, tabel periode haid dan profil pengguna, dan
  /// jenis antrean baru.
  /// Versi 5: kolom hari minum mingguan pada jadwal.
  /// Versi 6: penanda panduan penggunaan pada profil pengguna.
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      // Baris tunggal pengaturan sinkron dibuat sejak awal.
      await into(pengaturanSinkron).insert(const PengaturanSinkronCompanion());
    },
    onUpgrade: (migrator, dari, ke) async {
      // Hanya menambah kolom yang boleh kosong atau berisi bawaan, sehingga
      // data lama tidak berubah. Isolate tombol notifikasi memakai kelas ini
      // juga, jadi bila ia membuka berkas lebih dulu, ia yang menjalankan
      // migrasi. Wajib diuji di HP dengan menekan tombol notifikasi saat
      // aplikasi tertutup, sebelum aplikasi dibuka.
      if (dari < 2) {
        await migrator.addColumn(antreanKirim, antreanKirim.alasanDitolak);
        await migrator.addColumn(antreanKirim, antreanKirim.jumlahDitolak);
        await migrator.addColumn(antreanKirim, antreanKirim.ditolakPada);
        await migrator.addColumn(
          pengaturanSinkron,
          pengaturanSinkron.pemilikId,
        );
        await migrator.addColumn(
          pengaturanSinkron,
          pengaturanSinkron.terakhirSinkron,
        );
      }
      if (dari < 3) {
        // Tabel baru, tidak menyentuh tabel lama.
        await migrator.createTable(kemajuanEdukasi);
      }
      if (dari < 4) {
        await migrator.createTable(periodeHaid);
        await migrator.createTable(profilPengguna);
        // CHECK pada kolom `jenis` tidak bisa diubah di SQLite, jadi tabel
        // antrean disusun ulang oleh drift dengan isi yang sama.
        await migrator.alterTable(TableMigration(antreanKirim));
        // Sinkron berikutnya menjadi sinkron penuh, agar periode haid dan
        // jawaban yang sudah ada di server (dari HP lain) ikut terambil.
        // Versi lama membuang data itu dari balasan. Data lokal tidak
        // berubah; balasan diterapkan dengan aturan biasa.
        await customStatement('UPDATE pengaturan_sinkron SET sejak = NULL');
      }
      if (dari < 5) {
        // Kolom baru boleh kosong: jadwal lama tetap ada tanpa hari dan
        // tidak dimigrasi paksa. Pengguna diminta memilih hari di Beranda.
        await migrator.addColumn(jadwal, jadwal.hariMinggu);
      }
      // Di bawah versi 4 tabel profil_pengguna baru dibuat di atas dengan
      // semua kolom terbaru, jadi kolom ini tidak boleh ditambah lagi.
      if (dari >= 4 && dari < 6) {
        await migrator.addColumn(
          profilPengguna,
          profilPengguna.panduanDitampilkan,
        );
      }
    },
    beforeOpen: (details) async {
      // SQLite tidak memeriksa REFERENCES kecuali diaktifkan.
      await customStatement('PRAGMA foreign_keys = ON');
      // Tombol notifikasi menulis lewat koneksi kedua di isolate latar
      // belakang. WAL: membaca tidak menunggu yang menulis.
      // busy_timeout: penulis kedua menunggu sampai 5 detik, tidak langsung
      // gagal dengan "database is locked". Keduanya berlaku per koneksi
      // (WAL tersimpan di berkas), jadi dijalankan setiap kali dibuka.
      await customStatement('PRAGMA busy_timeout = 5000');
      await customSelect('PRAGMA journal_mode = WAL').get();
    },
  );
}
