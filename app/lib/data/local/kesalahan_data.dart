/// Jadwal tidak ada, sudah dihapus, atau sudah selesai, sehingga tidak bisa diubah.
class JadwalTidakAktif implements Exception {
  const JadwalTidakAktif(this.jadwalId);
  final String jadwalId;

  @override
  String toString() => 'JadwalTidakAktif: $jadwalId';
}

/// Sudah ada jadwal aktif dengan jam yang sama.
class JamSudahAda implements Exception {
  const JamSudahAda(this.jam);
  final String jam;

  @override
  String toString() => 'JamSudahAda: $jam';
}

/// Tunda ditolak karena sudah mencapai batas.
class TundaMelebihiBatas implements Exception {
  const TundaMelebihiBatas(this.batas);
  final int batas;

  @override
  String toString() => 'TundaMelebihiBatas: maksimal $batas kali';
}
