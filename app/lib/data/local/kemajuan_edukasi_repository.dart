import 'package:drift/drift.dart';

import 'database.dart';

/// Ringkasan kemajuan Edukasi satu akun.
class RingkasanKemajuan {
  const RingkasanKemajuan({
    this.materiDibaca = const {},
    this.nilaiTerbaik = const {},
  });

  /// Nomor materi (1-6) yang sudah selesai dibaca.
  final Set<int> materiDibaca;

  /// Nilai terbaik (0-3) per nomor kuis. Kuis yang belum pernah
  /// dikerjakan tidak ada di sini.
  final Map<int, int> nilaiTerbaik;

  bool sudahDibaca(int nomorMateri) => materiDibaca.contains(nomorMateri);

  /// Jumlah soal yang pernah dijawab benar, dari nilai terbaik tiap kuis.
  int get totalBenar => nilaiTerbaik.values.fold(0, (a, b) => a + b);
}

/// Menyimpan kemajuan Edukasi di HP. Data ini tidak masuk antrean
/// kirim dan tidak dikirim ke server. Setiap baris memakai id pengguna,
/// sehingga akun lain di HP yang sama mulai dari kosong.
class KemajuanEdukasiRepository {
  KemajuanEdukasiRepository(this._db, {required this.waktuSekarang});

  final AppDatabase _db;
  final DateTime Function() waktuSekarang;

  /// Kemajuan [penggunaId], diperbarui setiap kali datanya berubah.
  Stream<RingkasanKemajuan> pantau(String penggunaId) {
    final kueri = _db.select(_db.kemajuanEdukasi)
      ..where((t) => t.penggunaId.equals(penggunaId));
    return kueri.watch().map(_ringkas);
  }

  /// Kemajuan [penggunaId] saat ini (dipakai tes).
  Future<RingkasanKemajuan> baca(String penggunaId) async {
    final kueri = _db.select(_db.kemajuanEdukasi)
      ..where((t) => t.penggunaId.equals(penggunaId));
    return _ringkas(await kueri.get());
  }

  /// Menandai materi sudah dibaca. Waktu baca pertama tidak ditimpa bila
  /// materi dibaca ulang.
  Future<void> tandaiDibaca(String penggunaId, int nomorMateri) {
    _periksaNomor(nomorMateri);
    return _db.transaction(() async {
      final lama = await _baris(penggunaId, nomorMateri);
      if (lama == null) {
        await _db
            .into(_db.kemajuanEdukasi)
            .insert(
              KemajuanEdukasiCompanion.insert(
                penggunaId: penggunaId,
                nomorMateri: nomorMateri,
                dibacaPada: Value(waktuSekarang().toUtc()),
              ),
            );
      } else if (lama.dibacaPada == null) {
        await _perbarui(
          lama,
          KemajuanEdukasiCompanion(dibacaPada: Value(waktuSekarang().toUtc())),
        );
      }
    });
  }

  /// Menyimpan hasil kuis. Nilai hanya disimpan bila lebih tinggi dari
  /// nilai terbaik sebelumnya, jadi mengulang kuis tidak menurunkannya.
  Future<void> simpanNilai(String penggunaId, int nomorMateri, int nilai) {
    _periksaNomor(nomorMateri);
    if (nilai < 0 || nilai > 3) {
      throw ArgumentError.value(nilai, 'nilai', 'harus 0 sampai 3');
    }
    return _db.transaction(() async {
      final lama = await _baris(penggunaId, nomorMateri);
      if (lama == null) {
        await _db
            .into(_db.kemajuanEdukasi)
            .insert(
              KemajuanEdukasiCompanion.insert(
                penggunaId: penggunaId,
                nomorMateri: nomorMateri,
                nilaiTerbaik: Value(nilai),
              ),
            );
      } else if (lama.nilaiTerbaik == null || nilai > lama.nilaiTerbaik!) {
        await _perbarui(
          lama,
          KemajuanEdukasiCompanion(nilaiTerbaik: Value(nilai)),
        );
      }
    });
  }

  Future<KemajuanEdukasiData?> _baris(String penggunaId, int nomorMateri) {
    final kueri = _db.select(_db.kemajuanEdukasi)
      ..where(
        (t) =>
            t.penggunaId.equals(penggunaId) & t.nomorMateri.equals(nomorMateri),
      );
    return kueri.getSingleOrNull();
  }

  Future<void> _perbarui(
    KemajuanEdukasiData lama,
    KemajuanEdukasiCompanion isi,
  ) {
    final kueri = _db.update(_db.kemajuanEdukasi)
      ..where(
        (t) =>
            t.penggunaId.equals(lama.penggunaId) &
            t.nomorMateri.equals(lama.nomorMateri),
      );
    return kueri.write(isi);
  }

  static RingkasanKemajuan _ringkas(List<KemajuanEdukasiData> baris) {
    return RingkasanKemajuan(
      materiDibaca: {
        for (final b in baris)
          if (b.dibacaPada != null) b.nomorMateri,
      },
      nilaiTerbaik: {
        for (final b in baris)
          if (b.nilaiTerbaik != null) b.nomorMateri: b.nilaiTerbaik!,
      },
    );
  }

  static void _periksaNomor(int nomorMateri) {
    if (nomorMateri < 1 || nomorMateri > 6) {
      throw ArgumentError.value(nomorMateri, 'nomorMateri', 'harus 1 sampai 6');
    }
  }
}
