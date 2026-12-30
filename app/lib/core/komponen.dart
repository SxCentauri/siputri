import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'gerak.dart';
import 'ikon_siputri.dart';
import 'status_kejadian.dart';
import 'tampilan_status.dart';
import 'tema.dart';
import 'vektor.dart';

// Komponen dasar dari panduan gaya. Tombol
// utama, tombol kedua, tombol teks, dan kartu cukup memakai widget Material
// biasa (FilledButton, OutlinedButton, TextButton, Card) karena bentuknya
// sudah diatur di tema (core/tema.dart).

/// Pil status: ikon 16 (garis 2.4) dan tulisan 13 tebal, sudut penuh.
class PilStatus extends StatelessWidget {
  PilStatus({super.key, required StatusKejadian status})
    : tampilan = tampilanStatus(status);

  const PilStatus.dari(this.tampilan, {super.key});

  final TampilanStatus tampilan;

  @override
  Widget build(BuildContext context) {
    final t = tampilan;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: ShapeDecoration(
        color: t.latar,
        shape: StadiumBorder(
          side: t.tepi == null
              ? BorderSide.none
              : BorderSide(color: t.tepi!, width: t.tebalTepi),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IkonGaris(t.ikon, ukuran: 16, tebal: 2.4, warna: t.warna),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              t.tulisan,
              style: TextStyle(
                fontFamily: HurufSiputri.isi,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: t.warna,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Keadaan satu hari di baris hari (Beranda dan Rekap).
enum KeadaanHari { diminum, terlewat, dilewati, hariIni, mendatang }

/// Menentukan keadaan hari dari status hari itu (status terburuk).
/// Hari ini yang masih ditunggu ditandai "hari ini"; hari tanpa jadwal
/// atau yang belum tiba ditandai "mendatang" (bulatan polos).
KeadaanHari keadaanHari({
  required StatusKejadian? status,
  required bool adalahHariIni,
}) {
  return switch (status) {
    StatusKejadian.diminum => KeadaanHari.diminum,
    StatusKejadian.terlewat => KeadaanHari.terlewat,
    StatusKejadian.dilewati => KeadaanHari.dilewati,
    _ when adalahHariIni => KeadaanHari.hariIni,
    _ => KeadaanHari.mendatang,
  };
}

/// Bulatan satu hari (diameter [ukuran]): hijau bercentang, kuning dengan
/// jam, putih bertitik berry untuk hari ini, atau merah muda polos.
class LingkaranHari extends StatelessWidget {
  const LingkaranHari({super.key, required this.keadaan, this.ukuran = 32});

  final KeadaanHari keadaan;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final (
      Color latar,
      Color? tepi,
      double tebal,
      Widget? isi,
    ) = switch (keadaan) {
      KeadaanHari.diminum => (
        WarnaSiputri.diminum,
        null,
        0.0,
        IkonGaris(
          IkonSiputri.centang,
          ukuran: 18,
          tebal: 2.4,
          warna: WarnaSiputri.putih,
        ),
      ),
      KeadaanHari.terlewat => (
        WarnaSiputri.terlewatMuda,
        WarnaSiputri.terlewatGaris,
        1.5,
        IkonGaris(
          IkonSiputri.jam,
          ukuran: 18,
          tebal: 2.4,
          warna: WarnaSiputri.terlewat,
        ),
      ),
      KeadaanHari.dilewati => (
        WarnaSiputri.blush,
        null,
        0.0,
        IkonGaris(
          IkonSiputri.strip,
          ukuran: 18,
          tebal: 2.4,
          warna: WarnaSiputri.tinta2,
        ),
      ),
      KeadaanHari.hariIni => (
        WarnaSiputri.putih,
        WarnaSiputri.berry,
        2.0,
        Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: WarnaSiputri.berry,
            shape: BoxShape.circle,
          ),
        ),
      ),
      KeadaanHari.mendatang => (WarnaSiputri.blush, null, 0.0, null),
    };
    return Container(
      width: ukuran,
      height: ukuran,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: latar,
        shape: BoxShape.circle,
        border: tepi == null ? null : Border.all(color: tepi, width: tebal),
      ),
      child: isi,
    );
  }
}

/// Cincin persen kepatuhan. [nilai] 0 sampai 1, atau null bila belum ada
/// data (cincin kosong dengan tanda strip, bukan 0%).
class CincinPersen extends StatelessWidget {
  const CincinPersen({
    super.key,
    required this.nilai,
    required this.ukuran,
    required this.jari,
    required this.tebal,
    required this.gayaAngka,
    this.keterangan,
  });

