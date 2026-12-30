import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

// Gerak (animasi) SIPUTRI, satu berkas pusat. Semua animasi di
// aplikasi memakai durasi, kurva, dan pemeriksaan "gerak dimatikan" dari
// sini, supaya terasa sama di semua layar dan mudah dijelaskan.
//
// Aturan:
// - Satu gerak paling lama 400 ms ([Gerak.lambat]).
// - Bila "Hapus animasi" aktif di HP (MediaQuery.disableAnimations), tidak
//   ada gerak sama sekali: keadaan akhir langsung tampil, tidak ada animasi
//   berulang.
// - Maskot mengapung pelan: enam kali naik atau turun lalu diam,
//   mulai lagi saat layar dibuka ulang. Tidak ada animasi yang berulang
//   tanpa henti. Di tes, mengapung dimatikan lewat [Gerak.berulangAktif]
//   agar `pumpAndSettle` tidak menunggu belasan detik.
// - Gerak tidak menyembunyikan informasi: teks dan tombol tetap ada dan
//   bisa ditekan selama bergerak.

/// Token gerak: durasi dan kurva.
abstract final class Gerak {
  /// Perubahan kecil: warna chip, ikon, tekan.
  static const cepat = Duration(milliseconds: 150);

  /// Perpindahan: tab, halaman, lembar bawah, pergantian isi.
  static const sedang = Duration(milliseconds: 250);

  /// Masuk dan isian: elemen halaman, cincin kepatuhan, pop. Batas atas.
  static const lambat = Duration(milliseconds: 400);

  /// Efek tekan tombol (skala 0,97).
  static const tekan = Duration(milliseconds: 100);

  /// Jeda antarelemen saat halaman dibuka (berurutan).
  static const jedaBerurutan = Duration(milliseconds: 50);

  /// Elemen ke berapa yang masih diberi jeda; sesudahnya muncul bersama,
  /// agar halaman panjang tidak terasa lambat.
  static const batasBerurutan = 6;

  /// Satu kali naik atau satu kali turun maskot.
  static const setengahPutaranMengapung = Duration(milliseconds: 1800);

  /// Jumlah naik dan turun sebelum maskot diam (sekitar 11 detik).
  /// Genap, jadi maskot berhenti di posisi awal.
  static const jumlahGerakMengapung = 6;

  /// Kurva untuk elemen yang masuk.
  static const kurvaMasuk = Curves.easeOutCubic;

  /// Kurva untuk perpindahan dan gerak berulang.
  static const kurvaPindah = Curves.easeInOut;

  /// Kurva pantulan kecil (pop, centang).
  static const kurvaPantul = Curves.easeOutBack;

  /// Skala saat tombol ditekan.
  static const skalaTekan = 0.97;

  /// Jarak geser naik saat elemen masuk, dalam piksel.
  static const geserMasuk = 12.0;

  /// Maskot boleh mengapung. Tes mematikannya (lihat
  /// `test/flutter_test_config.dart`) agar `pumpAndSettle` selesai cepat.
  static bool berulangAktif = true;
}

/// True bila pengguna meminta gerak dikurangi ("Hapus animasi" di Android).
bool gerakDimatikan(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// [durasi], atau nol bila gerak dimatikan.
Duration durasiGerak(BuildContext context, Duration durasi) =>
    gerakDimatikan(context) ? Duration.zero : durasi;

/// Gaya lembar bawah: naik dengan kurva halus, tanpa gerak bila dimatikan.
AnimationStyle gayaLembarBawah(BuildContext context) => gerakDimatikan(context)
    ? AnimationStyle.noAnimation
    : const AnimationStyle(
        duration: Gerak.sedang,
        reverseDuration: Gerak.cepat,
        curve: Gerak.kurvaMasuk,
        reverseCurve: Curves.easeInCubic,
      );

/// Transisi semua layar penuh (push/pop): memudar sambil naik sedikit.
/// Dipasang di tema, jadi berlaku untuk setiap `MaterialPageRoute`.
class TransisiHalamanGerak extends PageTransitionsBuilder {
  const TransisiHalamanGerak();

  @override
  Duration get transitionDuration => Gerak.sedang;

  @override
  Duration get reverseTransitionDuration => Gerak.cepat;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (gerakDimatikan(context)) return child;
    final kurva = CurvedAnimation(
      parent: animation,
      curve: Gerak.kurvaMasuk,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: kurva,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(kurva),
        child: child,
      ),
    );
  }
}

/// Anak muncul sekali saat pertama dibangun: memudar masuk sambil naik
/// [jarak] piksel, setelah [tunda]. Bangun ulang tidak mengulang gerak.
class MasukBertahap extends StatefulWidget {
  const MasukBertahap({
    super.key,
    required this.child,
    this.tunda = Duration.zero,
    this.jarak = Gerak.geserMasuk,
    this.durasi = Gerak.lambat,
  });

  final Widget child;
  final Duration tunda;
  final double jarak;
  final Duration durasi;

