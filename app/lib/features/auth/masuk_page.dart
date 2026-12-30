import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ilustrasi.dart';
import '../../core/komponen.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import '../../data/remote/kesalahan_api.dart';
import 'daftar_page.dart';
import 'hapus_data_dialog.dart';
import 'kolom_berlabel.dart';
import 'kolom_kata_sandi.dart';
import 'kolom_nomor_hp.dart';
import 'kotak_pesan.dart';
import 'pesan_kesalahan.dart';
import 'sesi_provider.dart';
import 'validasi_isian.dart';

/// Layar masuk. Dibuka dari layar Mulai, atau langsung
/// tampil saat sesi berakhir. Pengingat tetap berbunyi selama layar ini
/// tampil.
class MasukPage extends ConsumerStatefulWidget {
  const MasukPage({super.key});

  @override
  ConsumerState<MasukPage> createState() => _MasukPageState();
}

class _MasukPageState extends ConsumerState<MasukPage> {
  final _kunciForm = GlobalKey<FormState>();
  final _nomorHp = TextEditingController();
  final _kataSandi = TextEditingController();
  bool _memproses = false;
  KesalahanApi? _galat;
  Object? _galatLain;

  @override
  void dispose() {
    _nomorHp.dispose();
    _kataSandi.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    if (_memproses || !_kunciForm.currentState!.validate()) return;
    setState(() {
      _memproses = true;
      _galat = null;
      _galatLain = null;
    });
    try {
      await ref
          .read(sesiProvider.notifier)
          .masuk(_nomorHp.text, _kataSandi.text);
      // Berhasil: main.dart mengganti layar ini dengan Beranda.
    } on KesalahanApi catch (e) {
      if (mounted) setState(() => _galat = e);
    } catch (e) {
      if (mounted) setState(() => _galatLain = e);
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  Future<void> _hapusData() async {
    final dihapus = await tanyaLaluHapusDataLokal(context, ref);
    if (!dihapus || !mounted) return;
    setState(() => _galat = null);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text(Teks.dataHpDihapus)));
  }

  @override
  Widget build(BuildContext context) {
    final sesiBerakhir = ref.watch(sesiBerakhirProvider);
    final galat = _galat ?? _galatLain;

    return LatarAuth(
      child: Form(
        key: _kunciForm,
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
            children: [
              const LogoDenganNama(
                lebarLogo: 22,
                ukuranHuruf: 22,
                ikonPemilik: true,
              ),
              const KepalaAuth(
                judul: Teks.masukJudul,
                keterangan: Teks.masukSubjudul,
              ),
              const SizedBox(height: 20),
              ToggleSegmen(
                pilihan: const [Teks.tombolMasuk, Teks.tombolDaftar],
                tagHero: tagPilAuth,
                terpilih: 0,
                saatDipilih: (i) {
                  if (i == 1 && !_memproses) {
                    gantiLayarAuth(context, const DaftarPage());
                  }
                },
              ),
              const SizedBox(height: 20),
              if (sesiBerakhir && galat == null) ...[
                const KotakPesan(
                  pesan: Teks.galatSesiBerakhir,
                  ikon: Icons.lock_clock,
                ),
                const SizedBox(height: 16),
              ],
              if (galat != null) ...[
                KotakPesan(
                  pesan: pesanKesalahan(galat),
                  tindakan: _galat?.jenis == JenisKesalahan.akunLain
                      ? OutlinedButton.icon(
                          onPressed: _hapusData,
                          icon: const Icon(Icons.delete_outline),
                          label: const Text(Teks.hapusDataHp),
                        )
                      : null,
                ),
                const SizedBox(height: 16),
              ],
              KolomNomorHp(controller: _nomorHp),
              const SizedBox(height: 16),
              KolomKataSandi(
                controller: _kataSandi,
                validator: periksaKataSandiMasuk,
                onSubmitted: _masuk,
              ),
              const SizedBox(height: 24),
              EfekTekan(
                child: FilledButton(
                  onPressed: _memproses ? null : _masuk,
                  child: _memproses
                      ? const SizedBox.square(
                          dimension: 24,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        )
                      : const Text(Teks.tombolMasuk),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                Teks.lupaKataSandi,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: HurufSiputri.isi,
                  fontSize: 15,
                  color: WarnaSiputri.tinta2,
                ),
              ),
              const SizedBox(height: 40),
              const GelembungMaskot(),
            ],
          ),
        ),
      ),
    );
  }
}
