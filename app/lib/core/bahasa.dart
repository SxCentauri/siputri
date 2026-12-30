import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart';

// Bahasa untuk teks bawaan Flutter: pemilih tanggal dan jam, nama
// bulan dan hari, menu salin/tempel, dan label pembaca layar. Teks milik
// SIPUTRI sendiri tetap di teks.dart.

/// Aplikasi hanya berbahasa Indonesia, apa pun bahasa HP.
const bahasaAplikasi = Locale('id', 'ID');

const bahasaDidukung = [bahasaAplikasi, Locale('id')];

/// Delegasi dari `material_ui`, bukan dari `flutter_localizations`: aplikasi
/// memakai komponen Material dari `material_ui`, yang punya kelas
/// terjemahan sendiri. Bagian `GlobalWidgetsLocalizations` di dalamnya
/// berasal dari `flutter_localizations`. [_DelegasiMaterialSiputri] ditaruh
/// pertama karena delegasi pertama untuk satu jenis yang dipakai.
const List<LocalizationsDelegate<dynamic>> delegasiBahasa = [
  _DelegasiMaterialSiputri(),
  ...GlobalMaterialLocalizations.delegates,
];

/// Terjemahan Indonesia bawaan dengan dua penyesuaian supaya sama dengan
/// bagian lain aplikasi: jam ditulis "07:00" (bawaannya "07.00") dan minggu
/// dimulai hari Senin.
class _MaterialSiputri extends MaterialLocalizationId {
  const _MaterialSiputri({
    required super.fullYearFormat,
    required super.compactDateFormat,
    required super.shortDateFormat,
    required super.mediumDateFormat,
    required super.longDateFormat,
    required super.yearMonthFormat,
    required super.shortMonthDayFormat,
    required super.decimalFormat,
    required super.twoDigitZeroPaddedFormat,
  });

  @override
  TimeOfDayFormat get timeOfDayFormatRaw => TimeOfDayFormat.HH_colon_mm;

  /// 0 = Minggu, 1 = Senin.
  @override
  int get firstDayOfWeekIndex => 1;
}

class _DelegasiMaterialSiputri
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _DelegasiMaterialSiputri();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'id';

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    // Delegasi bawaan memuat data tanggal `intl` lebih dulu, jadi
    // initializeDateFormatting di main.dart tidak diperlukan.
    return GlobalMaterialLocalizations.delegate
        .load(locale)
        .then(
          (_) => _MaterialSiputri(
            fullYearFormat: intl.DateFormat.y('id'),
            compactDateFormat: intl.DateFormat.yMd('id'),
            shortDateFormat: intl.DateFormat.yMMMd('id'),
            mediumDateFormat: intl.DateFormat.MMMEd('id'),
            longDateFormat: intl.DateFormat.yMMMMEEEEd('id'),
            yearMonthFormat: intl.DateFormat.yMMMM('id'),
            shortMonthDayFormat: intl.DateFormat.MMMd('id'),
            decimalFormat: intl.NumberFormat.decimalPattern('id'),
            twoDigitZeroPaddedFormat: intl.NumberFormat('00', 'id'),
          ),
        );
  }

  @override
  bool shouldReload(_DelegasiMaterialSiputri lama) => false;
}