  @override
  State<MasukBertahap> createState() => _MasukBertahapState();
}

class _MasukBertahapState extends State<MasukBertahap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pengendali;
  late final CurvedAnimation _kurva;

  @override
  void initState() {
    super.initState();
    final total = widget.tunda + widget.durasi;
    _pengendali = AnimationController(vsync: this, duration: total);
    final awal = total == Duration.zero
        ? 0.0
        : widget.tunda.inMicroseconds / total.inMicroseconds;
    _kurva = CurvedAnimation(
      parent: _pengendali,
      curve: Interval(awal, 1, curve: Gerak.kurvaMasuk),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_pengendali.isAnimating || _pengendali.isCompleted) return;
    if (gerakDimatikan(context)) {
      _pengendali.value = 1;
    } else {
      _pengendali.forward();
    }
  }

  @override
  void dispose() {
    _kurva.dispose();
    _pengendali.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _kurva,
      child: AnimatedBuilder(
        animation: _kurva,
        child: widget.child,
        builder: (context, anak) => Transform.translate(
          offset: Offset(0, (1 - _kurva.value) * widget.jarak),
          child: anak,
        ),
      ),
    );
  }
}

/// Membungkus elemen halaman agar muncul berurutan (jeda
/// [Gerak.jedaBerurutan]) saat halaman dibuka.
List<Widget> masukBerurutan(List<Widget> anak) {
  return [
    for (var i = 0; i < anak.length; i++)
      anak[i] is SizedBox
          ? anak[i]
          : MasukBertahap(
              tunda: Gerak.jedaBerurutan * math.min(i, Gerak.batasBerurutan),
              child: anak[i],
            ),
  ];
}

/// Anak mengecil sedikit (skala [Gerak.skalaTekan]) selama ditekan, sebagai
/// tanda ketukan diterima. Ketukan dan ripple tetap ditangani anak.
class EfekTekan extends StatefulWidget {
  const EfekTekan({super.key, required this.child});

  final Widget child;

  @override
  State<EfekTekan> createState() => _EfekTekanState();
}

class _EfekTekanState extends State<EfekTekan> {
  var _ditekan = false;

  void _setel(bool nilai) {
    if (_ditekan != nilai) setState(() => _ditekan = nilai);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _setel(true),
      onPointerUp: (_) => _setel(false),
      onPointerCancel: (_) => _setel(false),
      child: AnimatedScale(
        scale: _ditekan ? Gerak.skalaTekan : 1,
        duration: durasiGerak(context, Gerak.tekan),
        curve: Gerak.kurvaPindah,
        child: widget.child,
      ),
    );
  }
}

/// Gerak naik-turun sangat halus (maskot dan logo), sekitar 2,5 persen
/// tinggi anak: [Gerak.jumlahGerakMengapung] kali naik atau turun, lalu diam.
/// Mulai lagi hanya bila layar dibuka ulang (state baru), tidak setiap kali
/// dibangun ulang.
///
/// Ticker tidak menggambar saat layar tertutup layar lain (TickerMode) atau
/// aplikasi di latar belakang. Diam bila gerak dimatikan atau
/// [Gerak.berulangAktif] false (tes).
class Mengapung extends StatefulWidget {
  const Mengapung({super.key, required this.child, this.amplitudo = 0.025});

  final Widget child;

  /// Simpangan sebagai pecahan tinggi anak.
  final double amplitudo;

  @override
  State<Mengapung> createState() => _MengapungState();
}

class _MengapungState extends State<Mengapung>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pengendali = AnimationController(
    vsync: this,
    duration: Gerak.setengahPutaranMengapung,
  );
  late final _kurva = CurvedAnimation(
    parent: _pengendali,
    curve: Gerak.kurvaPindah,
  );

  var _sudahMulai = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final boleh = Gerak.berulangAktif && !gerakDimatikan(context);
    if (!boleh) {
      // Hapus animasi dinyalakan di tengah gerak: langsung diam di awal.
      if (_pengendali.isAnimating) {
        _pengendali
          ..stop()
          ..value = 0;
      }
      return;
    }
    // Sekali per layar: perubahan lain (misalnya ukuran huruf) tidak
    // memulai ulang gerak.
    if (_sudahMulai) return;
    _sudahMulai = true;
    _pengendali.repeat(reverse: true, count: Gerak.jumlahGerakMengapung);
  }

  @override
  void dispose() {
    _kurva.dispose();
    _pengendali.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // RepaintBoundary: hanya maskot yang digambar ulang setiap bingkai.
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _kurva,
        child: widget.child,
        builder: (context, anak) => FractionalTranslation(
          translation: Offset(0, -widget.amplitudo * _kurva.value),
          child: anak,
        ),
      ),
    );
  }
}

/// Anak muncul dengan efek pop kecil (membesar dari [skalaAwal] dengan
/// pantulan) sekali saat pertama dibangun.
class MunculPop extends StatelessWidget {
  const MunculPop({
    super.key,
    required this.child,
    this.skalaAwal = 0.6,
    this.durasi = Gerak.lambat,
  });

