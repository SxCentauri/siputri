import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/kejadian_jadwal.dart';
import '../../core/ilustrasi.dart';
import '../../core/komponen.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import '../../core/zona_waktu.dart';
import '../../data/local/data_provider.dart';
import '../../data/local/data_status.dart';
import '../../data/local/database.dart';
import '../beranda/jadwal_berikutnya.dart';
import '../haid/haid_provider.dart';
import 'form_jadwal_page.dart';
import 'jadwal_provider.dart';
import 'kartu_pilih_hari.dart';
import 'peringatan_ubah_jadwal.dart';
import 'pilih_hari_minum.dart';

/// Halaman jadwal pengingat.
///
/// Satu jadwal aktif dengan satu hari minum dan satu jam. Hari
/// dipilih dengan tujuh pilihan; mengganti hari atau jam membuat jadwal
/// baru mulai hari ini sehingga riwayat tidak berubah. Pengguna
/// lama yang belum memilih hari, atau punya lebih dari satu jadwal aktif,
/// melihat kartu pilih hari. Sakelar "Pengingat aktif" dari desain tidak
/// dibuat.
class JadwalPage extends ConsumerWidget {
  const JadwalPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jadwalAktif = ref.watch(jadwalAktifProvider);
    final hariIni = hariIniDiZona(
      ref.watch(waktuSekarangProvider)(),
      ref.watch(zonaPerangkatProvider),
    );
    final appBar = appBarBilaPerlu(context, Teks.judulJadwalPengingat);
    final hariKeHaid = ref.watch(keadaanHaidProvider)?.hariKe;
    final perluPilihHari = ref.watch(jadwalPerluPilihHariProvider) != null;
    final hariHaid = ref.watch(hariHaidMendatangProvider).value;

    return Scaffold(
      appBar: appBar,
      body: SafeArea(
        child: jadwalAktif.when(
          data: (daftar) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
            // Elemen muncul berurutan sekali saat halaman dibuka.
            children: masukBerurutan([
              // Saat dibuka di atas halaman lain, judul sudah ada di AppBar.
              if (appBar == null) ...[
                const JudulHalaman(
                  judul: Teks.judulJadwalPengingat,
                  keterangan: Teks.jadwalSubjudul,
                  kanan: IkonJamBeker(),
                ),
                const SizedBox(height: 16),
              ],
              // Keterangan saat haid di bawah judul.
              if (hariKeHaid != null) ...[
                KotakInfo(
                  ikon: IkonSiputri.tetes,
                  teks: Teks.keteranganJadwalHaid(hariKeHaid),
                ),
                const SizedBox(height: 16),
              ],
              if (daftar.isEmpty)
                _KeadaanKosong(onTambah: () => bukaFormulirJadwal(context))
              else ...[
                const KartuPilihHari(),
                if (!perluPilihHari) ...[
                  _KartuPengaturan(jadwal: daftar.single),
                  const SizedBox(height: 16),
                ],
                if (hariHaid != null)
                  _TigaHariKeDepan(
                    daftar: daftar,
                    hariIni: hariIni,
                    hariHaid: hariHaid,
                  ),
              ],
            ]),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const _PesanTengah(teks: Teks.gagalMemuat),
        ),
      ),
    );
  }
}

/// Membuka formulir jadwal lalu menampilkan pesan hasilnya. Juga dipakai
/// tombol "Atur jadwal" di Beranda untuk pengguna tanpa jadwal.
Future<void> bukaFormulirJadwal(
  BuildContext context, {
  JadwalData? jadwal,
}) async {
  final pesan = await Navigator.of(context).push<String>(
    MaterialPageRoute(builder: (_) => FormJadwalPage(jadwal: jadwal)),
  );
  if (pesan != null && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }
}

const _garisPemisah = BorderSide(color: WarnaSiputri.blush, width: 1.5);

class _KeadaanKosong extends StatelessWidget {
  const _KeadaanKosong({required this.onTambah});

  final VoidCallback onTambah;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Mengapung(child: Maskot(lebar: 72)),
            const SizedBox(height: 16),
            Text(
              Teks.belumAdaPengingat,
              style: tema.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              Teks.ajakanTambah,
              style: tema.textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onTambah,
                icon: IkonGaris(IkonSiputri.tambah, warna: WarnaSiputri.putih),
                label: const Text(Teks.tambahPengingat),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu putih berisi hari minum, jam pengingat, dan keterangan tunda
/// otomatis untuk satu jadwal aktif.
class _KartuPengaturan extends StatelessWidget {
  const _KartuPengaturan({required this.jadwal});

  final JadwalData jadwal;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HariMinum(jadwal: jadwal),
            _BarisJam(jadwal: jadwal),
            const _BarisTunda(),
          ],
        ),
      ),
    );
  }
}

