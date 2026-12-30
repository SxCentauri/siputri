import '../../core/kejadian_jadwal.dart';
import '../../core/status_kejadian.dart';
import 'database.dart';

// Pengubah baris database menjadi data untuk penghitung status.
// Dipakai Beranda dan Riwayat agar keduanya membaca data dengan cara sama.

JadwalUntukStatus jadwalKeStatus(JadwalData j) => JadwalUntukStatus(
  id: j.id,
  jam: j.jam,
  tanggalMulai: j.tanggalMulai,
  tanggalSelesai: j.tanggalSelesai,
  hariMinggu: j.hariMinggu,
  dihapus: j.dihapusPada != null,
);

/// Periode haid untuk penghitung kejadian.
PeriodeUntukKejadian periodeKeKejadian(PeriodeHaidData p) =>
    PeriodeUntukKejadian(
      mulai: p.mulai,
      selesai: p.selesai,
      dibuatPada: p.dibuatPada,
      dihapus: p.dihapusPada != null,
    );

/// Null bila status log tidak dikenal, agar data rusak tidak menghentikan
/// tampilan.
LogUntukStatus? logKeStatus(LogMinumData l) {
  final status = switch (l.status) {
    'diminum' => StatusKejadian.diminum,
    'dilewati' => StatusKejadian.dilewati,
    _ => null,
  };
  if (status == null) return null;
  return LogUntukStatus(
    jadwalId: l.jadwalId,
    tanggalTerjadwal: l.tanggalTerjadwal,
    status: status,
  );
}
