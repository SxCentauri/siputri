import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/ilustrasi.dart';
import '../../core/komponen.dart';
import '../../core/status_kejadian.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import '../../core/zona_waktu.dart';
import '../../data/local/data_provider.dart';
import '../../notifications/pengingat_provider.dart';
import '../auth/sesi_provider.dart';
import '../bantuan/bantuan_page.dart';
import '../haid/kartu_kalender_haid.dart';
import '../jadwal/jadwal_page.dart' show bukaFormulirJadwal;
import '../jadwal/jadwal_provider.dart';
import '../kerangka/tab_utama_provider.dart';
import '../profil/kartu_jam_hp.dart';
import '../riwayat/baris_hari.dart';
import '../riwayat/riwayat_provider.dart';
import '../jadwal/kartu_pilih_hari.dart';
import 'beranda_provider.dart';
import 'jadwal_berikutnya.dart';
import 'kartu_hari_ini.dart';
import 'kartu_izin.dart';

/// Beranda: sapaan, pengingat berikutnya, jadwal hari
/// ini dengan tombol Sudah minum, kalender haid, dan ringkasan minggu ini.
class BerandaPage extends ConsumerWidget {
  const BerandaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final berikutnya = ref.watch(kejadianBerikutnyaProvider);
    final pengguna = ref.watch(sesiProvider).value;
    final adaJadwal = ref.watch(jadwalAktifProvider).value?.isNotEmpty;
    final hariIni = hariIniDiZona(
      ref.watch(waktuSekarangProvider)(),
      ref.watch(zonaPerangkatProvider),
    );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
          // Elemen muncul berurutan sekali saat Beranda dibuka.
          children: masukBerurutan([
            _Sapaan(
              tanggal: Teks.tanggalDenganHari(hariIni),
              nama: pengguna?.nama,
            ),
            const SizedBox(height: 16),
            const KartuIzin(),
            const KartuJamHp(),
            // Pengguna lama: pilih satu hari dan jam minum.
            const KartuPilihHari(),
            berikutnya.when(
              data: (k) => _KartuBerikutnya(
                berikutnya: k,
                hariIni: hariIni,
                adaJadwal: adaJadwal ?? false,
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Text(Teks.gagalMemuat),
            ),
            const SizedBox(height: 16),
            // Kartu hari ini hanya bila hari ini ada kejadian; selain itu
            // tanggal minum berikutnya.
            KartuHariIni(
              gantinya: berikutnya.value == null
                  ? null
                  : _BarisMinumBerikutnya(tanggal: berikutnya.value!.tanggal),
            ),
            // Kalender haid di bawah kartu jadwal.
            const BagianHaidBeranda(),
            const SizedBox(height: 12),
            _KartuMingguIni(hariIni: hariIni),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const BantuanPage()),
              ),
              icon: IkonGaris(IkonSiputri.tanya),
              label: const Text(Teks.bukaBantuan),
            ),
            // Tombol uji hanya ada di versi debug. kDebugMode bernilai tetap
            // false di versi rilis, jadi tombol ini ikut terbuang saat build.
            if (kDebugMode) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () => _ujiNotifikasi(context, ref),
                icon: const Icon(Icons.bug_report),
                label: const Text(Teks.ujiNotifikasi),
              ),
            ],
          ]),
        ),
      ),
    );
  }

  Future<void> _ujiNotifikasi(BuildContext context, WidgetRef ref) async {
    await ref
        .read(layananNotifikasiProvider)
        .jadwalkanUji(const Duration(minutes: 1));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(Teks.ujiNotifikasiDijadwalkan)),
    );
  }
}

/// Tanggal hari ini dan "Halo, nama".
class _Sapaan extends StatelessWidget {
  const _Sapaan({required this.tanggal, required this.nama});

  final String tanggal;
  final String? nama;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tanggal,
            style: const TextStyle(
              fontFamily: HurufSiputri.isi,
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: WarnaSiputri.tinta2,
            ),
          ),
          if (nama != null)
            Semantics(
              header: true,
              child: Text(Teks.sapaan(nama!), style: gayaJudulHalaman),
            ),
        ],
      ),
    );
  }
}

/// "Minum berikutnya: Kamis, 17 Desember" di tempat Kartu hari ini, pada
/// hari tanpa kejadian.
class _BarisMinumBerikutnya extends StatelessWidget {
  const _BarisMinumBerikutnya({required this.tanggal});

  final String tanggal;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            IkonGaris(IkonSiputri.kalender, warna: WarnaSiputri.berry),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                Teks.minumBerikutnya(Teks.tanggalDenganHari(tanggal)),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu berry: jam pengingat berikutnya, dengan hiasan tablet.
///
/// Hiasan tablet menempati pojok kanan atas. Teks diberi ruang kanan
/// [ruangHiasanTablet] agar tidak pernah tertimpa lingkaran tablet,
/// termasuk saat huruf diperbesar 130% di layar sempit. Tombol "Atur jadwal"
/// berada di bawah lingkaran, jadi memakai lebar penuh.
class _KartuBerikutnya extends StatelessWidget {
  const _KartuBerikutnya({
    required this.berikutnya,
    required this.hariIni,
    required this.adaJadwal,
  });

  final KejadianMendatang? berikutnya;
  final String hariIni;

