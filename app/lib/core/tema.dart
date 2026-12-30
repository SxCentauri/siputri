import 'package:material_ui/material_ui.dart';

import 'gerak.dart';

/// Satu-satunya tempat kode warna SIPUTRI ditulis. Nilainya diambil persis
/// dari panduan gaya desain. Widget lain
/// memakai nama di sini atau Theme.of(context), tidak menulis kode warna.
abstract final class WarnaSiputri {
  /// Latar halaman.
  static const dasar = Color(0xFFFFF7F6);

  /// Latar lembut: pil aktif navigasi, kotak info, jadwal mendatang.
  static const blush = Color(0xFFFDE8EB);

  /// Garis tepi kartu dan pembatas hiasan.
  static const garis = Color(0xFFF6C6D0);

  /// Garis tepi kolom isian. Lebih gelap dari [garis] agar kontrasnya
  /// terhadap latar putih minimal 3:1, batas WCAG untuk komponen.
  static const garisIsian = Color(0xFFA86F80);

  /// Warna utama: tombol, tautan, status hari ini.
  static const berry = Color(0xFFB3204D);
  static const berryTua = Color(0xFF8A163A);

  /// Warna tetes maskot (hanya ilustrasi).
  static const maskot = Color(0xFFD63A63);

  /// Teks utama dan teks kedua.
  static const tinta = Color(0xFF3A1424);
  static const tinta2 = Color(0xFF7A4A5A);

  /// Status Sudah minum.
  static const diminum = Color(0xFF17695A);
  static const diminumMuda = Color(0xFFDDF1EC);

  /// Status Terlewat.
  static const terlewat = Color(0xFF9A5B00);
  static const terlewatMuda = Color(0xFFFCEBD0);
  static const terlewatGaris = Color(0xFFE8C48A);

  /// Air di ilustrasi gelas.
  static const air = Color(0xFFA9D3EA);

  static const putih = Color(0xFFFFFFFF);

  // Warna tambahan yang muncul di berkas desain tiap layar.

  /// Ikon di dalam kolom isian.
  static const ikonKolom = Color(0xFF8A5A6A);

  /// Tablet merah muda dan teks di kartu berry Beranda.
  static const merahMudaTablet = Color(0xFFFFD9E2);

  /// Pipi maskot.
  static const pipi = Color(0xFFFF9FB5);

  /// Gelas di ilustrasi Catat.
  static const gelas = Color(0xFFDCEEF8);
  static const gelasGaris = Color(0xFF9CC4DC);

  // Warna yang hanya dipakai ilustrasi dua remaja di layar Mulai
  //: kerudung, kulit, rambut, dan pipi.
  static const tepiKerudung = Color(0xFFF0CFD6);
  static const kerah = Color(0xFF3E4C86);
  static const kulitTerang = Color(0xFFE3AE86);
  static const kulitSawo = Color(0xFFC98B63);
  static const rambut = Color(0xFF3B2230);
  static const pipiRemaja = Color(0xFFF29AAE);

  // Latar ilustrasi materi Edukasi. Ilustrasi lain memakai
  // [blush] dan [diminumMuda].
  static const latarLangit = Color(0xFFE6F3FA);
  static const latarPersik = Color(0xFFFFEDE6);
}

/// Nama keluarga huruf: Bricolage Grotesque untuk judul
/// dan angka, Figtree untuk isi. Berkasnya disertakan sebagai aset
/// (pubspec.yaml), tidak diunduh saat aplikasi berjalan. Selama berkas
/// belum ada, Flutter memakai huruf bawaan Android.
abstract final class HurufSiputri {
  static const judul = 'Bricolage Grotesque';
  static const isi = 'Figtree';
}

/// Ukuran dari panduan gaya.
abstract final class UkuranSiputri {
  /// Area sentuh terkecil (tombol teks, tombol ikon, pil segmen, tombol
  /// bulat). 48 dp sesuai aturan aplikasi (sebelumnya 44 dari panduan
  /// gaya desain).
  static const areaSentuh = 48.0;

  /// Tinggi tombol utama dan tombol kedua.
  static const tinggiTombol = 56.0;

  /// Sudut kartu dan tebal garis tepinya.
  static const sudutKartu = 24.0;
  static const garisKartu = 1.5;

  /// Jarak dalam kartu.
  static const jarakKartu = 20.0;

  /// Jarak samping halaman.
  static const jarakHalaman = 20.0;
}

