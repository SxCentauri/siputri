import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/aturan_haid.dart';
import '../../core/format_waktu.dart';
import '../../core/ikon_siputri.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import '../../data/local/data_provider.dart';
import '../auth/kotak_pesan.dart';
import 'haid_provider.dart';

/// Kalimat untuk setiap kesalahan haid. [saatTutup] memilih kalimat
/// "lebih dari 31 hari" untuk menutup haid (ajakan menghapus catatan).
String pesanKesalahanHaid(JenisKesalahanHaid jenis, {bool saatTutup = false}) {
  return switch (jenis) {
    JenisKesalahanHaid.tanggalMasaDepan => Teks.haidTanggalBelumTiba,
    JenisKesalahanHaid.sudahAdaPeriodeBerjalan => Teks.haidMasihBerjalan,
    JenisKesalahanHaid.tidakAdaPeriodeBerjalan => Teks.haidTidakBerjalan,
    JenisKesalahanHaid.selesaiSebelumMulai => Teks.haidSelesaiSebelumMulai,
    JenisKesalahanHaid.terlaluLama =>
      saatTutup ? Teks.haidTerlaluLamaTutup : Teks.haidTerlaluLama,
    JenisKesalahanHaid.bertumpangTindih => Teks.haidBertumpangTindih,
    JenisKesalahanHaid.tidakDitemukan => Teks.haidTidakDitemukan,
  };
}

/// Membuka lembar bawah "Kapan haidmu mulai?".
Future<void> bukaLembarMulaiHaid(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: WarnaSiputri.putih,
    // Naik dengan kurva halus, tanpa gerak bila dimatikan.
    sheetAnimationStyle: gayaLembarBawah(context),
    builder: (_) => const LembarMulaiHaid(),
  );
}

/// Lembar bawah berisi kolom tanggal mulai (bawaan hari ini), Simpan, dan
/// Batal. Tanggal yang belum tiba tidak bisa dipilih; tanggal lalu boleh
/// tanpa batas mundur. Aturan lain diperiksa repository.
class LembarMulaiHaid extends ConsumerStatefulWidget {
  const LembarMulaiHaid({super.key});

  @override
  ConsumerState<LembarMulaiHaid> createState() => _LembarMulaiHaidState();
}

class _LembarMulaiHaidState extends ConsumerState<LembarMulaiHaid> {
  String? _tanggal;
  String? _galat;
  bool _menyimpan = false;

  @override
  Widget build(BuildContext context) {
    final hariIni = ref.watch(keadaanHaidProvider)?.hariIni;
    if (hariIni == null) return const SizedBox(height: 120);
    final tanggal = _tanggal ?? hariIni;
    final adalahHariIni = tanggal == hariIni;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                Teks.kapanHaidMulai,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            const SizedBox(height: 16),
            if (_galat != null) ...[
              KotakPesan(pesan: _galat!),
              const SizedBox(height: 12),
            ],
            Text(
              Teks.tanggalMulaiHaid,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            Semantics(
              button: true,
              label: Teks.labelKolomTanggalMulai(tanggal, adalahHariIni),
              excludeSemantics: true,
              child: InkWell(
                onTap: _menyimpan ? null : () => _pilihTanggal(hariIni),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 56),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: WarnaSiputri.garisIsian,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      IkonGaris(
                        IkonSiputri.kalender,
                        warna: WarnaSiputri.ikonKolom,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            text: Teks.tanggalSingkat(tanggal),
                            children: [
                              if (adalahHariIni)
                                const TextSpan(
                                  text: ' ${Teks.hariIniDalamKurung}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w500,
                                    color: WarnaSiputri.tinta2,
                                  ),
                                ),
                            ],
                          ),
                          style: const TextStyle(
                            fontFamily: HurufSiputri.isi,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: WarnaSiputri.tinta,
                          ),
                        ),
                      ),
                      IkonGaris(
                        IkonSiputri.chevronBawah,
                        warna: WarnaSiputri.ikonKolom,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              Teks.petunjukTanggalMulaiHaid,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: WarnaSiputri.tinta2),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _menyimpan ? null : () => _simpan(tanggal),
              child: const Text(Teks.simpan),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _menyimpan ? null : () => Navigator.of(context).pop(),
              child: const Text(Teks.batal),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pilihTanggal(String hariIni) async {
    final akhir = teksKeTanggal(hariIni);
    final awal = teksKeTanggal(_tanggal ?? hariIni);
    final hasil = await showDatePicker(
      context: context,
      initialDate: awal,
      // Tanpa batas mundur. Satu tahun cukup sebagai batas kalender;
      // aturan 31 hari diperiksa saat menyimpan dengan kalimat yang jelas.
      firstDate: akhir.subtract(const Duration(days: 366)),
      // Tanggal yang belum tiba tidak bisa dipilih.
      lastDate: akhir,
      currentDate: akhir,
      helpText: Teks.pilihTanggalMulaiHaid,
      cancelText: Teks.batal,
      confirmText: Teks.ok,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (hasil == null || !mounted) return;
    setState(() {
      _tanggal = tanggalKeTeks(hasil);
      _galat = null;
    });
  }

  Future<void> _simpan(String tanggal) async {
    final id = ref.read(idPenggunaProvider);
    if (id == null) return;
    setState(() {
      _menyimpan = true;
      _galat = null;
    });
    try {
      await ref.read(periodeHaidRepositoryProvider).mulaiHaid(id, tanggal);
      if (mounted) Navigator.of(context).pop();
      return;
    } on KesalahanHaid catch (e) {
      _galat = pesanKesalahanHaid(e.jenis);
    } catch (_) {
      _galat = Teks.haidGagalDisimpan;
    }
    if (mounted) setState(() => _menyimpan = false);
  }
}

/// Dialog "Haidmu sudah selesai?". Tanggal selesai = hari ini.
Future<void> tanyaSelesaiHaid(BuildContext context, WidgetRef ref) async {
  final keadaan = ref.read(keadaanHaidProvider);
  final berjalan = keadaan?.berjalan;
  if (keadaan == null || berjalan == null) return;
  final lama = lamaHariHaid(berjalan.mulai, keadaan.hariIni);

  final setuju = await showDialog<bool>(
    context: context,
    builder: (konteks) => AlertDialog(
      title: const Text(Teks.haidmuSudahSelesai),
      content: Text(
        Teks.isiKonfirmasiSelesai(keadaan.hariIni, berjalan.mulai, lama),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(konteks).pop(false),
          child: const Text(Teks.belum),
        ),
        FilledButton(
          onPressed: () => Navigator.of(konteks).pop(true),
          child: const Text(Teks.yaSudahSelesai),
        ),
      ],
    ),
  );
  if (setuju != true || !context.mounted) return;
  await selesaikanHaidHariIni(context, ref);
}

