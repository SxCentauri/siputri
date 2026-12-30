import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format_waktu.dart';
import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import '../../data/local/data_provider.dart';
import '../../data/local/database.dart';
import 'form_jadwal_page.dart' show pilihJamMinum;
import 'jadwal_provider.dart';
import 'peringatan_ubah_jadwal.dart';
import 'pilih_hari_minum.dart';

/// Kartu kecil untuk pengguna lama: jadwalnya belum punya hari
/// minum, atau ada lebih dari satu jadwal aktif. Pengguna memilih satu hari
/// dan jam; satu jadwal dipertahankan, yang lain dihentikan mulai hari ini
/// lewat mekanisme yang sama dengan mengubah jam, jadi riwayat tetap.
/// Tidak tampil bila tidak perlu.
class KartuPilihHari extends ConsumerWidget {
  const KartuPilihHari({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daftar = ref.watch(jadwalPerluPilihHariProvider);
    if (daftar == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      // Kunci dari isi daftar: pilihan diatur ulang bila jadwal berubah.
      child: _IsiKartu(
        key: ValueKey(daftar.map((j) => j.id).join(',')),
        daftar: daftar,
      ),
    );
  }
}

class _IsiKartu extends ConsumerStatefulWidget {
  const _IsiKartu({super.key, required this.daftar});

  /// Jadwal aktif, urut jam. Yang pertama dipertahankan.
  final List<JadwalData> daftar;

  @override
  ConsumerState<_IsiKartu> createState() => _IsiKartuState();
}

class _IsiKartuState extends ConsumerState<_IsiKartu> {
  late String _jam = widget.daftar.first.jam;
  late int? _hari = widget.daftar.first.hariMinggu;
  bool _menyimpan = false;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      key: const Key('kartu-pilih-hari'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                Teks.judulPilihHariMinum,
                style: tema.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 6),
            Text(Teks.isiPilihHariMinum, style: tema.textTheme.bodyLarge),
            if (widget.daftar.length > 1) ...[
              const SizedBox(height: 6),
              Text(
                Teks.isiPilihHariBanyakJadwal,
                style: tema.textTheme.bodyLarge,
              ),
            ],
            const SizedBox(height: 12),
            PilihHariMinum(
              terpilih: _hari,
              onPilih: _menyimpan ? null : (h) => setState(() => _hari = h),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${Teks.jamMinum} $_jam',
                    style: tema.textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: _menyimpan ? null : _ubahJam,
                  icon: IkonGaris(IkonSiputri.jam, warna: WarnaSiputri.berry),
                  label: const Text(Teks.pilihJam),
                ),
              ],
            ),
            const SizedBox(height: 8),
            EfekTekan(
              child: FilledButton(
                onPressed: _hari == null || _menyimpan ? null : _simpan,
                child: const Text(Teks.simpan),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _ubahJam() async {
    final lama = teksKeJam(_jam);
    final hasil = await pilihJamMinum(
      context,
      TimeOfDay(hour: lama.inHours, minute: lama.inMinutes % 60),
    );
    if (hasil == null) return;
    setState(() => _jam = jamKeTeks(hasil.hour, hasil.minute));
  }

  Future<void> _simpan() async {
    final hari = _hari;
    if (hari == null) return;
    setState(() => _menyimpan = true);
    final pesan = ScaffoldMessenger.of(context);
    final repo = ref.read(jadwalRepositoryProvider);
    final utama = widget.daftar.first;
    try {
      final boleh = await bolehUbahJadwal(context, ref, [
        if (utama.jam != _jam || utama.hariMinggu != hari) utama,
        ...widget.daftar.skip(1), // dihentikan
      ]);
      if (!boleh) {
        if (mounted) setState(() => _menyimpan = false);
        return;
      }
      await repo.aturJadwalTunggal(
        jadwalId: utama.id,
        jam: _jam,
        hariMinggu: hari,
      );
      pesan.showSnackBar(const SnackBar(content: Text(Teks.jamDiubah)));
    } catch (_) {
      pesan.showSnackBar(const SnackBar(content: Text(Teks.gagalMenyimpan)));
      if (mounted) setState(() => _menyimpan = false);
    }
  }
}
