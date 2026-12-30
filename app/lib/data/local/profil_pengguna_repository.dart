import 'package:drift/drift.dart';

import '../sync/antrean_kirim.dart';
import 'database.dart';

/// Jawaban "Sudah pernah haid?" per akun. Disimpan di HP
/// lalu dikirim lewat objek `profil` di `/sinkron` (satu-satunya jalur
/// tulis yang ada di server).
class ProfilPenggunaRepository {
  ProfilPenggunaRepository(this._db, {DateTime Function()? waktuSekarang})
    : _waktuSekarang = waktuSekarang ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _waktuSekarang;

  /// Profil [penggunaId], atau `null` bila belum ada baris sama sekali.
  Stream<ProfilPenggunaData?> pantau(String penggunaId) {
    return _kueri(penggunaId).watchSingleOrNull();
  }

  Future<ProfilPenggunaData?> baca(String penggunaId) {
    return _kueri(penggunaId).getSingleOrNull();
  }

  /// Menyimpan jawaban dan memasukkannya ke antrean kirim.
  Future<void> simpanPernahHaid(String penggunaId, bool pernahHaid) {
    return _db.transaction(() async {
      final sekarang = _waktuSekarang().toUtc();
      await _db
          .into(_db.profilPengguna)
          .insert(
            ProfilPenggunaCompanion.insert(
              penggunaId: penggunaId,
              pernahHaid: Value(pernahHaid),
              diperbaruiPada: Value(sekarang),
            ),
            onConflict: DoUpdate(
              (_) => ProfilPenggunaCompanion(
                pernahHaid: Value(pernahHaid),
                diperbaruiPada: Value(sekarang),
              ),
            ),
          );
      await tambahKeAntrean(
        _db,
        jenis: JenisData.profil,
        dataId: penggunaId,
        waktu: sekarang,
      );
    });
  }

  /// Menutup kartu "Sudah pernah haid?" di Beranda. Hanya di HP.
  Future<void> tutupKartuTanya(String penggunaId) {
    return _db
        .into(_db.profilPengguna)
        .insert(
          ProfilPenggunaCompanion.insert(
            penggunaId: penggunaId,
            kartuTanyaDitutup: const Value(true),
          ),
          onConflict: DoUpdate(
            (_) =>
                const ProfilPenggunaCompanion(kartuTanyaDitutup: Value(true)),
          ),
        );
  }

  /// Apakah panduan penggunaan harus tampil sendiri sekarang.
  /// Mengembalikan true hanya sekali per akun: penandanya langsung disimpan
  /// di sini, sebelum panduan tampil. Bila penanda gagal dibaca atau gagal
  /// disimpan, galat dilempar dan pemanggil tidak menampilkan panduan, agar
  /// panduan tidak muncul lagi setiap kali aplikasi dibuka.
  Future<bool> ambilGiliranPanduan(String penggunaId) {
    return _db.transaction(() async {
      final profil = await _kueri(penggunaId).getSingleOrNull();
      if (profil?.panduanDitampilkan ?? false) return false;
      await _db
          .into(_db.profilPengguna)
          .insert(
            ProfilPenggunaCompanion.insert(
              penggunaId: penggunaId,
              panduanDitampilkan: const Value(true),
            ),
            onConflict: DoUpdate(
              (_) => const ProfilPenggunaCompanion(
                panduanDitampilkan: Value(true),
              ),
            ),
          );
      return true;
    });
  }

  SimpleSelectStatement<$ProfilPenggunaTable, ProfilPenggunaData> _kueri(
    String penggunaId,
  ) {
    return _db.select(_db.profilPengguna)
      ..where((t) => t.penggunaId.equals(penggunaId));
  }
}
