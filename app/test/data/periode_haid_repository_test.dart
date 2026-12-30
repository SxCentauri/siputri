import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/core/aturan_haid.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/periode_haid_repository.dart';
import 'package:siputri/data/local/profil_pengguna_repository.dart';

import '../bantuan_tes.dart';

void main() {
  late AppDatabase db;
  late PeriodeHaidRepository repo;
  const akunA = 'akun-a';
  const akunB = 'akun-b';

  setUp(() {
    db = buatDatabaseTes();
    // waktuTes: 10 Des 2026 09:00 WIB.
    repo = PeriodeHaidRepository(
      db,
      waktuSekarang: () => waktuTes,
      zonaPerangkat: 'Asia/Jakarta',
    );
  });

  tearDown(() => db.close());

  Future<List<AntreanKirimData>> antreanHaid() => (db.select(
    db.antreanKirim,
  )..where((a) => a.jenis.equals('periode_haid'))).get();

  Matcher kesalahan(JenisKesalahanHaid jenis) =>
      throwsA(isA<KesalahanHaid>().having((k) => k.jenis, 'jenis', jenis));

  test('mulai haid dengan tanggal lalu tersimpan dan masuk antrean', () async {
    final id = await repo.mulaiHaid(akunA, '2026-12-01');

    final berjalan = await repo.periodeBerjalan(akunA);
    expect(berjalan!.id, id);
    expect(berjalan.mulai, '2026-12-01');
    expect(berjalan.selesai, isNull);
    expect((await antreanHaid()).single.dataId, id);
  });

  test('tanggal masa depan ditolak dan tidak menyimpan apa pun', () async {
    await expectLater(
      repo.mulaiHaid(akunA, '2026-12-11'),
      kesalahan(JenisKesalahanHaid.tanggalMasaDepan),
    );
    expect(await db.select(db.periodeHaid).get(), isEmpty);
    expect(await antreanHaid(), isEmpty);
  });

  test('hari ini memakai zona HP, bukan UTC', () async {
    // 10 Des 23:30 WIB = 10 Des 16:30 UTC; 11 Des belum tiba di WIB.
    final malam = PeriodeHaidRepository(
      db,
      waktuSekarang: () => DateTime.utc(2026, 12, 10, 16, 30),
      zonaPerangkat: 'Asia/Jakarta',
    );
    await expectLater(
      malam.mulaiHaid(akunA, '2026-12-11'),
      kesalahan(JenisKesalahanHaid.tanggalMasaDepan),
    );
    // 00:30 WIB 11 Des = 10 Des 17:30 UTC: 11 Des sudah hari ini.
    final lewatTengahMalam = PeriodeHaidRepository(
      db,
      waktuSekarang: () => DateTime.utc(2026, 12, 10, 17, 30),
      zonaPerangkat: 'Asia/Jakarta',
    );
    await lewatTengahMalam.mulaiHaid(akunA, '2026-12-11');
  });

  test('hanya satu haid berjalan', () async {
    await repo.mulaiHaid(akunA, '2026-12-08');
    await expectLater(
      repo.mulaiHaid(akunA, '2026-12-10'),
      kesalahan(JenisKesalahanHaid.sudahAdaPeriodeBerjalan),
    );
    expect(await repo.riwayatPeriode(akunA), hasLength(1));
  });

  test('selesai menutup haid berjalan dan memperbarui waktu', () async {
    final id = await repo.mulaiHaid(akunA, '2026-12-08');
    await repo.selesaiHaid(akunA, '2026-12-10');

    expect(await repo.periodeBerjalan(akunA), isNull);
    final baris = (await repo.riwayatPeriode(akunA)).single;
    expect(baris.id, id);
    expect(baris.selesai, '2026-12-10');
    expect(await antreanHaid(), hasLength(2), reason: 'buka dan tutup');
  });

  test('selesai tanpa haid berjalan ditolak', () async {
    await expectLater(
      repo.selesaiHaid(akunA, '2026-12-10'),
      kesalahan(JenisKesalahanHaid.tidakAdaPeriodeBerjalan),
    );
  });

  test('selesai sebelum mulai dan di masa depan ditolak', () async {
    await repo.mulaiHaid(akunA, '2026-12-08');
    await expectLater(
      repo.selesaiHaid(akunA, '2026-12-07'),
      kesalahan(JenisKesalahanHaid.selesaiSebelumMulai),
    );
    await expectLater(
      repo.selesaiHaid(akunA, '2026-12-11'),
      kesalahan(JenisKesalahanHaid.tanggalMasaDepan),
    );
    expect(await repo.periodeBerjalan(akunA), isNotNull);
  });

  test('lebih dari 31 hari ditolak', () async {
    await expectLater(
      repo.mulaiHaid(akunA, '2026-11-09'),
      kesalahan(JenisKesalahanHaid.terlaluLama),
    );
    await repo.mulaiHaid(akunA, '2026-11-10');
    // Selesai hari ini = 31 hari: masih sah.
    await repo.selesaiHaid(akunA, '2026-12-10');
  });

  test('haid baru tidak boleh bersentuhan dengan haid lama', () async {
    await repo.mulaiHaid(akunA, '2026-12-01');
    await repo.selesaiHaid(akunA, '2026-12-05');
    await expectLater(
      repo.mulaiHaid(akunA, '2026-12-05'),
      kesalahan(JenisKesalahanHaid.bertumpangTindih),
    );
    await repo.mulaiHaid(akunA, '2026-12-06');
  });

  test('batalkan menghapus lunak dan masuk antrean', () async {
    final id = await repo.mulaiHaid(akunA, '2026-12-09');
    await repo.batalkanPeriode(akunA, id);

    expect(await repo.riwayatPeriode(akunA), isEmpty);
    final baris = await db.select(db.periodeHaid).getSingle();
    expect(baris.dihapusPada, isNotNull);
    expect(await antreanHaid(), hasLength(2));
    // Setelah dibatalkan, haid baru boleh dicatat di tanggal yang sama.
    await repo.mulaiHaid(akunA, '2026-12-09');
  });

  test('akun lain tidak melihat dan tidak bisa membatalkan', () async {
    final id = await repo.mulaiHaid(akunA, '2026-12-08');

    expect(await repo.riwayatPeriode(akunB), isEmpty);
    expect(await repo.periodeBerjalan(akunB), isNull);
    await expectLater(
      repo.batalkanPeriode(akunB, id),
      kesalahan(JenisKesalahanHaid.tidakDitemukan),
    );
    // Haid akun B tidak terhalang haid akun A.
    await repo.mulaiHaid(akunB, '2026-12-08');
    expect(await repo.riwayatPeriode(akunA), hasLength(1));
  });

  test('pantau mengikuti perubahan', () async {
    final urutan = <String?>[];
    final langganan = repo
        .pantauPeriodeBerjalan(akunA)
        .listen((p) => urutan.add(p?.mulai));
    await pumpEventQueue();
    await repo.mulaiHaid(akunA, '2026-12-09');
    await pumpEventQueue();
    await repo.selesaiHaid(akunA, '2026-12-10');
    await pumpEventQueue();
    await langganan.cancel();
    expect(urutan, [null, '2026-12-09', null]);
  });

  group('profil pengguna', () {
    late ProfilPenggunaRepository profil;

    setUp(() {
      profil = ProfilPenggunaRepository(db, waktuSekarang: () => waktuTes);
    });

    test('jawaban tersimpan per akun dan masuk antrean', () async {
      await profil.simpanPernahHaid(akunA, true);

      final a = await profil.baca(akunA);
      expect(a!.pernahHaid, isTrue);
      expect(a.diperbaruiPada!.toUtc(), waktuTes);
      expect(await profil.baca(akunB), isNull);
      final antrean = await (db.select(
        db.antreanKirim,
      )..where((t) => t.jenis.equals('profil'))).getSingle();
      expect(antrean.dataId, akunA);
    });

    test('menutup kartu tidak mengubah jawaban dan tidak dikirim', () async {
      await profil.simpanPernahHaid(akunA, false);
      await profil.tutupKartuTanya(akunA);
      await profil.tutupKartuTanya(akunB);

      final a = await profil.baca(akunA);
      expect(a!.pernahHaid, isFalse);
      expect(a.kartuTanyaDitutup, isTrue);
      final b = await profil.baca(akunB);
      expect(b!.pernahHaid, isNull);
      expect(await db.select(db.antreanKirim).get(), hasLength(1));
    });
  });
}
