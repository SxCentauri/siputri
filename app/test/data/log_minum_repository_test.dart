import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/core/status_kejadian.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/kesalahan_data.dart';
import 'package:siputri/data/local/log_minum_repository.dart';

void main() {
  late AppDatabase db;
  late LogMinumRepository repo;
  late String jadwalId;
  const tanggal = '2026-12-10';

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    // 07:05 WIB.
    DateTime sekarang() => DateTime.utc(2026, 12, 10, 0, 5);
    repo = LogMinumRepository(db, waktuSekarang: sekarang);
    jadwalId = await JadwalRepository(
      db,
      waktuSekarang: sekarang,
    ).buatJadwal(jam: '07:00', tanggalMulai: '2026-12-01');
  });

  tearDown(() => db.close());

  Future<List<AntreanKirimData>> antreanLog() => (db.select(
    db.antreanKirim,
  )..where((a) => a.jenis.equals('log_minum'))).get();

  test('catat sudah minum menulis log dan satu entri antrean', () async {
    final tercatat = await repo.catatDiminum(
      jadwalId: jadwalId,
      tanggalTerjadwal: tanggal,
    );

    expect(tercatat, isTrue);
    final log = await repo.ambilLog(
      jadwalId: jadwalId,
      tanggalTerjadwal: tanggal,
    );
    expect(log!.status, 'diminum');
    expect(log.jumlahTunda, 0);
    expect((await antreanLog()).single.dataId, log.id);
  });

  test('catat dilewati menyimpan status dilewati', () async {
    await repo.catatDilewati(jadwalId: jadwalId, tanggalTerjadwal: tanggal);

    final log = await repo.ambilLog(
      jadwalId: jadwalId,
      tanggalTerjadwal: tanggal,
    );
    expect(log!.status, 'dilewati');
  });

  test('log ganda untuk kejadian yang sama tidak menggandakan data', () async {
    await repo.catatDiminum(jadwalId: jadwalId, tanggalTerjadwal: tanggal);

    final keduaKali = await repo.catatDilewati(
      jadwalId: jadwalId,
      tanggalTerjadwal: tanggal,
    );

    expect(keduaKali, isFalse);
    final semuaLog = await db.select(db.logMinum).get();
    expect(semuaLog, hasLength(1));
    expect(
      semuaLog.single.status,
      'diminum',
      reason: 'log pertama dipertahankan',
    );
    expect(await antreanLog(), hasLength(1));
  });

  test('database sendiri juga menolak log kembar', () async {
    await repo.catatDiminum(jadwalId: jadwalId, tanggalTerjadwal: tanggal);

    // Menulis langsung tanpa repository tetap ditolak oleh aturan unik.
    expect(
      db
          .into(db.logMinum)
          .insert(
            LogMinumCompanion.insert(
              id: 'id-lain',
              jadwalId: jadwalId,
              tanggalTerjadwal: tanggal,
              status: 'dilewati',
              dikonfirmasiPada: DateTime.utc(2026, 12, 10),
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('tunda menaikkan jumlah dan tunda ke-4 ditolak', () async {
    for (var ke = 1; ke <= 3; ke++) {
      final jumlah = await repo.tunda(
        jadwalId: jadwalId,
        tanggalTerjadwal: tanggal,
      );
      expect(jumlah, ke);
    }

    await expectLater(
      repo.tunda(jadwalId: jadwalId, tanggalTerjadwal: tanggal),
      throwsA(isA<TundaMelebihiBatas>()),
    );
  });

  test('jumlah tunda tersalin ke log saat dicatat', () async {
    await repo.tunda(jadwalId: jadwalId, tanggalTerjadwal: tanggal);
    await repo.tunda(jadwalId: jadwalId, tanggalTerjadwal: tanggal);

    await repo.catatDiminum(jadwalId: jadwalId, tanggalTerjadwal: tanggal);

    final log = await repo.ambilLog(
      jadwalId: jadwalId,
      tanggalTerjadwal: tanggal,
    );
    expect(log!.jumlahTunda, 2);
    expect(await db.select(db.tunda).get(), isEmpty);
  });

  test('tunda tidak masuk antrean kirim', () async {
    await repo.tunda(jadwalId: jadwalId, tanggalTerjadwal: tanggal);

    expect(await antreanLog(), isEmpty);
  });

  test('kejadian tercatat sejak tanggal tertentu', () async {
    await repo.catatDiminum(jadwalId: jadwalId, tanggalTerjadwal: '2026-12-08');
    await repo.catatDilewati(jadwalId: jadwalId, tanggalTerjadwal: tanggal);

    final tercatat = await repo.kejadianTercatatSejak('2026-12-09');

    expect(tercatat, {kunciKejadian(jadwalId, tanggal)});
  });

  test('pengaturan sinkron punya satu baris dengan sejak kosong', () async {
    final baris = await db.select(db.pengaturanSinkron).get();

    expect(baris, hasLength(1));
    expect(baris.single.sejak, isNull);
  });
}
