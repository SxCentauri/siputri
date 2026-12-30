import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/aturan_haid.dart';
import '../../core/format_waktu.dart';
import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import '../../data/local/data_provider.dart';
import '../../data/local/database.dart';
import '../auth/kotak_pesan.dart';
import 'aksi_haid.dart';
import 'haid_provider.dart';

/// Bagian kalender haid di Beranda: kartu "Sudah pernah haid?" untuk akun
/// yang belum menjawab, kartu Kalender haid,
/// atau tidak ada apa-apa bila jawabannya Belum.
class BagianHaidBeranda extends ConsumerWidget {
  const BagianHaidBeranda({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Widget isi = switch (ref.watch(tampilanHaidBerandaProvider)) {
      TampilanHaidBeranda.tidakAda => const SizedBox.shrink(),
      TampilanHaidBeranda.tanyaPernahHaid => const KartuTanyaPernahHaid(),
      TampilanHaidBeranda.kalender => const KartuKalenderHaid(),
    };
    if (isi is SizedBox) return isi;
    return Padding(padding: const EdgeInsets.only(top: 12), child: isi);
  }
}

/// Kartu Kalender haid: chip status, kalender bulan ini dengan tanda tetes,
/// legenda, keterangan, dan satu tombol.
class KartuKalenderHaid extends ConsumerStatefulWidget {
  const KartuKalenderHaid({super.key});

  @override
  ConsumerState<KartuKalenderHaid> createState() => _KartuKalenderHaidState();
}

class _KartuKalenderHaidState extends ConsumerState<KartuKalenderHaid> {
  /// Haid lebih dari [ambangTanyaHaidMasihBerlangsung] hari: tanyakan sekali
  /// per periode sejak aplikasi dibuka, hanya saat Beranda
  /// berada paling depan.
  void _tanyaBilaPerlu(KeadaanHaid keadaan) {
    final berjalan = keadaan.berjalan;
    if (berjalan == null || !keadaan.perluTanyaMasihHaid) return;
    if (ref.read(tanyaHaidDijawabProvider).contains(berjalan.id)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
      if (ref.read(tanyaHaidDijawabProvider).contains(berjalan.id)) return;
      tanyaHaidMasihBerlangsung(context, ref);
    });
  }

  @override
  Widget build(BuildContext context) {
    final keadaan = ref.watch(keadaanHaidProvider);
    if (keadaan == null) return const SizedBox.shrink();
    _tanyaBilaPerlu(keadaan);
    final ditolak = ref.watch(haidDitolakServerProvider).value ?? false;
    final kurangiGerak = gerakDimatikan(context);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _KepalaKartu(keadaan: keadaan),
            const SizedBox(height: 12),
            _JudulBulanDanLegenda(hariIni: keadaan.hariIni),
            const SizedBox(height: 10),
            _KalenderHaid(keadaan: keadaan),
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: kurangiGerak ? Duration.zero : Gerak.sedang,
              child: keadaan.sedangHaid
                  ? _BagianSedangHaid(
                      key: const ValueKey('sedang'),
                      mulai: keadaan.berjalan!.mulai,
                    )
                  : _BagianTidakHaid(
                      key: const ValueKey('tidak'),
                      terakhir: keadaan.terakhirSelesai,
                    ),
            ),
            if (ditolak) ...[
              const SizedBox(height: 12),
              const KotakPesan(pesan: Teks.haidDitolakServer),
            ],
          ],
        ),
      ),
    );
  }
}

class _KepalaKartu extends StatelessWidget {
  const _KepalaKartu({required this.keadaan});

  final KeadaanHaid keadaan;