  /// Ada jadwal aktif, tetapi belum ada kejadian (jadwal lama tanpa hari):
  /// kartu pilih hari di atas yang menjelaskan.
  final bool adaJadwal;

  static const _putih = WarnaSiputri.putih;

  @override
  Widget build(BuildContext context) {
    final data = berikutnya;
    final tanpaJadwal = data == null && !adaJadwal;
    return Card(
      key: const Key('kartu-pengingat-berikutnya'),
      color: WarnaSiputri.berry,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(28)),
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -18,
            top: -14,
            child: HiasanTablet(key: Key('hiasan-tablet')),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: ruangHiasanTablet),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: ShapeDecoration(
                          color: _putih.withValues(alpha: .18),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          Teks.pengingatBerikutnya,
                          style: TextStyle(
                            fontFamily: HurufSiputri.isi,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _putih,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (data == null)
                        Text(
                          adaJadwal
                              ? Teks.pilihHariDulu
                              : Teks.berandaBelumAdaPengingat,
                          style: const TextStyle(
                            fontFamily: HurufSiputri.isi,
                            fontSize: 16,
                            height: 1.5,
                            color: _putih,
                          ),
                        )
                      else ...[
                        // Jam besar boleh mengecil di layar sempit, tidak
                        // pernah meluap ke hiasan.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            data.jam,
                            style: const TextStyle(
                              fontFamily: HurufSiputri.judul,
                              fontWeight: FontWeight.w700,
                              fontSize: 56,
                              height: 1,
                              letterSpacing: -1.1,
                              color: _putih,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          kapanKejadian(data.tanggal, hariIni),
                          style: const TextStyle(
                            fontFamily: HurufSiputri.isi,
                            fontSize: 16,
                            color: WarnaSiputri.merahMudaTablet,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (tanpaJadwal) ...[
                  const SizedBox(height: 16),
                  EfekTekan(
                    child: FilledButton.icon(
                      key: const Key('tombol-atur-jadwal'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _putih,
                        foregroundColor: WarnaSiputri.berry,
                        minimumSize: const Size.fromHeight(
                          UkuranSiputri.tinggiTombol,
                        ),
                      ),
                      onPressed: () => bukaFormulirJadwal(context),
                      icon: IkonGaris(
                        IkonSiputri.tambah,
                        warna: WarnaSiputri.berry,
                      ),
                      label: const Text(Teks.aturJadwal),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Ruang kanan teks kartu pengingat berikutnya. Lingkaran tablet di hiasan
/// (150 x 150, digeser 18 ke kanan) berakhir 20 dari tepi kanan kartu dan
/// mulai 80 dari tepi kanan; dikurangi padding kartu 22, sisanya 58, lalu
/// ditambah jarak aman.
const ruangHiasanTablet = 70.0;

const _gayaRingkas = TextStyle(
  fontFamily: HurufSiputri.isi,
  fontSize: 15,
  fontWeight: FontWeight.w600,
  color: WarnaSiputri.tinta,
);

/// Kartu Minggu ini: cincin kepatuhan, jumlah diminum, dan tujuh hari.
class _KartuMingguIni extends ConsumerWidget {
  const _KartuMingguIni({required this.hariIni});

  final String hariIni;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ringkasan = ref.watch(ringkasanMingguProvider).value;
    // Belum ada jadwal sama sekali: kartu belum berarti apa-apa.
    if (ringkasan == null || ringkasan.kosong) return const SizedBox.shrink();
    final kepatuhan = ringkasan.kepatuhan;
    final persen = kepatuhan == null ? null : (kepatuhan * 100).round();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(UkuranSiputri.jarakKartu),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    Teks.mingguIni,
                    style: TextStyle(
                      fontFamily: HurufSiputri.isi,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: WarnaSiputri.tinta,
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: WarnaSiputri.berry,
                    textStyle: const TextStyle(
                      fontFamily: HurufSiputri.isi,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () =>
                      ref.read(tabUtamaProvider.notifier).pilih(TabUtama.rekap),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Flexible(child: Text(Teks.lihatRekap)),
                      const SizedBox(width: 4),
                      IkonGaris(
                        IkonSiputri.chevronKanan,
                        ukuran: 18,
                        warna: WarnaSiputri.berry,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Semantics(
                  label: Teks.labelKepatuhan(persen),
                  container: true,
                  excludeSemantics: true,
                  child: CincinPersen(
                    nilai: kepatuhan,
                    ukuran: 84,
                    jari: 34,
                    tebal: 9,
                    gayaAngka: const TextStyle(
                      fontFamily: HurufSiputri.judul,
                      fontWeight: FontWeight.w700,
                      fontSize: 21,
                      color: WarnaSiputri.tinta,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: kepatuhan == null
                      ? const Text(Teks.mingguBelumAdaData, style: _gayaRingkas)
                      // Hitungan berganti dengan animasi angka setelah
                      // mencatat minum.
                      : AngkaBeranimasi(
                          nilai: ringkasan
                              .jumlahStatus(StatusKejadian.diminum)
                              .toDouble(),
                          pembentuk: (context, v) => Text(
                            Teks.diminumDariJadwal(
                              v.round(),
                              ringkasan.pembagi,
                            ),
                            style: _gayaRingkas,
                          ),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            BarisHari(ringkasan: ringkasan, hariIni: hariIni),
          ],
        ),
      ),
    );
  }
}
