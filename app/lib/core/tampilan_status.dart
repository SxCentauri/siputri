import 'package:material_ui/material_ui.dart';

import 'ikon_siputri.dart';
import 'status_kejadian.dart';
import 'teks.dart';
import 'tema.dart';
import 'vektor.dart';

/// Cara satu status ditampilkan: ikon, tulisan, dan warna pil status. Status
/// selalu tampil dengan ikon dan tulisan, tidak dengan warna saja.
class TampilanStatus {
  const TampilanStatus({
    required this.ikon,
    required this.tulisan,
    required this.warna,
    required this.latar,
    this.tepi,
    this.tebalTepi = 0,
  });

  final List<Bentuk> ikon;
  final String tulisan;

  /// Warna ikon dan tulisan.
  final Color warna;
  final Color latar;
  final Color? tepi;
  final double tebalTepi;
}

/// Tampilan [status] sesuai panduan gaya:
/// Sudah minum = centang hijau, Terlewat = jam kuning tua,
/// Belum (masih ditunggu) = bulatan berry bertitik, Dilewati = strip.
TampilanStatus tampilanStatus(StatusKejadian status) {
  return switch (status) {
    StatusKejadian.diminum => TampilanStatus(
      ikon: IkonSiputri.centang,
      tulisan: Teks.statusDiminum,
      warna: WarnaSiputri.diminum,
      latar: WarnaSiputri.diminumMuda,
    ),
    StatusKejadian.terlewat => TampilanStatus(
      ikon: IkonSiputri.jam,
      tulisan: Teks.statusTerlewat,
      warna: WarnaSiputri.terlewat,
      latar: WarnaSiputri.terlewatMuda,
      tepi: WarnaSiputri.terlewatGaris,
      tebalTepi: 1.5,
    ),
    StatusKejadian.belum => TampilanStatus(
      ikon: IkonSiputri.hariIni,
      tulisan: Teks.statusBelum,
      warna: WarnaSiputri.berry,
      latar: WarnaSiputri.putih,
      tepi: WarnaSiputri.berry,
      tebalTepi: 2,
    ),
    StatusKejadian.dilewati => TampilanStatus(
      ikon: IkonSiputri.strip,
      tulisan: Teks.statusDilewati,
      warna: WarnaSiputri.tinta2,
      latar: WarnaSiputri.blush,
    ),
  };
}
