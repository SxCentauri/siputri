import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../panduan/gerbang_panduan.dart';
import 'masuk_page.dart';
import 'mulai_page.dart';
import 'sesi_provider.dart';

/// Layar pertama aplikasi: kerangka dengan navigasi bawah bila sudah masuk,
/// didahului panduan penggunaan sekali per akun.
/// Bila belum, layar Mulai yang mengarah ke Masuk atau
/// Daftar; bila sesi baru saja berakhir, langsung layar Masuk agar pesannya
/// terlihat (masuk wajib di awal). Pengingat tetap berjalan di kedua keadaan
/// karena penjadwalannya diatur main.dart, bukan halaman ini.
class GerbangSesi extends ConsumerWidget {
  const GerbangSesi({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesi = ref.watch(sesiProvider);
    return switch (sesi) {
      AsyncData(value: final pengguna) when pengguna != null => GerbangPanduan(
        key: ValueKey(pengguna.id),
        penggunaId: pengguna.id,
      ),
      AsyncLoading() => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      // Belum masuk, atau sesi tersimpan tidak bisa dibaca.
      _ when ref.watch(sesiBerakhirProvider) => const MasukPage(),
      _ => const MulaiPage(),
    };
  }
}
