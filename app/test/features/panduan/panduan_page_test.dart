import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/profil_pengguna_repository.dart';
import 'package:siputri/features/auth/kolom_berlabel.dart';
import 'package:siputri/features/bantuan/bantuan_page.dart';
import 'package:siputri/features/beranda/beranda_page.dart';
import 'package:siputri/features/jadwal/jadwal_page.dart';
import 'package:siputri/features/kerangka/kerangka_utama.dart';
import 'package:siputri/features/panduan/gerbang_panduan.dart';
import 'package:siputri/features/panduan/panduan_page.dart';
import 'package:siputri/main.dart';

import '../../bantuan_tes.dart';
import '../../data/remote/server_palsu.dart';
import '../../notifications/layanan_palsu.dart';
import '../huruf_besar_test.dart' show muatHurufAsli;

/// Panduan penggunaan untuk pengguna baru.
void main() {
  late AppDatabase db;
  late LayananNotifikasiPalsu layanan;

  setUp(() {
    db = buatDatabaseTes();
    layanan = LayananNotifikasiPalsu(notifikasi: false);
  });

  /// Membuka aplikasi dengan panduan yang sebenarnya. Dipanggil lagi untuk
  /// meniru aplikasi dibuka ulang dengan database yang sama.
  Future<void> bukaAplikasi(
    WidgetTester tester, {
    bool masuk = true,
    ServerPalsu? server,
    Future<bool> Function(String)? giliran,
  }) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...overrideTes(
            db,
            layanan,
            masuk: masuk,
            server: server,
            panduan: true,
          ),
          if (giliran != null)
            giliranPanduanProvider.overrideWithValue(giliran),
        ],
        child: const SiputriApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> ketuk(WidgetTester tester, String teks) async {
    final f = find.text(teks);
    await tester.ensureVisible(f.last);
    await tester.pumpAndSettle();
    await tester.tap(f.last);
    await tester.pumpAndSettle();
  }

  Future<void> sampaiPenutup(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await ketuk(tester, Teks.panduanLanjut);
    }
    await ketuk(tester, Teks.panduanMulai);
  }

  void simpanJawaban(bool? jawaban) => setUp(() async {
    if (jawaban == null) return;
    await ProfilPenggunaRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).simpanPernahHaid(penggunaTes.id, jawaban);
  });

  void hpKecilHurufBesar(WidgetTester tester) {
    tester.view.physicalSize = const Size(360 * 3, 690 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  void hapusAnimasi(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  const judul = [
    Teks.panduanSelamatDatangJudul,
    Teks.panduanJadwalJudul,
    Teks.panduanCatatJudul,
    Teks.panduanHaidJudul,
    Teks.panduanRekapJudul,
  ];

  group('pertama kali', () {
    testWidgets('lima layar berurutan, lalu Mulai membuka penutup', (
      tester,
    ) async {
      await bukaAplikasi(tester);
      expect(find.byType(KerangkaUtama), findsNothing);
      for (final (i, j) in judul.indexed) {
        expect(find.text(j), findsOneWidget, reason: 'layar ${i + 1}');
        final terakhir = i == judul.length - 1;
        expect(
          find.text(terakhir ? Teks.panduanMulai : Teks.panduanLanjut),
          findsOneWidget,
        );
        if (!terakhir) await ketuk(tester, Teks.panduanLanjut);
      }
      await ketuk(tester, Teks.panduanMulai);
      expect(find.text(Teks.panduanIzinJudul), findsOneWidget);
      // Dialog Android belum muncul sebelum pengguna menekan tombolnya.
      expect(layanan.jumlahMintaIzin, 0);
      await bongkar(tester, db);
    });

    testWidgets('bisa digeser maju dan mundur', (tester) async {
      await bukaAplikasi(tester);
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text(judul[1]), findsOneWidget);
      await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text(judul[0]), findsOneWidget);
      await bongkar(tester, db);
    });

    testWidgets('Lewati langsung ke Beranda tanpa meminta izin', (
      tester,
    ) async {
      await bukaAplikasi(tester);
      await ketuk(tester, Teks.panduanLanjut);
      await ketuk(tester, Teks.panduanLewati);
      expect(find.text(Teks.sapaan(penggunaTes.nama)), findsOneWidget);
      expect(layanan.jumlahMintaIzin, 0);
      await bongkar(tester, db);
    });

    testWidgets('di layar terakhir Lewati tidak bisa ditekan', (tester) async {
      await bukaAplikasi(tester);
      for (var i = 0; i < 4; i++) {
        await ketuk(tester, Teks.panduanLanjut);
      }
      await tester.tap(find.text(Teks.panduanLewati), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(PanduanPage), findsOneWidget);
      await bongkar(tester, db);
    });

    testWidgets('tombol kembali Android menutup panduan ke Beranda', (
      tester,
    ) async {
      await bukaAplikasi(tester);
      await ketuk(tester, Teks.panduanLanjut);
      // handlePopRoute bernilai false bila aplikasi akan ditutup.
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(PanduanPage), findsNothing);
      expect(find.byType(KerangkaUtama), findsOneWidget);
      await bongkar(tester, db);
    });

    testWidgets('tampil setelah Daftar berhasil, sebelum Beranda', (
      tester,
    ) async {
      final server = ServerPalsu(jedaSegarkan: Duration.zero);
      await bukaAplikasi(tester, masuk: false, server: server);
      await ketuk(tester, Teks.mulaiTombol);
      Finder kolom(String label) => find.descendant(
        of: find.widgetWithText(KolomBerlabel, label),
        matching: find.byType(TextFormField),
      );
      Future<void> geserKe(Finder f) async {
        await tester.scrollUntilVisible(
          f,
          200,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .last,
        );
        await tester.pumpAndSettle();
      }

      await tester.enterText(kolom(Teks.labelNama), 'Contoh');
      await tester.enterText(kolom(Teks.labelNomorHp), '081234567890');
      await tester.enterText(
        kolom(Teks.labelKataSandi),
        'kata-sandi-12-karakter',
      );
      final belum = find.widgetWithText(OutlinedButton, Teks.belum);
      await geserKe(belum);
      await tester.tap(belum);
      await geserKe(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      final daftar = find.widgetWithText(FilledButton, Teks.tombolDaftar);
      await geserKe(daftar);
      await tester.tap(daftar);
      await tester.pumpAndSettle();

      expect(server.isiDaftar, hasLength(1));
      expect(find.text(judul[0]), findsOneWidget);
      expect(find.byType(KerangkaUtama), findsNothing);
      // Jawaban di formulir Daftar langsung dipakai layar 4.
      for (var i = 0; i < 3; i++) {
        await ketuk(tester, Teks.panduanLanjut);
      }
      expect(find.text(Teks.panduanHaidIsiBelum), findsOneWidget);
      await bongkar(tester, db);
    });
  });

  group('sekali per akun', () {
    testWidgets('dibuka ulang: langsung Beranda', (tester) async {
      await bukaAplikasi(tester);
      expect(find.byType(PanduanPage), findsOneWidget);
      await ketuk(tester, Teks.panduanLewati);

      await bukaAplikasi(tester);
      expect(find.byType(PanduanPage), findsNothing);
      expect(find.byType(KerangkaUtama), findsOneWidget);
      await bongkar(tester, db);
    });

    testWidgets('aplikasi mati di tengah panduan: tidak tampil lagi sendiri', (
      tester,
    ) async {
      await bukaAplikasi(tester);
      await ketuk(tester, Teks.panduanLanjut);
      await bukaAplikasi(tester);
      expect(find.byType(PanduanPage), findsNothing);
      await bongkar(tester, db);
    });

    testWidgets('penanda gagal dibaca: langsung Beranda, tanpa panduan', (
      tester,
    ) async {
      await bukaAplikasi(
        tester,
        giliran: (_) async => throw StateError('rusak'),
      );
      expect(find.byType(PanduanPage), findsNothing);
      expect(find.byType(KerangkaUtama), findsOneWidget);
      expect(tester.takeException(), isNull);
      await bongkar(tester, db);
    });
  });

  group('layar 4 mengikuti jawaban "Sudah pernah haid?"', () {
    for (final (nama, jawaban, isi) in [
      ('Sudah', true, Teks.panduanHaidIsiSudah),
      ('Belum', false, Teks.panduanHaidIsiBelum),
      ('belum dijawab', null, Teks.panduanHaidIsiBelumDijawab),
    ]) {
      group(nama, () {
        simpanJawaban(jawaban);
        testWidgets('kalimatnya sesuai', (tester) async {
          await bukaAplikasi(tester);
          for (var i = 0; i < 3; i++) {
            await ketuk(tester, Teks.panduanLanjut);
          }
          expect(find.text(isi), findsOneWidget);
          await bongkar(tester, db);
        });
      });
    }
  });

  group('penutup', () {
    testWidgets('izin diberikan, lalu "Atur jadwal sekarang" membuka Jadwal', (
      tester,
    ) async {
      await bukaAplikasi(tester);
      await sampaiPenutup(tester);
      await ketuk(tester, Teks.panduanIzinkan);
      expect(layanan.jumlahMintaIzin, 1);
      expect(find.text(Teks.panduanSiapJudul), findsOneWidget);
      expect(find.text(Teks.panduanIzinDitolak), findsNothing);

      await ketuk(tester, Teks.panduanAturJadwal);
      expect(find.byType(JadwalPage), findsOneWidget);
      expect(find.byType(BerandaPage), findsNothing);
      expect(find.byType(KerangkaUtama), findsOneWidget);
      await bongkar(tester, db);
    });

    testWidgets('izin ditolak: petunjuk, Bantuan, dan tidak dipaksa', (
      tester,
    ) async {
      layanan.izinkanSaatDiminta = false;
      await bukaAplikasi(tester);
      await sampaiPenutup(tester);
      await ketuk(tester, Teks.panduanIzinkan);
      expect(layanan.jumlahMintaIzin, 1);
      expect(find.text(Teks.panduanIzinDitolak), findsOneWidget);

      await ketuk(tester, Teks.bantuanPengingat);
      expect(find.byType(BantuanPage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(Teks.panduanSiapJudul), findsOneWidget);

      await ketuk(tester, Teks.panduanKeBeranda);
      expect(find.text(Teks.sapaan(penggunaTes.nama)), findsOneWidget);
      // Beranda hanya menampilkan kartu, tidak meminta izin sendiri.
      expect(find.text(Teks.izinNotifikasiMati), findsOneWidget);
      expect(layanan.jumlahMintaIzin, 1);
      await bongkar(tester, db);
    });

    testWidgets('"Nanti saja": dialog Android tidak muncul', (tester) async {
      await bukaAplikasi(tester);
      await sampaiPenutup(tester);
      await ketuk(tester, Teks.izinNanti);
      expect(layanan.jumlahMintaIzin, 0);
      expect(find.text(Teks.panduanIzinDitolak), findsOneWidget);
      await bongkar(tester, db);
    });

    testWidgets('izin sudah ada: langsung tawaran jadwal', (tester) async {
      layanan.notifikasi = true;
      await bukaAplikasi(tester);
      await sampaiPenutup(tester);
      expect(find.text(Teks.panduanIzinJudul), findsNothing);
      expect(find.text(Teks.panduanSiapJudul), findsOneWidget);
      expect(layanan.jumlahMintaIzin, 0);
      await bongkar(tester, db);
    });

    testWidgets('tombol kembali Android di penutup menuju Beranda', (
      tester,
    ) async {
      await bukaAplikasi(tester);
      await sampaiPenutup(tester);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(KerangkaUtama), findsOneWidget);
      await bongkar(tester, db);
    });
  });

  group('ulang dari Profil', () {
    Future<void> bukaDariProfil(WidgetTester tester) async {
      await bukaAplikasi(tester, giliran: (_) async => false);
      await ketuk(tester, Teks.navProfil);
      await tester.scrollUntilVisible(
        find.text(Teks.panduanPenggunaan),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await ketuk(tester, Teks.panduanPenggunaan);
      expect(find.byType(PanduanPage), findsOneWidget);
    }

    testWidgets(
      'Mulai kembali ke Profil tanpa meminta izin, bisa berkali-kali',
      (tester) async {
        await bukaDariProfil(tester);
        await sampaiPenutup(tester);
        expect(find.byType(PanduanPage), findsNothing);
        expect(find.text(Teks.panduanPenggunaan), findsOneWidget);
        expect(layanan.jumlahMintaIzin, 0);

        await ketuk(tester, Teks.panduanPenggunaan);
        expect(find.text(judul[0]), findsOneWidget);
        await ketuk(tester, Teks.panduanLewati);
        expect(find.text(Teks.panduanPenggunaan), findsOneWidget);
        await bongkar(tester, db);
      },
    );

    testWidgets('tombol kembali Android kembali ke Profil', (tester) async {
      await bukaDariProfil(tester);
      await ketuk(tester, Teks.panduanLanjut);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(PanduanPage), findsNothing);
      expect(find.text(Teks.panduanPenggunaan), findsOneWidget);
      await bongkar(tester, db);
    });
  });

  group('aksesibilitas', () {
    testWidgets('isi layar dibaca lengkap, lalu Lanjut, lalu Lewati', (
      tester,
    ) async {
      final pegangan = tester.ensureSemantics();
      await bukaAplikasi(tester);
      final urutan = tester.semantics
          .simulatedAccessibilityTraversal()
          .map((n) => n.label)
          .where((l) => l.isNotEmpty)
          .toList();
      expect(urutan, [
        Teks.labelLayarPanduan(
          1,
          5,
          Teks.panduanSelamatDatangJudul,
          Teks.panduanSelamatDatangIsi,
        ),
        Teks.panduanLanjut,
        Teks.panduanLewati,
      ]);
      // Layar baru langsung dibacakan.
      expect(
        tester.getSemantics(find.text(judul[0])),
        isSemantics(isLiveRegion: true),
      );
      pegangan.dispose();
      await bongkar(tester, db);
    });

    testWidgets('tombol minimal 48 dp', (tester) async {
      await bukaAplikasi(tester);
      for (final f in [
        find.widgetWithText(FilledButton, Teks.panduanLanjut),
        find.widgetWithText(TextButton, Teks.panduanLewati),
      ]) {
        expect(tester.getSize(f).height, greaterThanOrEqualTo(48));
      }
      await bongkar(tester, db);
    });

    testWidgets('Hapus animasi: Lanjut dan geseran langsung pindah', (
      tester,
    ) async {
      hapusAnimasi(tester);
      await bukaAplikasi(tester);
      await tester.tap(find.text(Teks.panduanLanjut));
      // Satu bingkai saja: tidak ada halaman yang terlihat separuh jalan.
      await tester.pump();
      expect(find.text(judul[1]), findsOneWidget);
      expect(find.text(judul[0]), findsNothing);
      // Titik penunjuk juga langsung di ukuran akhir (24 + jarak 2 x 4).
      await tester.pump();
      expect(
        tester.getSize(find.byKey(const ValueKey('titik-panduan-1'))).width,
        32,
      );

      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pump();
      expect(find.text(judul[2]), findsOneWidget);
      expect(find.text(judul[1]), findsNothing);
      await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
      await tester.pump();
      expect(find.text(judul[1]), findsOneWidget);
      await bongkar(tester, db);
    });

    void ujiHurufBesar() {
      for (final jawaban in [true, false, null]) {
        group('jawaban $jawaban', () {
          simpanJawaban(jawaban);
          testWidgets('huruf 130% di 360 x 690 tanpa luapan', (tester) async {
            hpKecilHurufBesar(tester);
            layanan.izinkanSaatDiminta = false;
            await bukaAplikasi(tester);
            for (var i = 0; i < 5; i++) {
              expect(tester.takeException(), isNull, reason: 'layar ${i + 1}');
              await ketuk(
                tester,
                i < 4 ? Teks.panduanLanjut : Teks.panduanMulai,
              );
            }
            expect(tester.takeException(), isNull, reason: 'langkah izin');
            await ketuk(tester, Teks.panduanIzinkan);
            expect(find.text(Teks.panduanIzinDitolak), findsOneWidget);
            expect(tester.takeException(), isNull, reason: 'izin ditolak');
            await bongkar(tester, db);
          });
        });
      }
    }

    group('huruf uji', ujiHurufBesar);
    // Huruf asli tetap terpasang sampai akhir berkas, jadi grup terakhir.
    group('huruf asli', () {
      setUpAll(muatHurufAsli);
      ujiHurufBesar();

      testWidgets('kelima layar muat tanpa perlu digulir', (tester) async {
        hpKecilHurufBesar(tester);
        await bukaAplikasi(tester);
        for (final j in judul) {
          final gulir = tester.state<ScrollableState>(
            find
                .ancestor(of: find.text(j), matching: find.byType(Scrollable))
                .first,
          );
          expect(gulir.position.maxScrollExtent, 0, reason: j);
          if (j != judul.last) await ketuk(tester, Teks.panduanLanjut);
        }
        await bongkar(tester, db);
      });
    });
  });
}