/// "Hari minum TTD" dengan tujuh pilihan, pilih satu. Mengetuk hari hanya
/// memilih (belum tersimpan); jadwal baru baru dibuat saat tombol "Simpan
/// hari minum" ditekan, mulai hari ini dengan jam yang sama.
/// Sebelumnya setiap ketukan langsung membuat jadwal baru, sehingga
/// mengetuk-ngetuk chip menumpuk jadwal yang dihapus lunak di server.
class _HariMinum extends ConsumerStatefulWidget {
  const _HariMinum({required this.jadwal});

  final JadwalData jadwal;

  @override
  ConsumerState<_HariMinum> createState() => _HariMinumState();
}

class _HariMinumState extends ConsumerState<_HariMinum> {
  /// Hari yang dipilih tetapi belum disimpan, atau null.
  int? _pilihan;
  bool _menyimpan = false;

  @override
  void didUpdateWidget(_HariMinum lama) {
    super.didUpdateWidget(lama);
    // Jadwal sudah berganti (tersimpan, atau dari HP lain): pilihan lama
    // tidak berlaku lagi.
    if (lama.jadwal.id != widget.jadwal.id) _pilihan = null;
  }

  bool get _adaPerubahan =>
      _pilihan != null && _pilihan != widget.jadwal.hariMinggu;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(0, 14, 0, 16),
      decoration: const BoxDecoration(border: Border(bottom: _garisPemisah)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: const Text(
              Teks.hariMinum,
              style: TextStyle(
                fontFamily: HurufSiputri.isi,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: WarnaSiputri.tinta,
              ),
            ),
          ),
          const SizedBox(height: 8),
          PilihHariMinum(
            terpilih: _pilihan ?? widget.jadwal.hariMinggu,
            onPilih: _menyimpan ? null : (h) => setState(() => _pilihan = h),
          ),
          const SizedBox(height: 8),
          const Text(
            Teks.hariMinumKeterangan,
            style: TextStyle(
              fontFamily: HurufSiputri.isi,
              fontSize: 15,
              color: WarnaSiputri.tinta2,
            ),
          ),
          // Pesan "belum tersimpan" muncul dan hilang dengan halus.
          AnimatedSize(
            duration: durasiGerak(context, Gerak.sedang),
            curve: Gerak.kurvaPindah,
            alignment: Alignment.topLeft,
            child: _adaPerubahan
                ? const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      Teks.hariMinumBelumDisimpan,
                      style: TextStyle(
                        fontFamily: HurufSiputri.isi,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: WarnaSiputri.tinta,
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 12),
          // Nonaktif bila hari terpilih sama dengan jadwal aktif.
          EfekTekan(
            child: FilledButton(
              key: const Key('simpan-hari-minum'),
              onPressed: _adaPerubahan && !_menyimpan ? _simpan : null,
              child: const Text(Teks.simpanHariMinum),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _simpan() async {
    final hari = _pilihan;
    if (hari == null || hari == widget.jadwal.hariMinggu) return;
    setState(() => _menyimpan = true);
    final pesan = ScaffoldMessenger.of(context);
    final repo = ref.read(jadwalRepositoryProvider);
    try {
      if (!await bolehUbahJadwal(context, ref, [widget.jadwal])) {
        // Batal: pilihan hari tetap, belum tersimpan.
        if (mounted) setState(() => _menyimpan = false);
        return;
      }
      await repo.ubahJadwal(
        jadwalId: widget.jadwal.id,
        jamBaru: widget.jadwal.jam,
        hariBaru: hari,
      );
      pesan.showSnackBar(const SnackBar(content: Text(Teks.hariMinumDiubah)));
      if (mounted) setState(() => _pilihan = null);
    } catch (_) {
      pesan.showSnackBar(const SnackBar(content: Text(Teks.gagalMenyimpan)));
    }
    if (mounted) setState(() => _menyimpan = false);
  }
}

/// Satu baris "Jam minum 07:00 >" untuk satu jadwal. Ketuk untuk mengubah
/// jam; tombol tempat sampah untuk menghapus.
class _BarisJam extends ConsumerWidget {
  const _BarisJam({required this.jadwal});

  final JadwalData jadwal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      key: ValueKey('jadwal-${jadwal.id}'),
      decoration: const BoxDecoration(border: Border(bottom: _garisPemisah)),
      constraints: const BoxConstraints(minHeight: 60),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              label: Teks.labelPengingat(jadwal.jam),
              hint: Teks.ubahJam,
              button: true,
              excludeSemantics: true,
              child: InkWell(
                onTap: () => bukaFormulirJadwal(context, jadwal: jadwal),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          Teks.jamMinum,
                          style: TextStyle(
                            fontFamily: HurufSiputri.isi,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: WarnaSiputri.tinta,
                          ),
                        ),
                      ),
                      Text(
                        jadwal.jam,
                        style: const TextStyle(
                          fontFamily: HurufSiputri.judul,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.26,
                          color: WarnaSiputri.berry,
                        ),
                      ),
                      const SizedBox(width: 4),
                      IkonGaris(
                        IkonSiputri.chevronKanan,
                        warna: WarnaSiputri.berry,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: Teks.hapus,
            icon: IkonGaris(IkonSiputri.hapus, warna: WarnaSiputri.tinta2),
            onPressed: () => _hapus(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _hapus(BuildContext context, WidgetRef ref) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(Teks.judulHapus(jadwal.jam)),
        content: const Text(Teks.isiHapus),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(Teks.batal),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(Teks.hapus),
          ),
        ],
      ),
    );
    if (setuju != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(jadwalRepositoryProvider).hapusJadwal(jadwal.id);
      messenger.showSnackBar(
        const SnackBar(content: Text(Teks.pengingatDihapus)),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text(Teks.gagalMenyimpan)),
      );
    }
  }
}

