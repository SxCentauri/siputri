import 'package:drift/drift.dart';

import 'database.dart';

/// Pemilik data di HP ini. Satu HP hanya menyimpan data satu akun,
/// karena tabel lokal tidak punya kolom `pengguna_id`.
class PemilikDataRepository {
  PemilikDataRepository(this._db);

  final AppDatabase _db;

  /// Id akun pemilik, atau `null` bila belum pernah ada yang masuk.
  Future<String?> bacaPemilik() async {
    final baris = await _db.select(_db.pengaturanSinkron).getSingle();
    return baris.pemilikId;
  }

  /// Menandai [penggunaId] sebagai pemilik. Data yang sudah ada di HP
  /// (mis. dibuat sebelum fitur masuk ada) ikut menjadi miliknya dan
  /// terkirim saat sinkron.
  Future<void> setelPemilik(String penggunaId) {
    return _db
        .update(_db.pengaturanSinkron)
        .write(PengaturanSinkronCompanion(pemilikId: Value(penggunaId)));
  }

  /// Jumlah data (jadwal, log, periode haid, profil) yang belum diterima server.
  Future<int> jumlahBelumTerkirim() async {
    final baris = await _db
        .customSelect(
          'SELECT COUNT(*) AS jumlah FROM '
          '(SELECT DISTINCT jenis, data_id FROM antrean_kirim)',
          readsFrom: {_db.antreanKirim},
        )
        .getSingle();
    return baris.read<int>('jumlah');
  }

  /// Menghapus seluruh data di HP agar akun lain bisa masuk. Baris
  /// pengaturan dikosongkan, bukan dihapus. Pengingat dibatalkan pemanggil
  /// dengan menyusun ulang pengingat dari tabel yang sudah kosong.
  Future<void> hapusSemuaData() {
    return _db.transaction(() async {
      // Urutan mengikuti kunci asing: log dan tunda dulu, baru jadwal.
      await _db.delete(_db.logMinum).go();
      await _db.delete(_db.tunda).go();
      await _db.delete(_db.antreanKirim).go();
      await _db.delete(_db.jadwal).go();
      // Kemajuan Edukasi ikut dihapus: "Hapus data di HP ini" berarti
      // semua data, termasuk yang tidak pernah dikirim ke server.
      await _db.delete(_db.kemajuanEdukasi).go();
      // Data haid dan jawaban "Sudah pernah haid?" ikut dihapus.
      await _db.delete(_db.periodeHaid).go();
      await _db.delete(_db.profilPengguna).go();
      await _db
          .update(_db.pengaturanSinkron)
          .write(
            const PengaturanSinkronCompanion(
              sejak: Value(null),
              pemilikId: Value(null),
              terakhirSinkron: Value(null),
            ),
          );
    });
  }
}
