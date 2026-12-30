import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import 'kolom_berlabel.dart';

/// Kolom kata sandi dengan tombol tampilkan atau sembunyikan.
class KolomKataSandi extends StatefulWidget {
  const KolomKataSandi({
    super.key,
    required this.controller,
    required this.validator,
    this.petunjuk,
    this.baru = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String? Function(String?) validator;
  final String? petunjuk;

  /// True di layar daftar, agar pengelola sandi menawarkan sandi baru.
  final bool baru;
  final VoidCallback? onSubmitted;

  @override
  State<KolomKataSandi> createState() => _KolomKataSandiState();
}

class _KolomKataSandiState extends State<KolomKataSandi> {
  bool _tersembunyi = true;

  @override
  Widget build(BuildContext context) {
    return KolomBerlabel(
      label: Teks.labelKataSandi,
      ikon: IkonSiputri.sandi,
      kolom: (dekorasi) => TextFormField(
        controller: widget.controller,
        obscureText: _tersembunyi,
        enableSuggestions: false,
        autocorrect: false,
        autofillHints: [
          widget.baru ? AutofillHints.newPassword : AutofillHints.password,
        ],
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => widget.onSubmitted?.call(),
        validator: widget.validator,
        decoration: dekorasi.copyWith(
          helperText: widget.petunjuk,
          suffixIcon: IconButton(
            tooltip: _tersembunyi
                ? Teks.tampilkanKataSandi
                : Teks.sembunyikanKataSandi,
            // Garis miring hanya untuk keadaan "sembunyikan", agar bentuk
            // ikon ikut menunjukkan keadaan, bukan hanya tooltip.
            icon: Stack(
              alignment: Alignment.center,
              children: [
                IkonGaris(IkonSiputri.mata, warna: WarnaSiputri.ikonKolom),
                // Garis miring muncul dan hilang dengan skala halus.
                AnimatedScale(
                  scale: _tersembunyi ? 0 : 1,
                  duration: durasiGerak(context, Gerak.cepat),
                  curve: Gerak.kurvaMasuk,
                  child: IkonGaris(
                    IkonSiputri.garisMiring,
                    warna: WarnaSiputri.ikonKolom,
                  ),
                ),
              ],
            ),
            onPressed: () => setState(() => _tersembunyi = !_tersembunyi),
          ),
        ),
      ),
    );
  }
}