  @override
  Widget build(BuildContext context) {
    final hariKe = keadaan.hariKe;
    final chip = hariKe == null
        ? Teks.tidakSedangHaid
        : Teks.sedangHaidHariKe(hariKe);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: WarnaSiputri.blush,
                shape: BoxShape.circle,
              ),
              child: IkonGaris(
                IkonSiputri.tetes,
                ukuran: 20,
                warna: WarnaSiputri.berry,
              ),
            ),
            const SizedBox(width: 10),
            // Flexible: judul boleh turun baris saat huruf diperbesar.
            Flexible(
              child: Semantics(
                header: true,
                child: Text(
                  Teks.kalenderHaid,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
          ],
        ),
        // Status dengan tulisan (dan tetes saat haid), bukan warna saja.
        // Berganti dengan AnimatedSwitcher.
        GantiHalus(
          skala: true,
          geser: 0,
          child: Container(
            key: ValueKey(chip),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: ShapeDecoration(
              color: hariKe == null ? WarnaSiputri.dasar : WarnaSiputri.blush,
              shape: StadiumBorder(
                side: hariKe == null
                    ? const BorderSide(color: WarnaSiputri.garis, width: 1.5)
                    : BorderSide.none,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hariKe != null) ...[
                  IkonGaris(
                    IkonSiputri.tetes,
                    ukuran: 14,
                    warna: WarnaSiputri.berryTua,
                  ),
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: Text(
                    chip,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: hariKe == null
                          ? WarnaSiputri.tinta2
                          : WarnaSiputri.berryTua,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _JudulBulanDanLegenda extends StatelessWidget {
  const _JudulBulanDanLegenda({required this.hariIni});

  final String hariIni;

  @override
  Widget build(BuildContext context) {
    final t = teksKeTanggal(hariIni);
    final gayaLegenda = Theme.of(context).textTheme.labelSmall;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 6,
      children: [
        Text(
          Teks.judulBulan(t.year, t.month),
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontFamily: HurufSiputri.judul),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _TandaHaid(ukuran: 16),
            const SizedBox(width: 5),
            Text(Teks.legendaHaid, style: gayaLegenda),
            const SizedBox(width: 12),
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: WarnaSiputri.berry, width: 2),
              ),
            ),
            const SizedBox(width: 5),
            Text(Teks.hariIni, style: gayaLegenda),
          ],
        ),
      ],
    );
  }
}

/// Bulatan berry dengan tetes putih: tanda hari haid. Bentuk tetes
/// membedakannya dari hari lain selain warna.
class _TandaHaid extends StatelessWidget {
  const _TandaHaid({required this.ukuran});

  final double ukuran;

  @override
  Widget build(BuildContext context) {
    // Muncul dengan efek pop kecil.
    return MunculPop(
      skalaAwal: .5,
      child: Container(
        width: ukuran,
        height: ukuran,
        decoration: const BoxDecoration(
          color: WarnaSiputri.berry,
          shape: BoxShape.circle,
        ),
        child: IkonGaris(
          IkonSiputri.tetes,
          ukuran: ukuran * .65,
          warna: WarnaSiputri.putih,
        ),
      ),
    );
  }
}

/// Kalender bulan ini (Senin sampai Minggu), hanya untuk dilihat.
class _KalenderHaid extends StatelessWidget {
  const _KalenderHaid({required this.keadaan});

  final KeadaanHaid keadaan;

