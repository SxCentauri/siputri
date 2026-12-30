import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/pemilik_data_repository.dart';
import 'package:siputri/data/local/profil_pengguna_repository.dart';

import '../bantuan_tes.dart';

/// Penanda "panduan sudah pernah tampil" per akun.
void main() {
  late AppDatabase db;
  late ProfilPenggunaRepository repo;

  setUp(() {
    db = buatDatabaseTes();
    repo = ProfilPenggunaRepository(db, waktuSekarang: () => waktuTes);
  });
  tearDown(() => db.close());

  test('hanya sekali per akun, akun lain tidak terpengaruh', () async {
    expect(await repo.ambilGiliranPanduan('akun-a'), isTrue);
    expect(await repo.ambilGiliranPanduan('akun-a'), isFalse);
    expect(await repo.ambilGiliranPanduan('akun-b'), isTrue);
    expect(await repo.ambilGiliranPanduan('akun-a'), isFalse);
  });

  test('akun lama: jawaban haid dan kartu tidak berubah', () async {
    await repo.simpanPernahHaid('akun-a', false);
    await repo.tutupKartuTanya('akun-a');
    expect(await repo.ambilGiliranPanduan('akun-a'), isTrue);

    final profil = await repo.baca('akun-a');
    expect(profil?.pernahHaid, isFalse);
    expect(profil?.kartuTanyaDitutup, isTrue);

    // Mengubah jawaban sesudahnya tidak menghapus penanda.
    await repo.simpanPernahHaid('akun-a', true);
    expect(await repo.ambilGiliranPanduan('akun-a'), isFalse);
  });

  test('penanda tidak masuk antrean kirim', () async {
    await repo.ambilGiliranPanduan('akun-a');
    expect(await db.select(db.antreanKirim).get(), isEmpty);
  });

  test('"Hapus data di HP ini" ikut menghapus penanda', () async {
    await repo.ambilGiliranPanduan('akun-a');
    await PemilikDataRepository(db).hapusSemuaData();
    expect(await repo.ambilGiliranPanduan('akun-a'), isTrue);
  });
}