  final Widget child;
  final double skalaAwal;
  final Duration durasi;

  @override
  Widget build(BuildContext context) {
    final mati = gerakDimatikan(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: mati ? 1 : skalaAwal, end: 1),
      duration: mati ? Duration.zero : durasi,
      curve: Gerak.kurvaPantul,
      child: child,
      builder: (context, nilai, anak) =>
          Transform.scale(scale: nilai, child: anak),
    );
  }
}

/// Angka yang berganti dengan animasi (hitungan diminum, persen). Saat
/// pertama tampil angka langsung benar, kecuali [dariNol] (persen cincin
/// naik dari 0). [pembentuk] menyusun teks dari angka bulat.
class AngkaBeranimasi extends StatelessWidget {
  const AngkaBeranimasi({
    super.key,
    required this.nilai,
    required this.pembentuk,
    this.dariNol = false,
  });

  final double nilai;
  final bool dariNol;
  final Widget Function(BuildContext context, double nilai) pembentuk;

  @override
  Widget build(BuildContext context) {
    final mati = gerakDimatikan(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: dariNol && !mati ? 0 : nilai, end: nilai),
      duration: durasiGerak(context, Gerak.lambat),
      curve: Gerak.kurvaMasuk,
      builder: (context, v, _) => pembentuk(context, v),
    );
  }
}

/// Pergantian isi dengan memudar dan geser kecil (pesan galat, chip
/// status, ikon). Anak wajib punya `key` berbeda untuk isi berbeda.
class GantiHalus extends StatelessWidget {
  const GantiHalus({
    super.key,
    required this.child,
    this.geser = 0.15,
    this.skala = false,
    this.durasi = Gerak.sedang,
  });

  final Widget child;

  /// Geser vertikal sebagai pecahan tinggi anak; 0 berarti hanya memudar.
  final double geser;

  /// Isi baru membesar dengan pantulan kecil (mis. pil status).
  final bool skala;
  final Duration durasi;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: durasiGerak(context, durasi),
      switchInCurve: Gerak.kurvaMasuk,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (anak, animasi) {
        Widget hasil = FadeTransition(opacity: animasi, child: anak);
        if (geser != 0) {
          hasil = SlideTransition(
            position: Tween(
              begin: Offset(0, geser),
              end: Offset.zero,
            ).animate(animasi),
            child: hasil,
          );
        }
        if (skala) {
          hasil = ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1).animate(
              CurvedAnimation(parent: animasi, curve: Gerak.kurvaPantul),
            ),
            child: hasil,
          );
        }
        return hasil;
      },
      layoutBuilder: (sekarang, sebelumnya) => Stack(
        alignment: Alignment.centerLeft,
        children: [...sebelumnya, ?sekarang],
      ),
      child: child,
    );
  }
}

/// Anak bergetar halus ke kiri-kanan dua kali saat [aktif] berubah menjadi
/// true (jawaban kuis kurang tepat). Tidak bergetar bila gerak dimatikan.
class Getar extends StatefulWidget {
  const Getar({super.key, required this.aktif, required this.child});

  final bool aktif;
  final Widget child;

  @override
  State<Getar> createState() => _GetarState();
}

class _GetarState extends State<Getar> with SingleTickerProviderStateMixin {
  late final AnimationController _pengendali = AnimationController(
    vsync: this,
    duration: Gerak.lambat,
  );

  @override
  void didUpdateWidget(Getar lama) {
    super.didUpdateWidget(lama);
    if (widget.aktif && !lama.aktif && !gerakDimatikan(context)) {
      _pengendali.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pengendali.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pengendali,
      child: widget.child,
      builder: (context, anak) {
        final t = _pengendali.value;
        // Dua getaran penuh yang mengecil menjelang akhir, simpangan 6 px.
        final dx = math.sin(t * 4 * math.pi) * 6 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: anak);
      },
    );
  }
}

/// Anak berdenyut sekali (membesar 4 persen lalu kembali) saat [aktif]
/// berubah menjadi true (jawaban kuis yang benar).
class Denyut extends StatefulWidget {
  const Denyut({super.key, required this.aktif, required this.child});

  final bool aktif;
  final Widget child;

  @override
  State<Denyut> createState() => _DenyutState();
}

class _DenyutState extends State<Denyut> with SingleTickerProviderStateMixin {
  late final AnimationController _pengendali = AnimationController(
    vsync: this,
    duration: Gerak.lambat,
  );

  @override
  void didUpdateWidget(Denyut lama) {
    super.didUpdateWidget(lama);
    if (widget.aktif && !lama.aktif && !gerakDimatikan(context)) {
      _pengendali.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pengendali.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pengendali,
      child: widget.child,
      builder: (context, anak) {
        final t = _pengendali.value;
        final skala = 1 + 0.04 * math.sin(t * math.pi);
        return Transform.scale(scale: skala, child: anak);
      },
    );
  }
}
