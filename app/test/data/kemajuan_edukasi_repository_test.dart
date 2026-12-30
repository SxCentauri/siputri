import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/kemajuan_edukasi_repository.dart';
import 'package:siputri/data/local/pemilik_data_repository.dart';

import '../bantuan_tes.dart';

void main() {
  late AppDatabase db;
  late KemajuanEdukasiRepository repo;

  setUp(() {
    db = buatDatabaseTes();
    repo = KemajuanEdukasiRepository(db, waktuSekarang: () => waktuTes);
  });
  tearDown(() => db.close());

  test('awalnya kosong', () async {
    final k = await repo.baca('akun-a');
    expect(k.materiDibaca, isEmpty);
    expect(k.nilaiTerbaik, isEmpty);
    expect(k.totalBenar, 0);
  });

  test('materi dibaca tersimpan sekali, waktu baca pertama tetap', () async {
    await repo.tandaiDibaca('akun-a', 2);
    await repo.tandaiDibaca('akun-a', 2);
    final k = await repo.baca('akun-a');
    expect(k.materiDibaca, {2});
    expect(k.sudahDibaca(2), isTrue);
    expect(k.sudahDibaca(1), isFalse);

    final baris = await db.select(db.kemajuanEdukasi).get();
    expect(baris, hasLength(1));
    expect(baris.single.dibacaPada!.isAtSameMomentAs(waktuTes), isTrue);
  });

  test('nilai terbaik hanya naik, tidak turun saat mengulang', () async {
    await repo.simpanNilai('akun-a', 1, 1);
    expect((await repo.baca('akun-a')).nilaiTerbaik[1], 1);

    await repo.simpanNilai('akun-a', 1, 3);
    expect((await repo.baca('akun-a')).nilaiTerbaik[1], 3);

    await repo.simpanNilai('akun-a', 1, 0);
    await repo.simpanNilai('akun-a', 1, 2);
    expect((await repo.baca('akun-a')).nilaiTerbaik[1], 3);
  });

  test('nilai 0 tetap tercatat sebagai sudah dikerjakan', () async {
    await repo.simpanNilai('akun-a', 4, 0);
    expect((await repo.baca('akun-a')).nilaiTerbaik, {4: 0});
  });

  test(
    'nilai dan tanda baca di materi yang sama tidak saling menimpa',
    () async {
      await repo.simpanNilai('akun-a', 3, 2);
      await repo.tandaiDibaca('akun-a', 3);
      await repo.simpanNilai('akun-a', 3, 1);
      final k = await repo.baca('akun-a');
      expect(k.materiDibaca, {3});
      expect(k.nilaiTerbaik, {3: 2});
    },
  );

  test('status terpisah per pengguna', () async {
    await repo.tandaiDibaca('akun-a', 1);
    await repo.simpanNilai('akun-a', 1, 3);
    await repo.simpanNilai('akun-b', 1, 1);
    await repo.tandaiDibaca('akun-b', 5);

    final a = await repo.baca('akun-a');
    final b = await repo.baca('akun-b');
    expect(a.materiDibaca, {1});
    expect(a.nilaiTerbaik, {1: 3});
    expect(b.materiDibaca, {5});
    expect(b.nilaiTerbaik, {1: 1});
    expect((await repo.baca('akun-c')).nilaiTerbaik, isEmpty);
  });

  test('total benar menjumlahkan nilai terbaik semua kuis', () async {
    await repo.simpanNilai('akun-a', 1, 3);
    await repo.simpanNilai('akun-a', 2, 2);
    await repo.simpanNilai('akun-a', 6, 1);
    expect((await repo.baca('akun-a')).totalBenar, 6);
  });

  test('pantau mengirim kemajuan baru setelah berubah', () async {
    final hasil = repo.pantau('akun-a').map((k) => k.materiDibaca.length);
    final harapan = expectLater(hasil, emitsInOrder([0, 1]));
    await pumpEventQueue();
    await repo.tandaiDibaca('akun-a', 1);
    await harapan;
  });

  test('nomor materi dan nilai di luar batas ditolak', () async {
    expect(() => repo.tandaiDibaca('akun-a', 0), throwsArgumentError);
    expect(() => repo.tandaiDibaca('akun-a', 7), throwsArgumentError);
    expect(() => repo.simpanNilai('akun-a', 1, 4), throwsArgumentError);
    expect(() => repo.simpanNilai('akun-a', 1, -1), throwsArgumentError);
  });

  test('Hapus data di HP ini ikut mengosongkan kemajuan Edukasi', () async {
    await repo.tandaiDibaca('akun-a', 1);
    await repo.simpanNilai('akun-a', 1, 2);
    await PemilikDataRepository(db).hapusSemuaData();
    expect(await db.select(db.kemajuanEdukasi).get(), isEmpty);
  });
}
