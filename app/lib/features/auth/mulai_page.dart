import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/ilustrasi.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import 'daftar_page.dart';
import 'masuk_page.dart';

/// Layar Mulai: logo, ilustrasi, dan ajakan Daftar atau
/// Masuk. Tampil saat belum masuk. Pengingat tetap berjalan di sini.
class MulaiPage extends StatelessWidget {
  const MulaiPage({super.key});

  void _buka(BuildContext context, Widget halaman) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => halaman));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, batas) {
          // Ilustrasi mengecil di layar pendek atau huruf besar agar tombol
          // tetap terlihat; bila tetap tidak muat, layar bisa digeser.
          final tinggiGambar = (batas.maxHeight - 470).clamp(170.0, 356.0);
          final lebarGambar = (tinggiGambar * 320 / 300).clamp(
            0.0,
            batas.maxWidth,
          );
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: batas.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SafeArea(bottom: false, child: _Kepala()),
                  IlustrasiMulai(
                    lebar: lebarGambar,
                    label: Teks.labelIlustrasiMulai,
                  ),
                  _LembarBawah(
                    saatMulai: () => _buka(context, const DaftarPage()),
                    saatMasuk: () => _buka(context, const MasukPage()),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Kepala extends StatelessWidget {
  const _Kepala();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(28, 24, 28, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Dari layar pembuka: logo memudar masuk sambil membesar halus,
          // lalu tetesnya mengapung.
          MasukBertahap(
            jarak: 0,
            child: MunculPop(
              skalaAwal: .9,
              child: LogoDenganNama(
                lebarLogo: 30,
                ukuranHuruf: 30,
                mengapung: true,
              ),
            ),
          ),
          SizedBox(height: 14),
          // Lebar 230 seperti max-width di desain.
          SizedBox(
            width: 230,
            child: Text(
              Teks.mulaiSubjudul,
              style: TextStyle(
                fontFamily: HurufSiputri.isi,
                fontSize: 13,
                height: 1.4,
                color: WarnaSiputri.tinta2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lembar putih di bawah: sudut atas 32, bayangan lembut berry.
class _LembarBawah extends StatelessWidget {
  const _LembarBawah({required this.saatMulai, required this.saatMasuk});

  final VoidCallback saatMulai;
  final VoidCallback saatMasuk;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: WarnaSiputri.putih,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: WarnaSiputri.berry.withValues(alpha: .08),
            offset: const Offset(0, -10),
            blurRadius: 30,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  Teks.mulaiJudul,
                  style: gayaJudulHalaman.copyWith(height: 1.1),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                Teks.mulaiIsi,
                style: TextStyle(
                  fontFamily: HurufSiputri.isi,
                  fontSize: 15,
                  height: 1.5,
                  color: WarnaSiputri.tinta2,
                ),
              ),
              const SizedBox(height: 22),
              EfekTekan(
                child: FilledButton(
                  onPressed: saatMulai,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Flexible(child: Text(Teks.mulaiTombol)),
                      const SizedBox(width: 10),
                      IkonGaris(
                        IkonSiputri.panahKanan,
                        warna: WarnaSiputri.putih,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: saatMasuk,
                  style: TextButton.styleFrom(
                    textStyle: const TextStyle(
                      fontFamily: HurufSiputri.isi,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  child: Semantics(
                    label: Teks.keMasuk,
                    excludeSemantics: true,
                    child: Text.rich(
                      TextSpan(
                        text: Teks.sudahPunyaAkun,
                        children: [
                          TextSpan(
                            text: Teks.tombolMasuk,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: WarnaSiputri.berry,
                              decoration: TextDecoration.underline,
                              decorationColor: WarnaSiputri.berry,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