/// Keterangan tunda dari notifikasi. Hanya teks, tidak bisa diubah.
class _BarisTunda extends StatelessWidget {
  const _BarisTunda();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 18),
      child: Row(
        children: [
          Expanded(
            child: Text(
              Teks.tundaOtomatis,
              style: TextStyle(
                fontFamily: HurufSiputri.isi,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: WarnaSiputri.tinta,
              ),
            ),
          ),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              Teks.tundaOtomatisIsi,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontFamily: HurufSiputri.isi,
                fontSize: 14,
                color: WarnaSiputri.tinta2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tiga jadwal minum berikutnya mulai hari ini: mingguan pada hari
/// minum, harian saat haid. Haid yang belum ditutup dianggap berlanjut.
class _TigaHariKeDepan extends StatelessWidget {
  const _TigaHariKeDepan({
    required this.daftar,
    required this.hariIni,
    required this.hariHaid,
  });

  final List<JadwalData> daftar;
  final HariHaid hariHaid;

  /// `YYYY-MM-DD` menurut zona HP.
  final String hariIni;

  @override
  Widget build(BuildContext context) {
    final kejadian = daftarKejadianMendatang(
      daftarJadwal: daftar.map(jadwalKeStatus).toList(),
      hariHaid: hariHaid,
      dariTanggal: hariIni,
      jumlah: 3,
    );
    if (kejadian.isEmpty) return const SizedBox.shrink();
    final baris = [
      for (final k in kejadian)
        _BarisHariDepan(
          tanggal: k.tanggal,
          jam: k.jam,
          adalahHariIni: k.tanggal == hariIni,
          harian: k.jenis == JenisKejadian.harian,
        ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: const Text(
              Teks.tigaHariKeDepan,
              style: TextStyle(
                fontFamily: HurufSiputri.isi,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: WarnaSiputri.tinta,
              ),
            ),
          ),
          const SizedBox(height: 2),
          for (var i = 0; i < baris.length; i++)
            DecoratedBox(
              decoration: BoxDecoration(
                border: i == baris.length - 1
                    ? null
                    : const Border(bottom: _garisPemisah),
              ),
              child: baris[i],
            ),
        ],
      ),
    );
  }
}

class _BarisHariDepan extends StatelessWidget {
  const _BarisHariDepan({
    required this.tanggal,
    required this.jam,
    required this.adalahHariIni,
    required this.harian,
  });

  final String tanggal;
  final String jam;
  final bool adalahHariIni;

  /// Kejadian harian saat haid, selain itu mingguan.
  final bool harian;

  @override
  Widget build(BuildContext context) {
    final label = adalahHariIni
        ? Teks.hariIni
        : (harian ? Teks.jenisHarian : Teks.jenisMingguan);
    return Semantics(
      label: '${Teks.tanggalDenganHari(tanggal)}, $jam, $label',
      container: true,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            Expanded(
              child: Text(
                Teks.tanggalDenganHari(tanggal),
                style: const TextStyle(
                  fontFamily: HurufSiputri.isi,
                  fontSize: 15,
                  color: WarnaSiputri.tinta,
                ),
              ),
            ),
            Text(
              jam,
              style: const TextStyle(
                fontFamily: HurufSiputri.isi,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: WarnaSiputri.tinta,
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: adalahHariIni ? null : WarnaSiputri.blush,
                borderRadius: BorderRadius.circular(999),
                border: adalahHariIni
                    ? Border.all(color: WarnaSiputri.berry, width: 1.5)
                    : null,
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: HurufSiputri.isi,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: adalahHariIni
                      ? WarnaSiputri.berry
                      : WarnaSiputri.tinta2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PesanTengah extends StatelessWidget {
  const _PesanTengah({required this.teks});

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          teks,
          style: Theme.of(context).textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
