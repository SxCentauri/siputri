import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/ilustrasi.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import '../../core/vektor.dart';

/// Satu layar panduan: ilustrasi, judul pendek, dan satu atau dua kalimat.
class LayarPanduan {
  const LayarPanduan({
    required this.judul,
    required this.isi,
    required this.gambar,
  });

  final String judul;
  final String isi;
  final Widget gambar;
}

/// Kelima layar panduan. Layar 4 mengikuti jawaban "Sudah pernah
/// haid?" di HP: `true` Sudah, `false` Belum, `null` belum dijawab.
List<LayarPanduan> susunLayarPanduan({required bool? pernahHaid}) => [
  const LayarPanduan(
    judul: Teks.panduanSelamatDatangJudul,
    isi: Teks.panduanSelamatDatangIsi,
    gambar: Mengapung(child: MaskotGembira(lebar: 130)),
  ),
  const LayarPanduan(
    judul: Teks.panduanJadwalJudul,
    isi: Teks.panduanJadwalIsi,
    gambar: _Bulatan(child: IkonJamBeker(ukuran: 96)),
  ),
  const LayarPanduan(
    judul: Teks.panduanCatatJudul,
    isi: Teks.panduanCatatIsi,
    gambar: IlustrasiGelas(lebar: 180),
  ),
  LayarPanduan(
    judul: Teks.panduanHaidJudul,
    isi: switch (pernahHaid) {
      true => Teks.panduanHaidIsiSudah,
      false => Teks.panduanHaidIsiBelum,
      null => Teks.panduanHaidIsiBelumDijawab,
    },
    gambar: _GambarIkon([IkonSiputri.kalender, IkonSiputri.tetes]),
  ),
  LayarPanduan(
    judul: Teks.panduanRekapJudul,
    isi: Teks.panduanRekapIsi,
    gambar: _GambarIkon([IkonSiputri.rekap, IkonSiputri.edukasi]),
  ),
];

/// Bulatan merah muda sebagai latar gambar.
class _Bulatan extends StatelessWidget {
  const _Bulatan({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: 160,
    height: 160,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      color: WarnaSiputri.blush,
      shape: BoxShape.circle,
    ),
    child: child,
  );
}

/// Dua ikon yang sudah dikenal dari aplikasi, berdampingan di bulatan.
class _GambarIkon extends StatelessWidget {
  const _GambarIkon(this.ikon);

  final List<List<Bentuk>> ikon;

  @override
  Widget build(BuildContext context) => _Bulatan(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, gambar) in ikon.indexed) ...[
          if (i > 0) const SizedBox(width: 12),
          IkonGaris(gambar, ukuran: 52, warna: WarnaSiputri.berry),
        ],
      ],
    ),
  );
}
