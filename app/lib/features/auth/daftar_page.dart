import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/ilustrasi.dart';
import '../../core/komponen.dart';
import '../../core/nomor_hp.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import '../../data/remote/kesalahan_api.dart';
import '../../data/remote/model_auth.dart';
import '../haid/kartu_kalender_haid.dart';
import 'hapus_data_dialog.dart';
import 'kolom_berlabel.dart';
import 'kolom_kata_sandi.dart';
import 'kolom_nomor_hp.dart';
import 'masuk_page.dart';
import 'kotak_pesan.dart';
import 'persetujuan_page.dart';
import 'pesan_kesalahan.dart';
import 'sesi_provider.dart';
import 'validasi_isian.dart';

/// Layar daftar akun baru. Persetujuan wajib dicentang secara sadar:
/// kotak tidak tercentang sejak awal dan tombol Daftar menolak tanpa centang.
class DaftarPage extends ConsumerStatefulWidget {
  const DaftarPage({super.key});

  @override
  ConsumerState<DaftarPage> createState() => _DaftarPageState();
}

class _DaftarPageState extends ConsumerState<DaftarPage> {
  final _kunciForm = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _nomorHp = TextEditingController();
  final _kataSandi = TextEditingController();
  final _gulir = ScrollController();
  bool _setuju = false;

  /// Jawaban "Sudah pernah haid?". Boleh tidak dijawab (ditanya lagi di
  /// Beranda).
  bool? _pernahHaid;
  bool _tampilkanWajibSetuju = false;
  bool _memproses = false;
  KesalahanApi? _galat;
  Object? _galatLain;

  @override
  void dispose() {
    _nama.dispose();
    _nomorHp.dispose();
    _kataSandi.dispose();
    _gulir.dispose();
    super.dispose();
  }

  /// Pesan salah isian dan galat server ada di bagian atas formulir, jadi
  /// formulir digulir ke atas agar pesannya terlihat.
  void _gulirKeAtas() {
    if (!_gulir.hasClients) return;
    if (gerakDimatikan(context)) {
      _gulir.jumpTo(0);
    } else {
      _gulir.animateTo(0, duration: Gerak.sedang, curve: Gerak.kurvaPindah);
    }
  }

  Future<void> _daftar() async {
    if (_memproses) return;
    final isianSah = _kunciForm.currentState!.validate();
    setState(() => _tampilkanWajibSetuju = !_setuju);
    if (!isianSah) _gulirKeAtas();
    if (!isianSah || !_setuju) return;

    setState(() {
      _memproses = true;
      _galat = null;
      _galatLain = null;
    });
    try {
      await ref
          .read(sesiProvider.notifier)
          .daftar(
            IsianDaftar(
              nama: _nama.text.trim(),
              // Validator sudah memastikan nomor sah, jadi tidak null.
              nomorHp: normalkanNomorHp(_nomorHp.text)!,
              kataSandi: _kataSandi.text,
              versiPersetujuan: versiPersetujuan,
            ),
            pernahHaid: _pernahHaid,
          );
      // Berhasil: main.dart kembali ke layar pertama, yaitu
      // panduan penggunaan lalu Beranda.
    } on KesalahanApi catch (e) {
      if (mounted) setState(() => _galat = e);
      _gulirKeAtas();
    } catch (e) {
      if (mounted) setState(() => _galatLain = e);
      _gulirKeAtas();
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
    final temaTeks = Theme.of(context).textTheme;
    final skema = Theme.of(context).colorScheme;
    final galat = _galat ?? _galatLain;

    return LatarAuth(
      child: Form(
        key: _kunciForm,
        child: AutofillGroup(
          child: ListView(
            controller: _gulir,
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
            children: [
              const LogoDenganNama(
                lebarLogo: 22,
                ukuranHuruf: 22,
                ikonPemilik: true,
              ),
              const KepalaAuth(
                judul: Teks.daftarJudul,
                keterangan: Teks.daftarSubjudul,
              ),
              const SizedBox(height: 20),
              ToggleSegmen(
                pilihan: const [Teks.tombolMasuk, Teks.tombolDaftar],
                tagHero: tagPilAuth,
                terpilih: 1,
                saatDipilih: (i) {
                  if (i == 0 && !_memproses) {
                    gantiLayarAuth(context, const MasukPage());
                  }
                },
              ),
              const SizedBox(height: 20),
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
              KolomBerlabel(
                label: Teks.labelNama,
                ikon: IkonSiputri.profil,
                kolom: (dekorasi) => TextFormField(
                  controller: _nama,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  textInputAction: TextInputAction.next,
                  validator: periksaNama,
                  decoration: dekorasi,
                ),
              ),
              const SizedBox(height: 16),
              KolomNomorHp(controller: _nomorHp),
              const SizedBox(height: 16),
              KolomKataSandi(
                controller: _kataSandi,
                validator: periksaKataSandiBaru,
                petunjuk: Teks.petunjukKataSandi,
                baru: true,
              ),
              const SizedBox(height: 20),
              // Pertanyaan ini ada di formulir yang sama; tidak ada langkah
              // Data Diri terpisah.
              Semantics(
                header: true,
                child: Text(Teks.sudahPernahHaid, style: temaTeks.titleSmall),
              ),
              const SizedBox(height: 8),
              PilihanPernahHaid(
                nilai: _pernahHaid,
                saatDipilih: _memproses
                    ? (_) {}
                    : (jawaban) => setState(() => _pernahHaid = jawaban),
              ),
              const SizedBox(height: 6),
              Text(
                Teks.keteranganPernahHaid,
                style: temaTeks.bodyMedium?.copyWith(
                  color: WarnaSiputri.tinta2,
                ),
              ),
              const SizedBox(height: 24),
              CheckboxListTile(
                value: _setuju,
                onChanged: (nilai) => setState(() {
                  _setuju = nilai ?? false;
                  if (_setuju) _tampilkanWajibSetuju = false;
                }),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                title: Text(Teks.setujuLabel, style: temaTeks.bodyMedium),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PersetujuanPage(),
                    ),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: WarnaSiputri.berry,
                  ),
                  icon: IkonGaris(IkonSiputri.info, warna: WarnaSiputri.berry),
                  label: const Text(Teks.bacaPersetujuan),
                ),
              ),
              if (_tampilkanWajibSetuju)
                Semantics(
                  liveRegion: true,
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: skema.error),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          Teks.setujuWajib,
                          style: temaTeks.bodyLarge?.copyWith(
                            color: skema.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 24),
              EfekTekan(
                child: FilledButton(
                  onPressed: _memproses ? null : _daftar,
                  child: _memproses
                      ? const SizedBox.square(
                          dimension: 24,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        )
                      : const Text(Teks.tombolDaftar),
                ),
              ),
              const SizedBox(height: 32),
              const GelembungMaskot(),
            ],
          ),
        ),
      ),
    );
  }
}
