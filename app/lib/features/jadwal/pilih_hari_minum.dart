import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';

/// Tujuh pilihan hari minum TTD, pilih satu. Dipakai halaman
/// Jadwal, formulir jadwal, dan kartu pilih hari di Beranda.
///
/// Hari terpilih tidak hanya dibedakan warna: ada tanda centang, huruf
/// tebal, dan pembaca layar membacakan "terpilih". Setiap pilihan minimal
/// 48 x 48 dp; bila tidak muat satu baris, pilihan turun ke baris berikutnya.
class PilihHariMinum extends StatelessWidget {
  const PilihHariMinum({
    super.key,
    required this.terpilih,
    required this.onPilih,
  });

  /// 1 (Senin) sampai 7 (Minggu), atau null bila belum dipilih.
  final int? terpilih;

  /// Null membuat pilihan tidak bisa diketuk (mis. saat menyimpan).
  final ValueChanged<int>? onPilih;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var hari = 1; hari <= 7; hari++)
          _ChipHari(
            hari: hari,
            terpilih: hari == terpilih,
            onTap: onPilih == null ? null : () => onPilih!(hari),
          ),
      ],
    );
  }
}

class _ChipHari extends StatelessWidget {
  const _ChipHari({
    required this.hari,
    required this.terpilih,
    required this.onTap,
  });

  final int hari;
  final bool terpilih;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final warnaTeks = terpilih ? WarnaSiputri.putih : WarnaSiputri.tinta;
    final durasi = durasiGerak(context, Gerak.cepat);
    final bentuk = BorderRadius.circular(14);
    return Semantics(
      label: Teks.labelChipHari(Teks.namaHariPanjang[hari - 1]),
      selected: terpilih,
      button: true,
      inMutuallyExclusiveGroup: true,
      excludeSemantics: true,
      // Pilihan berganti halus: warna dan garis berpindah, centang muncul
      // dengan pantulan kecil. Ripple dan efek tekan tetap.
      child: EfekTekan(
        child: AnimatedContainer(
          duration: durasi,
          curve: Gerak.kurvaPindah,
          decoration: BoxDecoration(
            color: terpilih ? WarnaSiputri.berry : WarnaSiputri.putih,
            borderRadius: bentuk,
            border: Border.all(
              color: terpilih ? WarnaSiputri.berry : WarnaSiputri.garisIsian,
              width: 1.5,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: ValueKey('chip-hari-$hari'),
              onTap: onTap,
              borderRadius: bentuk,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: AnimatedSize(
                    duration: durasi,
                    curve: Gerak.kurvaPindah,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (terpilih) ...[
                          MunculPop(
                            durasi: Gerak.sedang,
                            child: IkonGaris(
                              IkonSiputri.centang,
                              ukuran: 14,
                              tebal: 2.6,
                              warna: warnaTeks,
                            ),
                          ),
                          const SizedBox(width: 2),
                        ],
                        AnimatedDefaultTextStyle(
                          duration: durasi,
                          style: TextStyle(
                            fontFamily: HurufSiputri.isi,
                            fontSize: 14,
                            fontWeight: terpilih
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: warnaTeks,
                          ),
                          child: Text(Teks.namaHariSingkat[hari - 1]),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