  @override
  Widget build(BuildContext context) {
    final t = teksKeTanggal(keadaan.hariIni);
    final awal = tanggalKeTeks(DateTime.utc(t.year, t.month));
    final jumlahHari = DateTime.utc(t.year, t.month + 1, 0).day;
    // Kolom pertama Senin. DateTime.weekday: Senin = 1, Minggu = 7.
    final kosongDiAwal = teksKeTanggal(awal).weekday - 1;

    final sel = <Widget>[
      for (var i = 0; i < kosongDiAwal; i++) const SizedBox.shrink(),
      for (var hari = 1; hari <= jumlahHari; hari++)
        _SelHaid(
          tanggal: geserTanggal(awal, hari - 1),
          haid: keadaan.hariHaid(geserTanggal(awal, hari - 1)),
          hariIni: geserTanggal(awal, hari - 1) == keadaan.hariIni,
        ),
    ];
    while (sel.length % 7 != 0) {
      sel.add(const SizedBox.shrink());
    }

    final gayaHari = Theme.of(context).textTheme.labelSmall;
    return Semantics(
      container: true,
      label: Teks.labelKalenderHaid(Teks.judulBulan(t.year, t.month)),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Row(
              children: [
                for (final nama in Teks.namaHariSingkat)
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(nama, style: gayaHari),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          for (var baris = 0; baris < sel.length; baris += 7)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  for (final s in sel.sublist(baris, baris + 7))
                    Expanded(child: s),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SelHaid extends StatelessWidget {
  const _SelHaid({
    required this.tanggal,
    required this.haid,
    required this.hariIni,
  });

  final String tanggal;
  final bool haid;
  final bool hariIni;

  static const _ukuran = 34.0;

  @override
  Widget build(BuildContext context) {
    final angka = Text(
      '${teksKeTanggal(tanggal).day}',
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontWeight: haid || hariIni ? FontWeight.w700 : FontWeight.w600,
        color: haid ? WarnaSiputri.putih : WarnaSiputri.tinta,
      ),
    );
    return Semantics(
      // Satu sel satu simpul agar pembaca layar membaca tanggal satu per
      // satu, tidak digabung ke label kalender.
      container: true,
      label: Teks.labelSelHaid(tanggal, hariIni, haid),
      excludeSemantics: true,
      child: Center(
        child: SizedBox.square(
          dimension: _ukuran,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: haid ? WarnaSiputri.berry : null,
                  border: hariIni
                      ? Border.all(color: WarnaSiputri.berry, width: 2)
                      : null,
                  boxShadow: hariIni && haid
                      ? const [
                          BoxShadow(color: WarnaSiputri.putih, spreadRadius: 2),
                          BoxShadow(color: WarnaSiputri.berry, spreadRadius: 4),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: FittedBox(fit: BoxFit.scaleDown, child: angka),
              ),
              if (haid)
                Positioned(
                  top: -2,
                  right: -1,
                  child: IkonGaris(
                    IkonSiputri.tetes,
                    ukuran: 12,
                    warna: WarnaSiputri.berryTua,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BagianSedangHaid extends ConsumerWidget {
  const _BagianSedangHaid({super.key, required this.mulai});

  final String mulai;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          Teks.infoSedangHaid(mulai),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 10),
        EfekTekan(
          child: OutlinedButton.icon(
            onPressed: () => tanyaSelesaiHaid(context, ref),
            icon: IkonGaris(
              IkonSiputri.centang,
              tebal: 2.4,
              warna: WarnaSiputri.berry,
            ),
            label: const Text(Teks.haidSayaSudahSelesai),
          ),
        ),
      ],
    );
  }
}

class _BagianTidakHaid extends StatelessWidget {
  const _BagianTidakHaid({super.key, required this.terakhir});

  /// Haid terakhir yang sudah selesai, atau `null`.
  final PeriodeHaidData? terakhir;

  @override
  Widget build(BuildContext context) {
    final p = terakhir;
    final info = p == null
        ? Teks.infoBelumAdaHaid
        : Teks.infoHaidTerakhir(
            p.mulai,
            p.selesai!,
            lamaHariHaid(p.mulai, p.selesai!),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(info, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 10),
        EfekTekan(
          child: FilledButton.icon(
            onPressed: () => bukaLembarMulaiHaid(context),
            icon: IkonGaris(
              IkonSiputri.tetes,
              ukuran: 18,
              warna: WarnaSiputri.putih,
            ),
            label: const Text(Teks.sayaSedangHaid),
          ),
        ),
      ],
    );
  }
}

/// Kartu kecil "Sudah pernah haid?" untuk akun lama yang belum menjawab
///. X menutup kartu; kalender lalu tampil seperti biasa.
class KartuTanyaPernahHaid extends ConsumerWidget {
  const KartuTanyaPernahHaid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 8, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: WarnaSiputri.blush,
                    shape: BoxShape.circle,
                  ),
                  child: IkonGaris(
                    IkonSiputri.tetes,
                    ukuran: 20,
                    warna: WarnaSiputri.berry,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      Teks.sudahPernahHaid,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: Teks.tutupTanyaNanti,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: () {
                    final id = ref.read(idPenggunaProvider);
                    if (id != null) {
                      ref
                          .read(profilPenggunaRepositoryProvider)
                          .tutupKartuTanya(id);
                    }
                  },
                  icon: IkonGaris(
                    IkonSiputri.silang,
                    label: Teks.tutupTanyaNanti,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    Teks.keteranganPernahHaidBeranda,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  PilihanPernahHaid(
                    nilai: null,
                    saatDipilih: (jawaban) {
                      final id = ref.read(idPenggunaProvider);
                      if (id != null) {
                        ref
                            .read(profilPenggunaRepositoryProvider)
                            .simpanPernahHaid(id, jawaban);
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dua tombol berdampingan Sudah / Belum (Daftar dan Beranda). Pilihan
/// terpilih ditandai centang dan tulisan, bukan warna saja.
class PilihanPernahHaid extends StatelessWidget {
  const PilihanPernahHaid({
    super.key,
    required this.nilai,
    required this.saatDipilih,
  });

  final bool? nilai;
  final ValueChanged<bool> saatDipilih;

  @override
  Widget build(BuildContext context) {
    Widget tombol(bool jawaban, String teks) {
      final terpilih = nilai == jawaban;
      final isi = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (terpilih) ...[
            IkonGaris(
              IkonSiputri.centang,
              tebal: 2.4,
              warna: WarnaSiputri.putih,
            ),
            const SizedBox(width: 6),
          ],
          Flexible(child: Text(teks)),
        ],
      );
      return Expanded(
        child: Semantics(
          inMutuallyExclusiveGroup: true,
          checked: terpilih,
          child: EfekTekan(
            child: terpilih
                ? FilledButton(
                    onPressed: () => saatDipilih(jawaban),
                    child: isi,
                  )
                : OutlinedButton(
                    onPressed: () => saatDipilih(jawaban),
                    child: isi,
                  ),
          ),
        ),
      );
    }

    return Row(
      children: [
        tombol(true, Teks.sudah),
        const SizedBox(width: 10),
        tombol(false, Teks.belum),
      ],
    );
  }
}
