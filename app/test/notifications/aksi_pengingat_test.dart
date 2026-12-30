import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/log_minum_repository.dart';
import 'package:siputri/notifications/aksi_pengingat.dart';
import 'package:siputri/notifications/layanan_notifikasi.dart';
import 'package:siputri/notifications/payload_pengingat.dart';
import 'package:siputri/notifications/rencana_pengingat.dart';

import 'layanan_palsu.dart';

void main() {
  late AppDatabase db;
  late LogMinumRepository logRepo;
  late LayananNotifikasiPalsu layanan;
  late AksiPengingat aksi;
  late PayloadPengingat kejadian;
  // 07:05 WIB, 10 Desember 2026.
  final sekarang = DateTime.utc(2026, 12, 10, 0, 5);
  const tanggal = '2026-12-10';
  // ID pengingat asli kejadian di atas, dihitung di setUp.
  late int idPengingat;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    logRepo = LogMinumRepository(db, waktuSekarang: () => sekarang);
    layanan = LayananNotifikasiPalsu();
    final jadwalRepo = JadwalRepository(db, waktuSekarang: () => sekarang);
    aksi = AksiPengingat(
      logMinum: logRepo,
      jadwal: jadwalRepo,
      layanan: layanan,
      waktuSekarang: () => sekarang,
      jedaUlang: Duration.zero,
    );
    final jadwalId = await jadwalRepo.buatJadwal(
      jam: '07:00',
      tanggalMulai: '2026-12-01',
    );
    kejadian = PayloadPengingat(jadwalId: jadwalId, tanggal: tanggal);
    idPengingat = idNotifikasi(
      (await jadwalRepo.nomorJadwal(jadwalId))!,
      tanggal,
    );
  });

  tearDown(() => db.close());

  Future<List<LogMinumData>> semuaLog() => db.select(db.logMinum).get();
  Future<List<AntreanKirimData>> antreanLog() => (db.select(
    db.antreanKirim,
  )..where((a) => a.jenis.equals('log_minum'))).get();

  /// Menekan Tunda pada notifikasi yang terakhir dijadwalkan (atau pada
  /// pengingat asli bila belum ada tunda), seperti yang dilakukan pengguna.
  Future<HasilTunda> tekanTundaBerikutnya() {
    final terakhir = layanan.tunda.isEmpty ? null : layanan.tunda.last;
    return aksi.tunda(
      terakhir?.payload ?? kejadian,
      terakhir?.id ?? idPengingat,
    );
  }

  group('Sudah minum', () {
    test('membuat satu log dan satu entri antrean', () async {
      final tercatat = await aksi.sudahMinum(kejadian);

      expect(tercatat, isTrue);
      final log = (await semuaLog()).single;
      expect(log.status, 'diminum');
      expect(log.tanggalTerjadwal, tanggal);
      expect((await antreanLog()).single.dataId, log.id);
    });

    test('ditekan dua kali tidak menggandakan', () async {
      await aksi.sudahMinum(kejadian);

      final keduaKali = await aksi.sudahMinum(kejadian);

      expect(keduaKali, isFalse);
      expect(await semuaLog(), hasLength(1));
      expect(await antreanLog(), hasLength(1));
    });

    // Dari Beranda, notifikasi yang masih tampil tidak boleh tertinggal.
    test('menutup notifikasi pengingat yang sedang tampil', () async {
      layanan.tampil.add(idPengingat);

      await aksi.sudahMinum(kejadian);

      expect(layanan.tampil, isEmpty);
    });

    // Tunda, lalu Sudah minum di Beranda sebelum 15 menit: notifikasi
    // tunda tidak boleh muncul lagi.
    test('membatalkan tunda yang menunggu untuk kejadian itu', () async {
      await aksi.tunda(kejadian, idPengingat);
      expect(layanan.tunda.single.id, idTunda(idPengingat));

      await aksi.sudahMinum(kejadian);

      expect(layanan.tunda, isEmpty);
      expect(layanan.idDibatalkan, [idTunda(idPengingat), idPengingat]);
      expect(await db.select(db.tunda).get(), isEmpty);
      expect((await semuaLog()).single.jumlahTunda, 1);
    });

    test('tidak menyentuh notifikasi kejadian lain', () async {
      final besok = idNotifikasi(idPengingat ~/ 10000, '2026-12-11');
      layanan.tampil.addAll([idPengingat, besok]);

      await aksi.sudahMinum(kejadian);

      expect(layanan.tampil, {besok});
    });

    test('kejadian tanpa notifikasi tidak menimbulkan galat', () async {
      final tercatat = await aksi.sudahMinum(kejadian);

      expect(tercatat, isTrue);
      expect(await semuaLog(), hasLength(1));
    });

    test('penutupan notifikasi gagal: log tetap tersimpan', () async {
      layanan.galatBatal = StateError('plugin gagal');

      final tercatat = await aksi.sudahMinum(kejadian);

      expect(tercatat, isTrue);
      expect(await semuaLog(), hasLength(1));
      expect(await antreanLog(), hasLength(1));
    });

    test('tombol notifikasi yang tertinggal tidak menggandakan log', () async {
      // Dicatat dulu dari Beranda, lalu tombol di notifikasi tunda lama
      // ditekan.
      await aksi.sudahMinum(kejadian);

      final berhasil = await aksi.tanganiTombol(
        idAksi: idAksiSudahMinum,
        kejadian: PayloadPengingat(
          jadwalId: kejadian.jadwalId,
          tanggal: tanggal,
          ke: 1,
        ),
        idNotifikasi: idTunda(idPengingat),
      );

      expect(berhasil, isTrue);
      expect(await semuaLog(), hasLength(1));
      expect(await antreanLog(), hasLength(1));
      expect(layanan.gagalSimpan, isEmpty);
    });

    test('log yang sudah ada (dilewati) tidak ditimpa', () async {
      await logRepo.catatDilewati(
        jadwalId: kejadian.jadwalId,
        tanggalTerjadwal: tanggal,
      );

      final tercatat = await aksi.sudahMinum(kejadian);

      expect(tercatat, isFalse);
      expect((await semuaLog()).single.status, 'dilewati');
      expect(await antreanLog(), hasLength(1));
    });
  });

  group('Tunda', () {
    test(
      'tunda ke-1 sampai ke-3 menjadwalkan notifikasi 15 menit lagi',
      () async {
        for (var ke = 1; ke <= 3; ke++) {
          final hasil = await tekanTundaBerikutnya();

          expect(hasil, HasilTunda.ditunda, reason: 'tunda ke-$ke');
          final baru = layanan.tunda.last;
          expect(baru.waktu.toUtc(), sekarang.add(const Duration(minutes: 15)));
          expect(
            baru.id,
            -idPengingat,
            reason: 'ID negatif dari pengingat asli',
          );
          expect(baru.payload.ke, ke);
          expect(baru.payload.kunci, kejadian.kunci);
        }
        expect(layanan.tunda, hasLength(3));
        final hitungan = (await db.select(db.tunda).get()).single;
        expect(hitungan.jumlahTunda, 3);
      },
    );

    test('notifikasi sesudah tunda ke-3 tidak punya tombol Tunda', () async {
      for (var i = 0; i < 3; i++) {
        await tekanTundaBerikutnya();
      }

      expect(layanan.tunda.map((t) => t.bolehTundaLagi), [true, true, false]);
    });

    test('tunda ke-4 ditolak tanpa menjadwalkan apa pun', () async {
      for (var i = 0; i < 3; i++) {
        await tekanTundaBerikutnya();
      }

      final hasil = await tekanTundaBerikutnya();

      expect(hasil, HasilTunda.melebihiBatas);
      expect(layanan.tunda, hasLength(3));
      expect((await db.select(db.tunda).get()).single.jumlahTunda, 3);
    });

    test(
      'Tunda ditekan dua kali pada notifikasi yang sama diabaikan',
      () async {
        await aksi.tunda(kejadian, idPengingat);

        final keduaKali = await aksi.tunda(kejadian, idPengingat);

        expect(keduaKali, HasilTunda.sudahDiproses);
        expect(layanan.tunda, hasLength(1));
        expect((await db.select(db.tunda).get()).single.jumlahTunda, 1);
      },
    );

    test('Tunda setelah log ada tidak menjadwalkan dan menutup sisa', () async {
      await aksi.sudahMinum(kejadian);
      layanan.idDibatalkan.clear();

      final hasil = await aksi.tunda(kejadian, idPengingat);

      expect(hasil, HasilTunda.sudahDicatat);
      expect(layanan.tunda, isEmpty);
      expect(layanan.idDibatalkan, [idTunda(idPengingat), idPengingat]);
    });

    test('penjadwalan gagal membatalkan kenaikan hitungan tunda', () async {
      layanan.galatTunda = StateError('plugin gagal');

      await expectLater(
        aksi.tunda(kejadian, idPengingat),
        throwsA(isA<StateError>()),
      );

      expect(await db.select(db.tunda).get(), isEmpty);
    });
  });

  group('tombol notifikasi', () {
    test('Sudah minum lewat tombol mencatat log', () async {
      final berhasil = await aksi.tanganiTombol(
        idAksi: idAksiSudahMinum,
        kejadian: kejadian,
        idNotifikasi: idPengingat,
      );

      expect(berhasil, isTrue);
      expect(await semuaLog(), hasLength(1));
      expect(layanan.gagalSimpan, isEmpty);
    });

    test(
      'gagal dua kali: pengguna diberi tahu, tidak ada data tersimpan',
      () async {
        layanan.galatTunda = StateError('plugin gagal');

        final berhasil = await aksi.tanganiTombol(
          idAksi: idAksiTunda,
          kejadian: kejadian,
          idNotifikasi: idTunda(idPengingat),
        );

        expect(berhasil, isFalse);
        expect(layanan.gagalSimpan, [idPengingat]);
        expect(await db.select(db.tunda).get(), isEmpty);
      },
    );
  });
}
