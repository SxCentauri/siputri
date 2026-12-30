import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ilustrasi.dart';

// Animasi Edukasi dan kuis. Semua gerak berasal dari berkas pusat
// `core/gerak.dart`; berkas ini hanya meneruskannya ke layar Edukasi.

export '../../core/gerak.dart' show EfekTekan, MasukBertahap;

/// True bila pengguna meminta gerak dikurangi (Hapus animasi di Android).
bool kurangiGerak(BuildContext context) => gerakDimatikan(context);

/// Rute layar Edukasi. Transisinya mengikuti tema ([TransisiHalamanGerak]),
/// sama dengan layar penuh lain, dan diam bila gerak dimatikan.
Route<T> ruteEdukasi<T>(BuildContext context, Widget halaman) {
  return MaterialPageRoute<T>(builder: (_) => halaman);
}

/// Maskot yang mengapung naik-turun sangat halus enam kali lalu diam, diam bila
/// gerak dimatikan.
class MaskotMengapung extends StatelessWidget {
  const MaskotMengapung({super.key, this.lebar = 56});

  final double lebar;

  @override
  Widget build(BuildContext context) => Mengapung(child: Maskot(lebar: lebar));
}
