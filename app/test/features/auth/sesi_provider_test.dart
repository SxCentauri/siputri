import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/data/local/data_provider.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/remote/api_provider.dart';
import 'package:siputri/data/remote/kesalahan_api.dart';
import 'package:siputri/data/remote/model_auth.dart';
import 'package:siputri/features/auth/sesi_provider.dart';

import '../../bantuan_tes.dart';
import '../../data/remote/server_palsu.dart';
import '../../notifications/layanan_palsu.dart';

void main() {
  late AppDatabase db;
  late ServerPalsu server;
  late LayananNotifikasiPalsu layanan;
  late ProviderContainer wadah;

  setUp(() async {
    db = buatDatabaseTes();
    server = ServerPalsu(jedaSegarkan: Duration.zero);
    layanan = LayananNotifikasiPalsu();
    wadah = ProviderContainer(
      overrides: overrideTes(db, layanan, server: server, masuk: false),
    );
    expect(await wadah.read(sesiProvider.future), isNull);
  });

  tearDown(() async {
    wadah.dispose();
    await db.close();
  });

  Future<String?> pemilik() =>
      wadah.read(pemilikDataRepositoryProvider).bacaPemilik();
  PenyimpananTokenMemori penyimpanan() =>
      wadah.read(penyimpananTokenProvider) as PenyimpananTokenMemori;
  Future<KesalahanApi?> tangkap(Future<void> f) async {
    try {
      await f;
      return null;
    } on KesalahanApi catch (e) {
      return e;
    }
  }

  test('masuk pertama menjadikan akun itu pemilik data di HP', () async {
    await wadah
        .read(sesiProvider.notifier)
        .masuk(' 0812-3456-7890 ', ServerPalsu.kataSandiBenar);
    expect(wadah.read(sesiProvider).value?.id, penggunaTes.id);
    expect(wadah.read(sesiProvider).value?.nomorHp, '+6281234567890');
    expect(server.isiMasuk.single['nomor_hp'], '+6281234567890');
    expect(await pemilik(), penggunaTes.id);
    expect(penyimpanan().refreshToken, server.refreshSah);
    expect(penyimpanan().pengguna?.nomorHp, '+6281234567890');
  });

  test('akun lain ditolak, sesinya dicabut, data lokal tetap', () async {
    await wadah.read(pemilikDataRepositoryProvider).setelPemilik('akun-lama');
    await JadwalRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).buatJadwal(jam: '07:00');

    final galat = await tangkap(
      wadah
          .read(sesiProvider.notifier)
          .masuk('081234567890', ServerPalsu.kataSandiBenar),
    );

    expect(galat?.jenis, JenisKesalahan.akunLain);
    expect(wadah.read(sesiProvider).value, isNull);
    expect(server.jumlahKeluar, 1, reason: 'sesi akun baru dicabut');
    expect(server.refreshSah, isNull);
    expect(penyimpanan().refreshToken, isNull);
    expect(await pemilik(), 'akun-lama');
    expect(await db.select(db.jadwal).get(), hasLength(1));
  });

  test('akun admin ditolak di aplikasi', () async {
    server.pengguna = const PenggunaMasuk(
      id: 'admin-1',
      nama: 'Admin',
      nomorHp: '+6281100000001',
      peran: 'admin',
    );
    final galat = await tangkap(
      wadah
          .read(sesiProvider.notifier)
          .masuk('0811 0000 0001', ServerPalsu.kataSandiBenar),
    );
    expect(galat?.jenis, JenisKesalahan.bukanAkunPengguna);
    expect(server.jumlahKeluar, 1);
    expect(await pemilik(), isNull);
    expect(penyimpanan().refreshToken, isNull);
  });

  test('daftar di HP milik akun lain ditolak sebelum akun dibuat', () async {
    await wadah.read(pemilikDataRepositoryProvider).setelPemilik('akun-lama');
    final galat = await tangkap(
      wadah
          .read(sesiProvider.notifier)
          .daftar(
            const IsianDaftar(
              nama: 'Baru',
              nomorHp: '+6281355556666',
              kataSandi: 'kata-sandi-panjang',
              versiPersetujuan: versiPersetujuan,
            ),
          ),
    );
    expect(galat?.jenis, JenisKesalahan.akunLain);
    expect(server.isiDaftar, isEmpty);
  });

  test('hapus data lokal mengosongkan tabel dan pengingat', () async {
    await wadah.read(pemilikDataRepositoryProvider).setelPemilik('akun-lama');
    await JadwalRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).buatJadwal(jam: '07:00');

    await wadah.read(sesiProvider.notifier).hapusDataLokal();

    expect(await db.select(db.jadwal).get(), isEmpty);
    expect(await db.select(db.antreanKirim).get(), isEmpty);
    expect(await pemilik(), isNull);
    expect(layanan.terakhir, isEmpty);

    // Sekarang akun baru bisa masuk.
    await wadah
        .read(sesiProvider.notifier)
        .masuk('081234567890', ServerPalsu.kataSandiBenar);
    expect(await pemilik(), penggunaTes.id);
  });

  test('keluar menghapus token, data dan pemilik tetap', () async {
    await wadah
        .read(sesiProvider.notifier)
        .masuk('081234567890', ServerPalsu.kataSandiBenar);
    await JadwalRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).buatJadwal(jam: '07:00');

    await wadah.read(sesiProvider.notifier).keluar();

    expect(wadah.read(sesiProvider).value, isNull);
    expect(wadah.read(sesiBerakhirProvider), isFalse);
    expect(penyimpanan().refreshToken, isNull);
    expect(server.refreshSah, isNull);
    expect(await db.select(db.jadwal).get(), hasLength(1));
    expect(await pemilik(), penggunaTes.id);
  });

  test(
    'refresh ditolak server: kembali ke layar masuk dengan tanda sesi berakhir',
    () async {
      await wadah
          .read(sesiProvider.notifier)
          .masuk('081234567890', ServerPalsu.kataSandiBenar);
      server.kedaluwarsakanAkses();
      server.refreshSah = 'dicabut';

      final galat = await tangkap(
        wadah.read(klienApiProvider).sinkron(const {'sejak': null}),
      );

      expect(galat?.jenis, JenisKesalahan.sesiBerakhir);
      expect(wadah.read(sesiProvider).value, isNull);
      expect(wadah.read(sesiBerakhirProvider), isTrue);
    },
  );

  group('sesi lama tanpa nomor HP (tersimpan saat aplikasi memakai email)', () {
    /// Wadah baru yang membaca sesi tersimpan, seperti aplikasi dibuka ulang.
    ProviderContainer bukaUlang(PenggunaMasuk tersimpan) {
      final sesi = server.buatSesi();
      final simpanan = PenyimpananTokenMemori()
        ..refreshToken = sesi.refreshToken
        ..pengguna = tersimpan;
      // Access token di memori hilang saat aplikasi ditutup.
      server.kedaluwarsakanAkses();
      final w = ProviderContainer(
        overrides: overrideTes(
          db,
          layanan,
          server: server,
          masuk: false,
          penyimpananTersimpan: simpanan,
        ),
      );
      addTearDown(w.dispose);
      return w;
    }

    const lama = PenggunaMasuk(
      id: '11111111-1111-4111-8111-111111111111',
      nama: 'Contoh',
      nomorHp: '',
      peran: 'pengguna',
    );

    Future<void> tungguLatar() async {
      for (var i = 0; i < 40; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    }

    test('tetap masuk, lalu nomor dilengkapi dari /saya', () async {
      final w = bukaUlang(lama);
      final awal = await w.read(sesiProvider.future);
      expect(awal?.id, lama.id, reason: 'tidak dianggap keluar');
      expect(awal?.kosongNomorHp, isTrue);

      await tungguLatar();

      expect(server.jumlahSaya, 1);
      expect(w.read(sesiProvider).value?.nomorHp, '+6281234567890');
      final simpanan =
          w.read(penyimpananTokenProvider) as PenyimpananTokenMemori;
      expect(simpanan.pengguna?.nomorHp, '+6281234567890');
      // Refresh token tersimpan adalah yang terbaru (sesudah penyegaran).
      expect(simpanan.refreshToken, server.refreshSah);
    });

    test('tanpa internet: tetap masuk dengan nomor kosong', () async {
      server.segarkanPutus = true;
      final w = bukaUlang(lama);
      final awal = await w.read(sesiProvider.future);
      await tungguLatar();
      expect(awal?.id, lama.id);
      expect(w.read(sesiProvider).value?.id, lama.id);
      expect(w.read(sesiProvider).value?.kosongNomorHp, isTrue);
      expect(w.read(sesiBerakhirProvider), isFalse);
    });

    test('sesi yang sudah punya nomor tidak memanggil /saya', () async {
      final w = bukaUlang(penggunaTes);
      await w.read(sesiProvider.future);
      await tungguLatar();
      expect(server.jumlahSaya, 0);
    });
  });
}