/// Menutup haid dengan tanggal hari ini. Kesalahan ditampilkan dengan
/// kotak pesan di dialog; haid yang lebih dari 31 hari diberi jalan keluar
/// "Hapus catatan haid ini".
Future<void> selesaikanHaidHariIni(BuildContext context, WidgetRef ref) async {
  final keadaan = ref.read(keadaanHaidProvider);
  final id = ref.read(idPenggunaProvider);
  final berjalan = keadaan?.berjalan;
  if (keadaan == null || id == null || berjalan == null) return;
  try {
    await ref
        .read(periodeHaidRepositoryProvider)
        .selesaiHaid(id, keadaan.hariIni);
  } on KesalahanHaid catch (e) {
    if (!context.mounted) return;
    await _tampilkanGalat(context, ref, e.jenis, berjalan.id, berjalan.mulai);
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text(Teks.haidGagalDisimpan)));
  }
}

Future<void> _tampilkanGalat(
  BuildContext context,
  WidgetRef ref,
  JenisKesalahanHaid jenis,
  String idPeriode,
  String mulai,
) async {
  final bolehHapus = jenis == JenisKesalahanHaid.terlaluLama;
  final hapus = await showDialog<bool>(
    context: context,
    builder: (konteks) => AlertDialog(
      content: KotakPesan(
        pesan: pesanKesalahanHaid(jenis, saatTutup: true),
        tindakan: bolehHapus
            ? OutlinedButton(
                onPressed: () => Navigator.of(konteks).pop(true),
                child: const Text(Teks.hapusCatatanHaid),
              )
            : null,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(konteks).pop(false),
          child: const Text(Teks.kembali),
        ),
      ],
    ),
  );
  if (hapus == true && context.mounted) {
    await hapusCatatanHaid(context, ref, idPeriode, mulai);
  }
}

/// Membatalkan catatan haid (hapus lunak) setelah dikonfirmasi.
Future<void> hapusCatatanHaid(
  BuildContext context,
  WidgetRef ref,
  String idPeriode,
  String mulai,
) async {
  final setuju = await showDialog<bool>(
    context: context,
    builder: (konteks) => AlertDialog(
      title: const Text(Teks.judulHapusCatatanHaid),
      content: Text(Teks.isiHapusCatatanHaid(mulai)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(konteks).pop(false),
          child: const Text(Teks.batal),
        ),
        FilledButton(
          onPressed: () => Navigator.of(konteks).pop(true),
          child: const Text(Teks.hapus),
        ),
      ],
    ),
  );
  final id = ref.read(idPenggunaProvider);
  if (setuju != true || id == null || !context.mounted) return;
  final pesan = ScaffoldMessenger.of(context);
  try {
    await ref
        .read(periodeHaidRepositoryProvider)
        .batalkanPeriode(id, idPeriode);
    pesan.showSnackBar(const SnackBar(content: Text(Teks.catatanHaidDihapus)));
  } catch (_) {
    pesan.showSnackBar(const SnackBar(content: Text(Teks.haidGagalDisimpan)));
  }
}

/// Lembar "Apakah haidmu masih berlangsung?". Masih: lembar
/// ditutup dan ditanya lagi saat aplikasi dibuka berikutnya. Sudah
/// selesai: haid ditutup dengan tanggal hari ini.
Future<void> tanyaHaidMasihBerlangsung(
  BuildContext context,
  WidgetRef ref,
) async {
  final keadaan = ref.read(keadaanHaidProvider);
  final berjalan = keadaan?.berjalan;
  if (keadaan == null || berjalan == null) return;
  // Ditandai lebih dulu agar lembar tidak muncul dua kali.
  ref.read(tanyaHaidDijawabProvider.notifier).tandai(berjalan.id);
  final hari = hariKeHaid(berjalan.mulai, keadaan.hariIni);

  final sudahSelesai = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: WarnaSiputri.putih,
    // Naik dengan kurva halus, tanpa gerak bila dimatikan.
    sheetAnimationStyle: gayaLembarBawah(context),
    builder: (konteks) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                Teks.haidMasihBerlangsung,
                style: Theme.of(konteks).textTheme.headlineSmall,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              Teks.isiHaidMasihBerlangsung(hari, berjalan.mulai),
              style: Theme.of(konteks).textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.of(konteks).pop(false),
              child: const Text(Teks.masihBerlangsung),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(konteks).pop(true),
              child: const Text(Teks.sudahSelesai),
            ),
          ],
        ),
      ),
    ),
  );
  if (sudahSelesai == true && context.mounted) {
    await selesaikanHaidHariIni(context, ref);
  }
}
