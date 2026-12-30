import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/log_minum_repository.dart';
import 'package:siputri/data/local/periode_haid_repository.dart';
import 'package:siputri/notifications/payload_pengingat.dart';
import 'package:siputri/notifications/penjadwal_pengingat.dart';
import 'package:siputri/notifications/rencana_pengingat.dart';

import 'layanan_palsu.dart';

void main() {
  late AppDatabase db;
  late JadwalRepository jadwalRepo;
  late LogMinumRepository logRepo;
  late LayananNotifikasiPalsu layanan;
  late PenjadwalPengingat penjadwal;
  // 06:00 WIB, Kamis 10 Desember 2026. Jadwal mingguan hari Kamis (4):
  // dalam jendela 14 hari ada dua, 10 dan 17 Desember.
  const kamis = 4;
  const pemilik = 'akun-a';
  final sekarang = DateTime.utc(2026, 12, 9, 23, 0);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    jadwalRepo = JadwalRepository(db, waktuSekarang: () => sekarang);
    logRepo = LogMinumRepository(db, waktuSekarang: () => sekarang);
    layanan = LayananNotifikasiPalsu();
    penjadwal = PenjadwalPengingat(
      jadwalRepository: jadwalRepo,
      logMinumRepository: logRepo,
      periodeHaidRepository: PeriodeHaidRepository(
        db,
        waktuSekarang: () => sekarang,
        zonaPerangkat: 'Asia/Jakarta',
      ),
      bacaPemilik: () async => pemilik,
      layanan: layanan,
      waktuSekarang: () => sekarang,
    );
  });

  tearDown(() => db.close());

  /// Repositori dengan jam lain, untuk jadwal yang dibuat di hari lain.
  JadwalRepository repoPada(DateTime waktu) =>
      JadwalRepository(db, waktuSekarang: () => waktu);

  Future<void> sisipkanHaid(
    String mulai, {
    String? selesai,
    String penggunaId = pemilik,
  }) {
    return db
        .into(db.periodeHaid)
        .insert(
          PeriodeHaidCompanion.insert(
            id: 'haid-$penggunaId-$mulai',
            penggunaId: penggunaId,
            mulai: mulai,
            selesai: Value(selesai),
            // Dicatat 9 Desember 08:00 WIB.
            dibuatPada: DateTime.utc(2026, 12, 9, 1),
            diperbaruiPada: DateTime.utc(2026, 12, 9, 1),
          ),
        );
  }

  test('di luar haid: pengingat mingguan dalam jendela 14 hari', () async {
    await jadwalRepo.buatJadwal(jam: '07:00', hariMinggu: kamis);

    final jumlah = await penjadwal.jadwalkanUlang();

    expect(jumlah, 2);
    expect(layanan.terakhir.map((r) => r.tanggal), [
      '2026-12-10',
      '2026-12-17',
    ]);
  });

  test('haid berjalan: harian sampai akhir jendela', () async {
    await jadwalRepo.buatJadwal(jam: '07:00', hariMinggu: kamis);
    await sisipkanHaid('2026-12-09');

    expect(await penjadwal.jadwalkanUlang(), 14);
    expect(layanan.terakhir.first.tanggal, '2026-12-10');
    expect(layanan.terakhir.last.tanggal, '2026-12-23');
  });

  test('haid selesai: kembali mingguan sesudahnya', () async {
    await jadwalRepo.buatJadwal(jam: '07:00', hariMinggu: kamis);
    await sisipkanHaid('2026-12-09', selesai: '2026-12-12');

    await penjadwal.jadwalkanUlang();

    expect(layanan.terakhir.map((r) => r.tanggal), [
      '2026-12-10',
      '2026-12-11',
      '2026-12-12',
      '2026-12-17',
    ]);
  });

  test('haid akun lain di HP ini tidak dihitung', () async {
    await jadwalRepo.buatJadwal(jam: '07:00', hariMinggu: kamis);
    await sisipkanHaid('2026-12-09', penggunaId: 'akun-b');

    expect(await penjadwal.jadwalkanUlang(), 2);
  });

  test('jadwal lama tanpa hari: hanya pengingat harian saat haid', () async {
    await jadwalRepo.buatJadwal(jam: '07:00');
    expect(await penjadwal.jadwalkanUlang(), 0);

    await sisipkanHaid('2026-12-09', selesai: '2026-12-11');
    await penjadwal.jadwalkanUlang();
    expect(layanan.terakhir.map((r) => r.tanggal), [
      '2026-12-10',
      '2026-12-11',
    ]);
  });

  test('kejadian yang sudah dicatat tidak dijadwalkan', () async {
    final id = await jadwalRepo.buatJadwal(jam: '07:00', hariMinggu: kamis);
    await logRepo.catatDiminum(jadwalId: id, tanggalTerjadwal: '2026-12-10');

    await penjadwal.jadwalkanUlang();

    expect(
      layanan.terakhir.map((r) => r.tanggal),
      isNot(contains('2026-12-10')),
    );
    expect(layanan.terakhir.map((r) => r.tanggal), ['2026-12-17']);
  });

  test('saat aplikasi dibuka: notifikasi kejadian tercatat ditutup', () async {
    final id = await repoPada(DateTime.utc(2026, 12, 1))
        .buatJadwal(jam: '05:00', hariMinggu: DateTime.wednesday);
    final nomor = (await jadwalRepo.nomorJadwal(id))!;
    final tercatat = idNotifikasi(nomor, '2026-12-09');
    final belum = idNotifikasi(nomor, '2026-12-02');
    await logRepo.catatDiminum(jadwalId: id, tanggalTerjadwal: '2026-12-09');
    // Pengingat kemarin yang sudah dicatat masih tampil, juga tunda-nya.
    // Pengingat minggu lalu belum dicatat dan dibiarkan.
    layanan.tampil.addAll([tercatat, idTunda(tercatat), belum]);

    await penjadwal.jadwalkanUlang();

    expect(layanan.tampil, {belum});
  });

  test('tanpa kejadian tercatat: tidak ada yang ditutup', () async {
    await jadwalRepo.buatJadwal(jam: '07:00');

    await penjadwal.jadwalkanUlang();

    expect(layanan.idDibatalkan, isEmpty);
  });

  test('tanpa jadwal: semua pengingat dibatalkan', () async {
    final id = await jadwalRepo.buatJadwal(jam: '07:00');
    await penjadwal.jadwalkanUlang();
    await jadwalRepo.hapusJadwal(id);

    await penjadwal.jadwalkanUlang();

    expect(layanan.terakhir, isEmpty);
  });

  test('tunda yang menunggu dipertahankan kecuali sudah dicatat', () async {
    final id = await jadwalRepo.buatJadwal(jam: '07:00', hariMinggu: kamis);
    final tundaHariIni = PayloadPengingat(
      jadwalId: id,
      tanggal: '2026-12-10',
      ke: 1,
    );

    await penjadwal.jadwalkanUlang();
    expect(layanan.riwayatSaringTunda.last(tundaHariIni), isTrue);

    await logRepo.catatDiminum(jadwalId: id, tanggalTerjadwal: '2026-12-10');
    await penjadwal.jadwalkanUlang();
    expect(layanan.riwayatSaringTunda.last(tundaHariIni), isFalse);
  });

  test('panggilan beruntun dijalankan berurutan', () async {
    await jadwalRepo.buatJadwal(jam: '07:00', hariMinggu: kamis);

    final hasil = await Future.wait([
      penjadwal.jadwalkanUlang(),
      penjadwal.jadwalkanUlang(),
    ]);

    expect(hasil, [2, 2]);
    expect(layanan.riwayatGanti, hasLength(2));
  });

  group('notifikasi yang masih tampil', () {
    // Bila dibiarkan tampil setelah jam diganti, tombolnya akan mencatat
    // ke jadwal yang sudah dihapus.
    Future<int> idTampil(String jadwalId, String tanggal) async =>
        idNotifikasi((await jadwalRepo.nomorJadwal(jadwalId))!, tanggal);

    test('ditutup saat jam jadwal yang dibuat hari ini diubah', () async {
      final id = await jadwalRepo.buatJadwal(jam: '05:55', hariMinggu: kamis);
      final lama = await idTampil(id, '2026-12-10');
      layanan.tampil.addAll([lama, idTunda(lama)]);

      await jadwalRepo.ubahJadwal(
        jadwalId: id,
        jamBaru: '07:00',
        hariBaru: kamis,
      );
      await penjadwal.jadwalkanUlang();

      expect(layanan.tampil, isEmpty);
    });

    test('jadwal lama diubah: hari ini ditutup, minggu lalu tetap', () async {
      final id = await repoPada(DateTime.utc(2026, 12, 1))
          .buatJadwal(jam: '05:55', hariMinggu: kamis);
      final hariIni = await idTampil(id, '2026-12-10');
      final mingguLalu = await idTampil(id, '2026-12-03');
      layanan.tampil.addAll([hariIni, mingguLalu]);

      await jadwalRepo.ubahJadwal(
        jadwalId: id,
        jamBaru: '07:00',
        hariBaru: kamis,
      );
      await penjadwal.jadwalkanUlang();

      expect(layanan.tampil, {mingguLalu});
    });

    test('ditutup saat jadwal dihapus', () async {
      final id = await jadwalRepo.buatJadwal(jam: '05:55', hariMinggu: kamis);
      layanan.tampil.add(await idTampil(id, '2026-12-10'));

      await jadwalRepo.hapusJadwal(id);
      await penjadwal.jadwalkanUlang();

      expect(layanan.tampil, isEmpty);
    });

    test('ditutup saat catatan haid dihapus', () async {
      final id = await jadwalRepo.buatJadwal(jam: '05:55', hariMinggu: 5);
      await sisipkanHaid('2026-12-09');
      final harian = await idTampil(id, '2026-12-10');
      layanan.tampil.add(harian);
      await penjadwal.jadwalkanUlang();
      expect(layanan.tampil, {harian}, reason: 'selama haid masih berlaku');

      await db.delete(db.periodeHaid).go();
      await penjadwal.jadwalkanUlang();

      expect(layanan.tampil, isEmpty);
    });

    test('yang masih berlaku dan yang bukan pengingat dibiarkan', () async {
      final id = await jadwalRepo.buatJadwal(jam: '05:55', hariMinggu: kamis);
      final berlaku = await idTampil(id, '2026-12-10');
      // 2147483647 dipakai Android/HyperOS untuk ringkasan kelompok.
      final semua = {berlaku, idTunda(berlaku), idNotifikasiUji, 2147483647};
      layanan.tampil.addAll(semua);

      await penjadwal.jadwalkanUlang();

      expect(layanan.tampil, semua);
      expect(layanan.idDibatalkan, isEmpty);
    });
  });
}
