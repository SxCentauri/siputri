import '../local/database.dart';

/// Jenis data yang bisa masuk antrean kirim.
enum JenisData {
  jadwal('jadwal'),
  logMinum('log_minum'),
  periodeHaid('periode_haid'),

  /// Jawaban `pernah_haid`. `data_id` berisi id pengguna.
  profil('profil');

  const JenisData(this.nilai);

  /// Nilai yang disimpan di kolom `antrean_kirim.jenis`.
  final String nilai;
}

/// Menambah satu entri antrean kirim.
/// Harus dipanggil di dalam transaksi yang sama dengan perubahan datanya,
/// agar perubahan dan antreannya tersimpan bersama atau gagal bersama.
Future<void> tambahKeAntrean(
  AppDatabase db, {
  required JenisData jenis,
  required String dataId,
  required DateTime waktu,
}) {
  return db
      .into(db.antreanKirim)
      .insert(
        AntreanKirimCompanion.insert(
          jenis: jenis.nilai,
          dataId: dataId,
          dibuatPada: waktu.toUtc(),
        ),
      );
}