  final double? nilai;
  final double ukuran;

  /// Jari-jari dan tebal cincin dalam piksel (desain: 84/34/9, 140/56/13).
  final double jari;
  final double tebal;
  final TextStyle gayaAngka;

  /// Tulisan kecil di bawah angka, mis. "kepatuhan".
  final String? keterangan;

  @override
  Widget build(BuildContext context) {
    final n = nilai;
    if (n == null) return _gambar(null);
    // Cincin terisi dan angka naik dari 0 saat pertama tampil, lalu
    // berpindah halus bila nilainya berubah. Diam bila gerak
    // dimatikan.
    return RepaintBoundary(
      child: AngkaBeranimasi(
        nilai: n,
        dariNol: true,
        pembentuk: (context, v) => _gambar(v),
      ),
    );
  }

  Widget _gambar(double? n) {
    final angka = n == null ? '–' : '${(n * 100).round()}%';
    final kotak = kotakIsiCincin(jari: jari, tebal: tebal);
    return SizedBox.square(
      dimension: ukuran,
      child: CustomPaint(
        painter: _LukisanCincin(nilai: n ?? 0, jari: jari, tebal: tebal),
        child: Center(
          // Angka dikecilkan agar selalu muat di dalam lubang cincin, juga
          // "100%" dengan huruf 130% (sebelumnya menabrak garis cincin).
          child: SizedBox.fromSize(
            size: kotak,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(angka, style: gayaAngka),
                  if (keterangan != null)
                    Text(
                      keterangan!,
                      style: const TextStyle(
                        fontFamily: HurufSiputri.isi,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: WarnaSiputri.tinta2,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kotak terbesar berbentuk 4 : 3 yang muat di dalam lubang cincin
/// (lingkaran berjari-jari `jari - tebal / 2`): lebar 1,6 r dan tinggi
/// 1,2 r, karena (0,8 r)² + (0,6 r)² = r², jadi keempat sudutnya tepat di
/// tepi dalam cincin.
Size kotakIsiCincin({required double jari, required double tebal}) {
  final r = jari - tebal / 2;
  return Size(1.6 * r, 1.2 * r);
}

class _LukisanCincin extends CustomPainter {
  _LukisanCincin({
    required this.nilai,
    required this.jari,
    required this.tebal,
  });

  final double nilai;
  final double jari;
  final double tebal;

  @override
  void paint(Canvas canvas, Size size) {
    final pusat = size.center(Offset.zero);
    final kotak = Rect.fromCircle(center: pusat, radius: jari);
    final cat = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = tebal
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(pusat, jari, cat..color = WarnaSiputri.blush);
    if (nilai > 0) {
      canvas.drawArc(
        kotak,
        -math.pi / 2,
        2 * math.pi * nilai.clamp(0, 1),
        false,
        cat..color = WarnaSiputri.berry,
      );
    }
  }

  @override
  bool shouldRepaint(_LukisanCincin lama) =>
      lama.nilai != nilai || lama.jari != jari || lama.tebal != tebal;
}

/// Pilihan dua atau lebih tombol dalam wadah merah muda (Masuk/Daftar,
/// Minggu ini/Bulan ini). Tombol aktif berry dengan tulisan putih.
class ToggleSegmen extends StatelessWidget {
  const ToggleSegmen({
    super.key,
    required this.pilihan,
    required this.terpilih,
    required this.saatDipilih,
    this.tagHero,
  });

  final List<String> pilihan;
  final int terpilih;
  final ValueChanged<int> saatDipilih;

  /// Bila diisi, pil aktif menjadi Hero dengan tag ini, sehingga terbang
  /// halus saat pindah layar (Masuk ke Daftar).
  final Object? tagHero;

  @override
  Widget build(BuildContext context) {
    final n = pilihan.length;
    final durasi = durasiGerak(context, Gerak.sedang);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: const ShapeDecoration(
        color: WarnaSiputri.blush,
        shape: StadiumBorder(),
      ),
      child: Stack(
        children: [
          // Pil berry bergeser halus ke pilihan yang aktif.
          Positioned.fill(
            child: AnimatedAlign(
              duration: durasi,
              curve: Gerak.kurvaPindah,
              alignment: Alignment(n == 1 ? 0 : -1 + 2 * terpilih / (n - 1), 0),
              child: FractionallySizedBox(
                widthFactor: 1 / n,
                heightFactor: 1,
                child: tagHero == null
                    ? _pilSegmen
                    : Hero(tag: tagHero!, child: _pilSegmen),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < n; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == terpilih,
                    child: EfekTekan(
                      child: Material(
                        color: Colors.transparent,
                        shape: const StadiumBorder(),
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: () => saatDipilih(i),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: UkuranSiputri.areaSentuh,
                            ),
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                child: AnimatedDefaultTextStyle(
                                  duration: durasi,
                                  style: TextStyle(
                                    fontFamily: HurufSiputri.isi,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: i == terpilih
                                        ? WarnaSiputri.putih
                                        : WarnaSiputri.tinta2,
                                  ),
                                  child: Text(
                                    pilihan[i],
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

const _pilSegmen = DecoratedBox(
  decoration: ShapeDecoration(
    color: WarnaSiputri.berry,
    shape: StadiumBorder(),
  ),
);

/// Satu tujuan di navigasi bawah.
class TujuanNavigasi {
  const TujuanNavigasi({required this.ikon, required this.label});

  final List<Bentuk> ikon;
  final String label;
}

/// Navigasi bawah lima tujuan: tinggi 76, putih, garis
/// atas 1.5. Ikon aktif berada di pil merah muda 56 x 30.
class NavigasiBawah extends StatelessWidget {
  const NavigasiBawah({
    super.key,
    required this.tujuan,
    required this.terpilih,
    required this.saatDipilih,
  });

  final List<TujuanNavigasi> tujuan;
  final int terpilih;
  final ValueChanged<int> saatDipilih;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: WarnaSiputri.putih,
        border: Border(top: BorderSide(color: WarnaSiputri.garis, width: 1.5)),
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 76),
          // Posisi pil aktif (indeks, boleh pecahan selama bergeser).
          child: LayoutBuilder(
            builder: (context, batas) => TweenAnimationBuilder<double>(
              tween: Tween(end: terpilih.toDouble()),
              duration: durasiGerak(context, Gerak.sedang),
              curve: Gerak.kurvaPindah,
              builder: (context, posisiPil, _) => Row(
                children: [
                  for (var i = 0; i < tujuan.length; i++)
                    Expanded(
                      child: _ItemNavigasi(
                        tujuan: tujuan[i],
                        aktif: i == terpilih,
                        // Pil digambar sekali oleh item pertama lalu digeser,
                        // sehingga tampak berpindah dari tab lama ke tab baru.
                        geserPil: i == 0
                            ? posisiPil * batas.maxWidth / tujuan.length
                            : null,
                        saatDiketuk: () => saatDipilih(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemNavigasi extends StatelessWidget {
  const _ItemNavigasi({
    required this.tujuan,
    required this.aktif,
    required this.saatDiketuk,
    this.geserPil,
  });

  final TujuanNavigasi tujuan;
  final bool aktif;
  final VoidCallback saatDiketuk;

  /// Hanya untuk item pertama: jarak geser pil aktif dalam piksel dari
  /// tempatnya di item pertama.
  final double? geserPil;

  @override
  Widget build(BuildContext context) {
    final warna = aktif ? WarnaSiputri.berry : WarnaSiputri.tinta2;
    return Semantics(
      button: true,
      selected: aktif,
      label: tujuan.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: saatDiketuk,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 56,
                height: 30,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    if (geserPil != null)
                      Positioned(
                        left: geserPil,
                        top: 0,
                        child: Container(
                          width: 56,
                          height: 30,
                          decoration: BoxDecoration(
                            color: WarnaSiputri.blush,
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                      ),
                    AnimatedScale(
                      scale: aktif ? 1.12 : 1,
                      duration: durasiGerak(context, Gerak.cepat),
                      curve: Gerak.kurvaMasuk,
                      child: IkonGaris(tujuan.ikon, warna: warna),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  tujuan.label,
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: HurufSiputri.isi,
                    fontSize: 12,
                    fontWeight: aktif ? FontWeight.w700 : FontWeight.w600,
                    color: warna,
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

/// Tombol bulat 48 putih bergaris (tombol kembali di Catat dan Data Diri).
/// Edukasi memakai [ukuran] 48. Tanpa [saatDitekan], tombol tampil
/// pudar dan tidak bisa ditekan.
class TombolBulat extends StatelessWidget {
  const TombolBulat({
    super.key,
    required this.ikon,
    required this.label,
    required this.saatDitekan,
    this.ukuran = UkuranSiputri.areaSentuh,
  });

  final List<Bentuk> ikon;
  final String label;
  final VoidCallback? saatDitekan;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final aktif = saatDitekan != null;
    return Semantics(
      button: true,
      enabled: aktif,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Opacity(
          opacity: aktif ? 1 : .4,
          child: Material(
            color: WarnaSiputri.putih,
            shape: const CircleBorder(
              side: BorderSide(color: WarnaSiputri.garis, width: 1.5),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: saatDitekan,
              child: SizedBox.square(
                dimension: ukuran,
                child: Center(
                  child: IkonGaris(ikon, warna: WarnaSiputri.tinta),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kotak keterangan merah muda dengan ikon berry (Catat dan Data Diri).
class KotakInfo extends StatelessWidget {
  const KotakInfo({super.key, required this.teks, this.ikon, this.awal})
    : putih = false;

  /// Kotak putih bergaris dengan ikon hijau (keadaan
  /// selesai).
  const KotakInfo.putih({super.key, required this.teks, this.ikon})
    : awal = null,
      putih = true;

  final String teks;
  final bool putih;

  /// Ikon garis di kiri. Diabaikan bila [awal] diisi.
  final List<Bentuk>? ikon;

  /// Widget lain di kiri, mis. maskot.
  final Widget? awal;

  @override
  Widget build(BuildContext context) {
    final kiri =
        awal ??
        IkonGaris(
          ikon ?? IkonSiputri.info,
          warna: putih ? WarnaSiputri.diminum : WarnaSiputri.berry,
        );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: putih ? WarnaSiputri.putih : WarnaSiputri.blush,
        borderRadius: BorderRadius.circular(16),
        border: putih
            ? Border.all(color: WarnaSiputri.garis, width: 1.5)
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          kiri,
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              teks,
              style: TextStyle(
                fontFamily: HurufSiputri.isi,
                fontSize: 14,
                height: 1.45,
                color: putih ? WarnaSiputri.tinta : WarnaSiputri.tinta2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Judul halaman (h1, Bricolage 700 30) dan kalimat penjelas di bawahnya.
class JudulHalaman extends StatelessWidget {
  const JudulHalaman({
    super.key,
    required this.judul,
    this.keterangan,
    this.kanan,
  });

  final String judul;
  final String? keterangan;

  /// Hiasan di kanan judul, mis. ikon jam di halaman Jadwal.
  final Widget? kanan;

  @override
  Widget build(BuildContext context) {
    final teks = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(judul, style: gayaJudulHalaman)),
        if (keterangan != null) ...[
          const SizedBox(height: 4),
          Text(
            keterangan!,
            style: const TextStyle(
              fontFamily: HurufSiputri.isi,
              fontSize: 15,
              color: WarnaSiputri.tinta2,
            ),
          ),
        ],
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: kanan == null
          ? teks
          : Row(
              children: [
                Expanded(child: teks),
                const SizedBox(width: 12),
                kanan!,
              ],
            ),
    );
  }
}

/// AppBar hanya untuk halaman yang dibuka di atas halaman lain (ada tombol
/// kembali). Halaman tab di navigasi bawah memakai [JudulHalaman] saja.
PreferredSizeWidget? appBarBilaPerlu(BuildContext context, String judul) {
  final bisaKembali = ModalRoute.of(context)?.canPop ?? false;
  return bisaKembali ? AppBar(title: Text(judul)) : null;
}
