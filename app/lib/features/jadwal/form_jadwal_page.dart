import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format_waktu.dart';
import '../../core/teks.dart';
import '../../data/local/data_provider.dart';
import '../../data/local/database.dart';
import '../../data/local/kesalahan_data.dart';
import 'peringatan_ubah_jadwal.dart';
import 'pilih_hari_minum.dart';

/// Pemilih jam minum 24 jam. Dipakai formulir dan kartu pilih hari.
Future<TimeOfDay?> pilihJamMinum(BuildContext context, TimeOfDay awal) {
  return showTimePicker(
    context: context,
    initialTime: awal,
    helpText: Teks.pemilihJamJudul,
    cancelText: Teks.batal,
    confirmText: Teks.ok,
    hourLabelText: Teks.pemilihJamJam,
    minuteLabelText: Teks.pemilihJamMenit,
    errorInvalidText: Teks.pemilihJamTidakValid,
    // Jam ditampilkan 24 jam (07:00, 19:00) agar tidak tertukar pagi dan malam.
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    ),
  );
}

/// Formulir untuk menambah pengingat baru dengan hari dan jam minum, atau
/// mengubah hari dan jam bila [jadwal] diisi (jadwal lama ditutup,
/// jadwal baru mulai hari ini). Setelah berhasil, halaman ditutup dan
/// mengembalikan pesan untuk ditampilkan oleh halaman sebelumnya.
class FormJadwalPage extends ConsumerStatefulWidget {
  const FormJadwalPage({super.key, this.jadwal});

  final JadwalData? jadwal;

  bool get modeUbah => jadwal != null;

  @override
  ConsumerState<FormJadwalPage> createState() => _FormJadwalPageState();
}

class _FormJadwalPageState extends ConsumerState<FormJadwalPage> {
  late TimeOfDay _jam;

  /// Hari minum. Jadwal baru tidak punya pilihan bawaan: pengguna memilih.
  int? _hari;
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    final jadwal = widget.jadwal;
    if (jadwal == null) {
      _jam = const TimeOfDay(hour: 7, minute: 0);
    } else {
      final lama = teksKeJam(jadwal.jam);
      _jam = TimeOfDay(hour: lama.inHours, minute: lama.inMinutes % 60);
      _hari = jadwal.hariMinggu;
    }
  }

  String get _jamTeks => jamKeTeks(_jam.hour, _jam.minute);

  @override
  Widget build(BuildContext context) {
    final temaTeks = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.modeUbah ? Teks.judulUbahJam : Teks.judulTambahJadwal,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(Teks.hariMinum, style: temaTeks.bodyLarge),
          const SizedBox(height: 8),
          PilihHariMinum(
            terpilih: _hari,
            onPilih: _menyimpan ? null : (h) => setState(() => _hari = h),
          ),
          const SizedBox(height: 8),
          Text(Teks.hariMinumKeterangan, style: temaTeks.bodyMedium),
          const SizedBox(height: 24),
          Text(Teks.jamMinum, style: temaTeks.bodyLarge),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  _jamTeks,
                  key: const Key('jam-terpilih'),
                  style: temaTeks.headlineMedium,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _menyimpan ? null : _pilihJam,
            icon: const Icon(Icons.schedule),
            label: const Text(Teks.pilihJam),
          ),
          const SizedBox(height: 24),
          Text(
            widget.modeUbah ? Teks.keteranganUbahJam : Teks.keteranganTambah,
            style: temaTeks.bodyLarge,
          ),
          const SizedBox(height: 24),
          if (_hari == null) ...[
            Text(
              Teks.pilihHariDulu,
              key: const Key('pilih-hari-dulu'),
              style: temaTeks.bodyLarge,
            ),
            const SizedBox(height: 8),
          ],
          FilledButton(
            onPressed: _menyimpan || _hari == null ? null : _simpan,
            child: const Text(Teks.simpan),
          ),
        ],
      ),
    );
  }

  Future<void> _pilihJam() async {
    final hasil = await pilihJamMinum(context, _jam);
    if (hasil != null) setState(() => _jam = hasil);
  }

  Future<void> _simpan() async {
    setState(() => _menyimpan = true);
    final repo = ref.read(jadwalRepositoryProvider);
    final jadwal = widget.jadwal;
    try {
      if (jadwal == null) {
        await repo.buatJadwal(jam: _jamTeks, hariMinggu: _hari);
      } else {
        final berubah = jadwal.jam != _jamTeks || jadwal.hariMinggu != _hari;
        if (!await bolehUbahJadwal(context, ref, [if (berubah) jadwal])) {
          if (mounted) setState(() => _menyimpan = false);
          return;
        }
        await repo.ubahJadwal(
          jadwalId: jadwal.id,
          jamBaru: _jamTeks,
          hariBaru: _hari,
        );
      }
      if (!mounted) return;
      Navigator.of(context)
          .pop(widget.modeUbah ? Teks.jamDiubah : Teks.pengingatDisimpan);
    } on JamSudahAda catch (e) {
      _tampilkanPesan(Teks.jamSudahAda(e.jam));
    } catch (_) {
      _tampilkanPesan(Teks.gagalMenyimpan);
    }
  }

  void _tampilkanPesan(String pesan) {
    if (!mounted) return;
    setState(() => _menyimpan = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }
}