/// Gaya judul besar halaman (h1 di desain: Bricolage 700 30px).
const gayaJudulHalaman = TextStyle(
  fontFamily: HurufSiputri.judul,
  fontWeight: FontWeight.w700,
  fontSize: 30,
  height: 1.15,
  letterSpacing: -0.3,
  color: WarnaSiputri.tinta,
);

ThemeData buatTemaSiputri() {
  final skemaWarna = ColorScheme.fromSeed(seedColor: WarnaSiputri.berry)
      .copyWith(
        primary: WarnaSiputri.berry,
        onPrimary: WarnaSiputri.putih,
        primaryContainer: WarnaSiputri.blush,
        onPrimaryContainer: WarnaSiputri.tinta,
        secondary: WarnaSiputri.diminum,
        onSecondary: WarnaSiputri.putih,
        tertiary: WarnaSiputri.terlewat,
        onTertiary: WarnaSiputri.putih,
        surface: WarnaSiputri.putih,
        onSurface: WarnaSiputri.tinta,
        onSurfaceVariant: WarnaSiputri.tinta2,
        outline: WarnaSiputri.garis,
        outlineVariant: WarnaSiputri.blush,
      );
  final temaTeks = _buatTemaTeks();
  final bentukPil = const StadiumBorder();

  return ThemeData(
    colorScheme: skemaWarna,
    fontFamily: HurufSiputri.isi,
    scaffoldBackgroundColor: WarnaSiputri.dasar,
    textTheme: temaTeks,
    // Tombol kecil tetap punya area sentuh minimal 48 dp (padded).
    materialTapTargetSize: MaterialTapTargetSize.padded,
    // Semua layar penuh memudar sambil naik sedikit.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: TransisiHalamanGerak(),
        TargetPlatform.iOS: TransisiHalamanGerak(),
      },
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: WarnaSiputri.dasar,
      foregroundColor: WarnaSiputri.tinta,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: HurufSiputri.judul,
        fontWeight: FontWeight.w700,
        fontSize: 20,
        color: WarnaSiputri.tinta,
      ),
    ),
    // Tombol utama: tinggi 56, sudut 28, berry, teks putih 700 17.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: WarnaSiputri.berry,
        foregroundColor: WarnaSiputri.putih,
        disabledBackgroundColor: WarnaSiputri.garis,
        disabledForegroundColor: WarnaSiputri.tinta2,
        minimumSize: const Size(64, UkuranSiputri.tinggiTombol),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: bentukPil,
        textStyle: const TextStyle(
          fontFamily: HurufSiputri.isi,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    // Tombol kedua: garis 2 px berry, latar putih, teks berry 700 16.
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: WarnaSiputri.berry,
        backgroundColor: WarnaSiputri.putih,
        minimumSize: const Size(64, UkuranSiputri.tinggiTombol),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: bentukPil,
        side: const BorderSide(color: WarnaSiputri.berry, width: 2),
        textStyle: const TextStyle(
          fontFamily: HurufSiputri.isi,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    // Tombol teks: tinggi minimal 48 (areaSentuh), tinta-2, 600 15, bergaris bawah.
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: WarnaSiputri.tinta2,
        minimumSize: const Size(
          UkuranSiputri.areaSentuh,
          UkuranSiputri.areaSentuh,
        ),
        textStyle: const TextStyle(
          fontFamily: HurufSiputri.isi,
          fontSize: 15,
          fontWeight: FontWeight.w600,
          decoration: TextDecoration.underline,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: WarnaSiputri.tinta,
        minimumSize: const Size(
          UkuranSiputri.areaSentuh,
          UkuranSiputri.areaSentuh,
        ),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: WarnaSiputri.berry,
      foregroundColor: WarnaSiputri.putih,
      elevation: 0,
      shape: StadiumBorder(),
      extendedTextStyle: TextStyle(
        fontFamily: HurufSiputri.isi,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    ),
    // Kartu: putih, garis 1.5 #F6C6D0, sudut 24.
    cardTheme: const CardThemeData(
      color: WarnaSiputri.putih,
      elevation: 0,
      margin: EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(UkuranSiputri.sudutKartu),
        ),
        side: BorderSide(
          color: WarnaSiputri.garis,
          width: UkuranSiputri.garisKartu,
        ),
      ),
    ),
    // Kolom isian: sudut 16, garis 1.5, latar putih.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: WarnaSiputri.putih,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      prefixIconColor: WarnaSiputri.ikonKolom,
      suffixIconColor: WarnaSiputri.ikonKolom,
      labelStyle: const TextStyle(color: WarnaSiputri.tinta2, fontSize: 16),
      floatingLabelStyle: const TextStyle(
        color: WarnaSiputri.tinta,
        fontWeight: FontWeight.w600,
      ),
      helperStyle: const TextStyle(color: WarnaSiputri.tinta2, fontSize: 13),
      border: _garisKolom(WarnaSiputri.garisIsian, 1.5),
      enabledBorder: _garisKolom(WarnaSiputri.garisIsian, 1.5),
      focusedBorder: _garisKolom(WarnaSiputri.berry, 2),
      errorBorder: _garisKolom(skemaWarna.error, 1.5),
      focusedErrorBorder: _garisKolom(skemaWarna.error, 2),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? WarnaSiputri.berry
            : WarnaSiputri.putih,
      ),
      side: const BorderSide(color: WarnaSiputri.tinta2, width: 1.5),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(WarnaSiputri.putih),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? WarnaSiputri.berry
            : WarnaSiputri.garis,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: WarnaSiputri.berry,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: WarnaSiputri.tinta,
      contentTextStyle: TextStyle(
        fontFamily: HurufSiputri.isi,
        fontSize: 15,
        color: WarnaSiputri.putih,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: WarnaSiputri.putih,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(UkuranSiputri.sudutKartu),
        ),
      ),
      titleTextStyle: TextStyle(
        fontFamily: HurufSiputri.judul,
        fontWeight: FontWeight.w700,
        fontSize: 20,
        color: WarnaSiputri.tinta,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: WarnaSiputri.blush,
      thickness: 1.5,
    ),
  );
}

