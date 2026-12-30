import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/core/versi_aplikasi.dart';

void main() {
  test('versi di Profil sama dengan version di pubspec.yaml', () {
    final baris = File('pubspec.yaml')
        .readAsLinesSync()
        .firstWhere((b) => b.startsWith('version:'));
    // Contoh: "version: 1.0.0+1" -> "1.0.0" (nomor build tidak ditampilkan).
    final versi = baris.substring('version:'.length).trim().split('+').first;
    expect(versiAplikasi, versi);
  });
}
