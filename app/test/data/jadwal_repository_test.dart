import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/kesalahan_data.dart';

void main() {
  late AppDatabase db;
  late DateTime sekarang;
  late JadwalRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    sekarang = DateTime.utc(2026, 12, 10, 2, 0); // 09:00 WIB
    repo = JadwalRepository(db, waktuSekarang: () => sekarang);
  });

  tearDown(() => db.close());

  Future<List<JadwalData>> semuaBaris() => db.select(db.jadwal).get();
  Future<List<AntreanKirimData>> antrean() => db.select(db.antreanKirim).get();

  test('buat jadwal menulis satu jadwal dan satu entri antrean', () async {
    final id = await repo.buatJadwal(jam: '07:00', tanggalMulai: '2026-12-01');

    final jadwal = await semuaBaris();
    expect(jadwal, hasLength(1));
    expect(jadwal.single.id, id);
    expect(jadwal.single.zonaWaktu, 'Asia/Jakarta');

    final isiAntrean = await antrean();
    expect(isiAntrean, hasLength(1));
    expect(isiAntrean.single.jenis, 'jadwal');
    expect(isiAntrean.single.dataId, id);
  });

  test('jam yang tidak berbentuk HH:MM ditolak', () {
    expect(
      () => repo.buatJadwal(jam: '7:00', tanggalMulai: '2026-12-01'),
      throwsArgumentError,
    );
  });

  test(
    'ubah jam menghasilkan dua jadwal dan satu entri antrean per perubahan',
    () async {
      final idLama = await repo.buatJadwal(
        jam: '07:00',
        tanggalMulai: '2026-12-01',
      );
      final antreanSebelum = (await antrean()).length;

      final idBaru = await repo.ubahJam(jadwalId: idLama, jamBaru: '19:00');

      final jadwal = await semuaBaris();
      expect(jadwal, hasLength(2));

      final lama = jadwal.firstWhere((j) => j.id == idLama);
      expect(lama.tanggalSelesai, '2026-12-09', reason: 'ditutup kemarin');
      expect(lama.dihapusPada, isNull);

      final baru = jadwal.firstWhere((j) => j.id == idBaru);
      expect(baru.jam, '19:00');
      expect(baru.tanggalMulai, '2026-12-10', reason: 'mulai hari ini');

      final entriBaru = (await antrean()).skip(antreanSebelum).toList();
      expect(entriBaru, hasLength(2));
      expect(entriBaru.map((e) => e.dataId), containsAll([idLama, idBaru]));
    },
  );

  test(
    'ubah jam pada jadwal yang mulai hari ini menghapus lunak jadwal lama',
    () async {
      final idLama = await repo.buatJadwal(
        jam: '07:00',
        tanggalMulai: '2026-12-10',
      );

      final idBaru = await repo.ubahJam(jadwalId: idLama, jamBaru: '08:00');

      final jadwal = await semuaBaris();
      final lama = jadwal.firstWhere((j) => j.id == idLama);
      expect(lama.dihapusPada, isNotNull);
      expect(lama.tanggalSelesai, isNull);
      final baru = jadwal.firstWhere((j) => j.id == idBaru);
      expect(baru.tanggalMulai, '2026-12-10');
    },
  );

  group('hari minum mingguan', () {
    test('hari tersimpan dan nilai di luar 1 sampai 7 ditolak', () async {
      await repo.buatJadwal(jam: '07:00', hariMinggu: 3);
      expect((await semuaBaris()).single.hariMinggu, 3);
      expect(
        () => repo.buatJadwal(jam: '08:00', hariMinggu: 0),
        throwsArgumentError,
      );
      expect(
        () => repo.buatJadwal(jam: '08:00', hariMinggu: 8),
        throwsArgumentError,
      );
    });

    test('ganti hari menutup jadwal lama kemarin, riwayat tetap', () async {
      final idLama = await repo.buatJadwal(
        jam: '07:00',
        hariMinggu: 3,
        tanggalMulai: '2026-12-01',
      );

      final idBaru = await repo.ubahJadwal(
        jadwalId: idLama,
        jamBaru: '07:00',
        hariBaru: 5,
      );

      final jadwal = await semuaBaris();
      final lama = jadwal.firstWhere((j) => j.id == idLama);
      expect(lama.hariMinggu, 3, reason: 'hari lama tidak diubah');
      expect(lama.tanggalSelesai, '2026-12-09');
      final baru = jadwal.firstWhere((j) => j.id == idBaru);
      expect(baru.hariMinggu, 5);
      expect(baru.tanggalMulai, '2026-12-10');
    });

    test('ubah jam mempertahankan hari', () async {
      final idLama = await repo.buatJadwal(
        jam: '07:00',
        hariMinggu: 6,
        tanggalMulai: '2026-12-01',
      );
      final idBaru = await repo.ubahJam(jadwalId: idLama, jamBaru: '19:00');
      final baru = (await semuaBaris()).firstWhere((j) => j.id == idBaru);
      expect(baru.hariMinggu, 6);
    });

    test('jam dan hari sama: tidak ada jadwal baru', () async {
      final id = await repo.buatJadwal(jam: '07:00', hariMinggu: 2);
      final antreanSebelum = (await antrean()).length;
      expect(
        await repo.ubahJadwal(jadwalId: id, jamBaru: '07:00', hariBaru: 2),
        id,
      );
      expect(await semuaBaris(), hasLength(1));
      expect(await antrean(), hasLength(antreanSebelum));
    });
  });

  test('ubah jam gagal tidak meninggalkan perubahan apa pun', () async {
    await expectLater(
      repo.ubahJam(jadwalId: 'tidak-ada', jamBaru: '08:00'),
      throwsA(isA<JadwalTidakAktif>()),
    );
    expect(await semuaBaris(), isEmpty);
    expect(await antrean(), isEmpty);
  });

  test('hapus jadwal mengisi dihapus_pada dan menulis antrean', () async {
    final id = await repo.buatJadwal(jam: '07:00', tanggalMulai: '2026-12-01');

    await repo.hapusJadwal(id);

    final baris = (await semuaBaris()).single;
    expect(baris.dihapusPada, isNotNull);
    expect(await repo.semuaJadwal(), isEmpty);
    expect(await antrean(), hasLength(2));
  });

  test('jadwal yang sudah dihapus tidak bisa diubah jamnya', () async {
    final id = await repo.buatJadwal(jam: '07:00', tanggalMulai: '2026-12-01');
    await repo.hapusJadwal(id);

    expect(
      () => repo.ubahJam(jadwalId: id, jamBaru: '08:00'),
      throwsA(isA<JadwalTidakAktif>()),
    );
  });

  test('tanggal mulai bawaan adalah hari ini', () async {
    await repo.buatJadwal(jam: '07:00');

    expect((await semuaBaris()).single.tanggalMulai, '2026-12-10');
  });

  test('jam kembar ditolak saat membuat jadwal', () async {
    await repo.buatJadwal(jam: '07:00');

    await expectLater(
      repo.buatJadwal(jam: '07:00'),
      throwsA(isA<JamSudahAda>()),
    );
    expect(await semuaBaris(), hasLength(1));
  });

  test('jam milik jadwal yang sudah dihapus boleh dipakai lagi', () async {
    final id = await repo.buatJadwal(jam: '07:00');
    await repo.hapusJadwal(id);

    await repo.buatJadwal(jam: '07:00');

    expect(await repo.semuaJadwal(), hasLength(1));
  });

  test('ubah jam ke jam milik jadwal lain ditolak', () async {
    await repo.buatJadwal(jam: '07:00');
    final malam = await repo.buatJadwal(jam: '19:00');

    await expectLater(
      repo.ubahJam(jadwalId: malam, jamBaru: '07:00'),
      throwsA(isA<JamSudahAda>()),
    );
    expect(await semuaBaris(), hasLength(2));
  });

  test('ubah ke jam yang sama tidak mengubah apa pun', () async {
    final id = await repo.buatJadwal(jam: '07:00', tanggalMulai: '2026-12-01');
    final antreanSebelum = (await antrean()).length;

    final hasil = await repo.ubahJam(jadwalId: id, jamBaru: '07:00');

    expect(hasil, id);
    expect(await semuaBaris(), hasLength(1));
    expect(await antrean(), hasLength(antreanSebelum));
  });

  group('zona waktu', () {
    test('jadwal baru menyimpan zona HP', () async {
      final repoWita = JadwalRepository(
        db,
        waktuSekarang: () => sekarang,
        zonaPerangkat: 'Asia/Makassar',
      );

      await repoWita.buatJadwal(jam: '07:00');

      expect((await semuaBaris()).single.zonaWaktu, 'Asia/Makassar');
    });

    test('hari ini dihitung pada zona jadwal, bukan jam mentah HP', () async {
      // 23:30 WIB tanggal 10 = 01:30 WIT tanggal 11.
      final larutMalam = DateTime.utc(2026, 12, 10, 16, 30);
      final repoWit = JadwalRepository(
        db,
        waktuSekarang: () => larutMalam,
        zonaPerangkat: 'Asia/Jayapura',
      );
      final repoWib = JadwalRepository(db, waktuSekarang: () => larutMalam);

      await repoWit.buatJadwal(jam: '07:00');
      await repoWib.buatJadwal(jam: '08:00');

      final baris = await semuaBaris();
      expect(
        baris.firstWhere((j) => j.jam == '07:00').tanggalMulai,
        '2026-12-11',
      );
      expect(
        baris.firstWhere((j) => j.jam == '08:00').tanggalMulai,
        '2026-12-10',
      );
    });

    test('ubah jam memakai hari ini menurut zona jadwal lama', () async {
      final larutMalam = DateTime.utc(2026, 12, 10, 16, 30);
      final repoWit = JadwalRepository(
        db,
        waktuSekarang: () => larutMalam,
        zonaPerangkat: 'Asia/Jayapura',
      );
      final id = await repoWit.buatJadwal(
        jam: '07:00',
        tanggalMulai: '2026-12-01',
      );

      final idBaru = await repoWit.ubahJam(jadwalId: id, jamBaru: '08:00');

      final baris = await semuaBaris();
      expect(baris.firstWhere((j) => j.id == id).tanggalSelesai, '2026-12-10');
      final baru = baris.firstWhere((j) => j.id == idBaru);
      expect(baru.tanggalMulai, '2026-12-11');
      expect(baru.zonaWaktu, 'Asia/Jayapura');
    });
  });

  test(
    'jadwal untuk pengingat berisi nomor baris unik, tanpa jadwal dihapus',
    () async {
      final pagi = await repo.buatJadwal(jam: '07:00');
      final malam = await repo.buatJadwal(jam: '19:00');
      final siang = await repo.buatJadwal(jam: '12:00');
      await repo.hapusJadwal(siang);

      final daftar = await repo.jadwalUntukPengingat();

      expect(daftar.map((j) => j.jadwal.id), unorderedEquals([pagi, malam]));
      final nomor = daftar.map((j) => j.nomor).toSet();
      expect(nomor, hasLength(2));
      expect(nomor.every((n) => n >= 1), isTrue);
    },
  );

  test('pantau jadwal aktif mengikuti perubahan database', () async {
    final id = await repo.buatJadwal(jam: '19:00', tanggalMulai: '2026-12-01');
    await repo.buatJadwal(jam: '07:00');

    final awal = await repo.pantauJadwalAktif().first;
    expect(awal.map((j) => j.jam), ['07:00', '19:00'], reason: 'urut jam');

    await repo.ubahJam(jadwalId: id, jamBaru: '20:00');
    final setelahUbah = await repo.pantauJadwalAktif().first;
    expect(setelahUbah.map((j) => j.jam), [
      '07:00',
      '20:00',
    ], reason: 'jadwal yang ditutup kemarin tidak aktif lagi');
  });
}