OutlineInputBorder _garisKolom(Color warna, double tebal) => OutlineInputBorder(
  borderRadius: const BorderRadius.all(Radius.circular(16)),
  borderSide: BorderSide(color: warna, width: tebal),
);

/// Gaya teks dari panduan gaya: judul dan angka Bricolage Grotesque,
/// isi Figtree (isi 16, isi kartu 15, teks bantu 13).
TextTheme _buatTemaTeks() {
  const judul = HurufSiputri.judul;
  const isi = HurufSiputri.isi;
  return const TextTheme(
    displaySmall: TextStyle(
      fontFamily: judul,
      fontWeight: FontWeight.w700,
      fontSize: 40,
      height: 1.1,
      color: WarnaSiputri.tinta,
    ),
    headlineLarge: gayaJudulHalaman,
    headlineMedium: TextStyle(
      fontFamily: judul,
      fontWeight: FontWeight.w700,
      fontSize: 26,
      height: 1.15,
      letterSpacing: -0.26,
      color: WarnaSiputri.tinta,
    ),
    headlineSmall: TextStyle(
      fontFamily: judul,
      fontWeight: FontWeight.w700,
      fontSize: 22,
      color: WarnaSiputri.tinta,
    ),
    titleLarge: TextStyle(
      fontFamily: judul,
      fontWeight: FontWeight.w700,
      fontSize: 20,
      color: WarnaSiputri.tinta,
    ),
    titleMedium: TextStyle(
      fontFamily: isi,
      fontWeight: FontWeight.w700,
      fontSize: 16,
      color: WarnaSiputri.tinta,
    ),
    titleSmall: TextStyle(
      fontFamily: isi,
      fontWeight: FontWeight.w600,
      fontSize: 14,
      color: WarnaSiputri.tinta,
    ),
    bodyLarge: TextStyle(
      fontFamily: isi,
      fontSize: 16,
      height: 1.5,
      color: WarnaSiputri.tinta,
    ),
    bodyMedium: TextStyle(
      fontFamily: isi,
      fontSize: 15,
      height: 1.5,
      color: WarnaSiputri.tinta,
    ),
    bodySmall: TextStyle(
      fontFamily: isi,
      fontSize: 13,
      height: 1.45,
      color: WarnaSiputri.tinta2,
    ),
    labelLarge: TextStyle(
      fontFamily: isi,
      fontSize: 17,
      fontWeight: FontWeight.w700,
    ),
    labelMedium: TextStyle(
      fontFamily: isi,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: WarnaSiputri.tinta,
    ),
    labelSmall: TextStyle(
      fontFamily: isi,
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: WarnaSiputri.tinta2,
    ),
  );
}
