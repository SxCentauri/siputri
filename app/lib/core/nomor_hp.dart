// Nomor HP sebagai pengenal akun. Aturannya SAMA dengan
// server (backend/internal/service/nomor_hp.go): aplikasi memeriksa lebih
// dulu agar responden langsung tahu bila nomornya belum benar, lalu
// mengirim bentuk seragam +628.... Server tetap memeriksa ulang.

/// Isian mentah paling panjang, sama dengan server. Cukup untuk nomor
/// terpanjang (+62 dan 12 angka) yang ditulis dengan spasi atau tanda hubung.
const panjangNomorHpMentahMaks = 25;

/// Bentuk tersimpan: +62, angka 8, satu angka 1 sampai 9, lalu 7 sampai 10
/// angka (9 sampai 12 angka sesudah +62). Sama dengan pola server dan CHECK
/// di database.
final polaNomorHp = RegExp(r'^\+628[1-9][0-9]{7,10}$');

/// Karakter yang boleh diketik di kolom nomor HP: angka, +, spasi, dan -.
final polaKarakterNomorHp = RegExp(r'[0-9+\- ]');

/// Mengubah isian menjadi bentuk seragam +628..., atau `null` bila bukan
/// nomor seluler Indonesia yang sah. Diterima: awalan 08, 628, atau +628,
/// boleh dengan spasi dan tanda hubung di antara angka.
String? normalkanNomorHp(String isian) {
  final dipangkas = isian.trim();
  if (dipangkas.isEmpty || dipangkas.length > panjangNomorHpMentahMaks) {
    return null;
  }
  final rapi = dipangkas.replaceAll(' ', '').replaceAll('-', '');

  final String nasional; // angka sesudah kode negara, mulai dengan 8
  if (rapi.startsWith('+62')) {
    nasional = rapi.substring(3);
  } else if (rapi.startsWith('62')) {
    nasional = rapi.substring(2);
  } else if (rapi.startsWith('0')) {
    nasional = rapi.substring(1);
  } else {
    return null;
  }

  final nomor = '+62$nasional';
  return polaNomorHp.hasMatch(nomor) ? nomor : null;
}

/// Bentuk yang mudah dibaca di layar: +6281234567890 menjadi
/// "0812 3456 7890" (seperti contoh di desain Profil). Nomor yang tidak
/// berbentuk +628... dikembalikan apa adanya.
String tampilanNomorHp(String nomor) {
  if (!polaNomorHp.hasMatch(nomor)) return nomor;
  final lokal = '0${nomor.substring(3)}';
  final bagian = <String>[];
  for (var i = 0; i < lokal.length; i += 4) {
    final akhir = i + 4 < lokal.length ? i + 4 : lokal.length;
    bagian.add(lokal.substring(i, akhir));
  }
  return bagian.join(' ');
}
