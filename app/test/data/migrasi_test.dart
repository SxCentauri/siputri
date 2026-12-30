import 'package:drift/drift.dart' show DatabaseConnection, OrderingTerm;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/data/local/database.dart';

/// Skema versi 1 persis seperti dibuat aplikasi versi lama (diambil dari
/// sqlite_master), beserta sedikit data.
const _skemaV1 = [
  '''CREATE TABLE "jadwal" ("id" TEXT NOT NULL, "jam" TEXT NOT NULL, "zona_waktu" TEXT NOT NULL DEFAULT 'Asia/Jakarta', "tanggal_mulai" TEXT NOT NULL, "tanggal_selesai" TEXT NULL, "dihapus_pada" INTEGER NULL, "dibuat_pada" INTEGER NOT NULL, "diperbarui_pada" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (tanggal_selesai IS NULL OR tanggal_selesai >= tanggal_mulai))''',
  '''CREATE TABLE "log_minum" ("id" TEXT NOT NULL, "jadwal_id" TEXT NOT NULL REFERENCES jadwal (id), "tanggal_terjadwal" TEXT NOT NULL, "status" TEXT NOT NULL CHECK("status" IN ('diminum', 'dilewati')), "jumlah_tunda" INTEGER NOT NULL DEFAULT 0 CHECK("jumlah_tunda" BETWEEN 0 AND 3), "dikonfirmasi_pada" INTEGER NOT NULL, PRIMARY KEY ("id"), UNIQUE ("jadwal_id", "tanggal_terjadwal"))''',
  '''CREATE TABLE "tunda" ("jadwal_id" TEXT NOT NULL REFERENCES jadwal (id), "tanggal_terjadwal" TEXT NOT NULL, "jumlah_tunda" INTEGER NOT NULL CHECK("jumlah_tunda" BETWEEN 0 AND 3), PRIMARY KEY ("jadwal_id", "tanggal_terjadwal"))''',
  '''CREATE TABLE "antrean_kirim" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "jenis" TEXT NOT NULL CHECK("jenis" IN ('jadwal', 'log_minum')), "data_id" TEXT NOT NULL, "dibuat_pada" INTEGER NOT NULL)''',
  '''CREATE TABLE "pengaturan_sinkron" ("id" INTEGER NOT NULL DEFAULT 1 CHECK("id" = 1), "sejak" TEXT NULL, PRIMARY KEY ("id"))''',
  '''INSERT INTO pengaturan_sinkron (id, sejak) VALUES (1, '2026-12-01T00:00:00.123456Z')''',
  '''INSERT INTO jadwal VALUES ('j1', '07:00', 'Asia/Jakarta', '2026-12-01', NULL, NULL, 1764547200, 1764547200)''',
  '''INSERT INTO log_minum VALUES ('l1', 'j1', '2026-12-01', 'diminum', 1, 1764550000)''',
  '''INSERT INTO antrean_kirim (jenis, data_id, dibuat_pada) VALUES ('log_minum', 'l1', 1764550000)''',
  'PRAGMA user_version = 1',
];

/// Skema versi 2 persis seperti dibuat aplikasi versi lama (diambil dari
/// sqlite_master), beserta sedikit data.
const _skemaV2 = [
  '''CREATE TABLE "jadwal" ("id" TEXT NOT NULL, "jam" TEXT NOT NULL, "zona_waktu" TEXT NOT NULL DEFAULT 'Asia/Jakarta', "tanggal_mulai" TEXT NOT NULL, "tanggal_selesai" TEXT NULL, "dihapus_pada" INTEGER NULL, "dibuat_pada" INTEGER NOT NULL, "diperbarui_pada" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (tanggal_selesai IS NULL OR tanggal_selesai >= tanggal_mulai))''',
  '''CREATE TABLE "log_minum" ("id" TEXT NOT NULL, "jadwal_id" TEXT NOT NULL REFERENCES jadwal (id), "tanggal_terjadwal" TEXT NOT NULL, "status" TEXT NOT NULL CHECK("status" IN ('diminum', 'dilewati')), "jumlah_tunda" INTEGER NOT NULL DEFAULT 0 CHECK("jumlah_tunda" BETWEEN 0 AND 3), "dikonfirmasi_pada" INTEGER NOT NULL, PRIMARY KEY ("id"), UNIQUE ("jadwal_id", "tanggal_terjadwal"))''',
  '''CREATE TABLE "tunda" ("jadwal_id" TEXT NOT NULL REFERENCES jadwal (id), "tanggal_terjadwal" TEXT NOT NULL, "jumlah_tunda" INTEGER NOT NULL CHECK("jumlah_tunda" BETWEEN 0 AND 3), PRIMARY KEY ("jadwal_id", "tanggal_terjadwal"))''',
  '''CREATE TABLE "antrean_kirim" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "jenis" TEXT NOT NULL CHECK("jenis" IN ('jadwal', 'log_minum')), "data_id" TEXT NOT NULL, "dibuat_pada" INTEGER NOT NULL, "alasan_ditolak" TEXT NULL, "jumlah_ditolak" INTEGER NOT NULL DEFAULT 0, "ditolak_pada" INTEGER NULL)''',
  '''CREATE TABLE "pengaturan_sinkron" ("id" INTEGER NOT NULL DEFAULT 1 CHECK("id" = 1), "sejak" TEXT NULL, "pemilik_id" TEXT NULL, "terakhir_sinkron" INTEGER NULL, PRIMARY KEY ("id"))''',
  '''INSERT INTO pengaturan_sinkron (id, sejak, pemilik_id) VALUES (1, '2026-12-01T00:00:00.123456Z', 'akun-a')''',
  '''INSERT INTO jadwal VALUES ('j1', '07:00', 'Asia/Jakarta', '2026-12-01', NULL, NULL, 1764547200, 1764547200)''',
  '''INSERT INTO antrean_kirim (jenis, data_id, dibuat_pada, alasan_ditolak, jumlah_ditolak) VALUES ('jadwal', 'j1', 1764550000, 'data_tidak_valid', 2)''',
  'PRAGMA user_version = 2',
];

/// Skema versi 3 persis seperti dibuat aplikasi versi lama, beserta data
/// di semua tabel.
const _skemaV3 = [
  '''CREATE TABLE "jadwal" ("id" TEXT NOT NULL, "jam" TEXT NOT NULL, "zona_waktu" TEXT NOT NULL DEFAULT 'Asia/Jakarta', "tanggal_mulai" TEXT NOT NULL, "tanggal_selesai" TEXT NULL, "dihapus_pada" INTEGER NULL, "dibuat_pada" INTEGER NOT NULL, "diperbarui_pada" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (tanggal_selesai IS NULL OR tanggal_selesai >= tanggal_mulai))''',
  '''CREATE TABLE "log_minum" ("id" TEXT NOT NULL, "jadwal_id" TEXT NOT NULL REFERENCES jadwal (id), "tanggal_terjadwal" TEXT NOT NULL, "status" TEXT NOT NULL CHECK("status" IN ('diminum', 'dilewati')), "jumlah_tunda" INTEGER NOT NULL DEFAULT 0 CHECK("jumlah_tunda" BETWEEN 0 AND 3), "dikonfirmasi_pada" INTEGER NOT NULL, PRIMARY KEY ("id"), UNIQUE ("jadwal_id", "tanggal_terjadwal"))''',
  '''CREATE TABLE "tunda" ("jadwal_id" TEXT NOT NULL REFERENCES jadwal (id), "tanggal_terjadwal" TEXT NOT NULL, "jumlah_tunda" INTEGER NOT NULL CHECK("jumlah_tunda" BETWEEN 0 AND 3), PRIMARY KEY ("jadwal_id", "tanggal_terjadwal"))''',
  '''CREATE TABLE "antrean_kirim" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "jenis" TEXT NOT NULL CHECK("jenis" IN ('jadwal', 'log_minum')), "data_id" TEXT NOT NULL, "dibuat_pada" INTEGER NOT NULL, "alasan_ditolak" TEXT NULL, "jumlah_ditolak" INTEGER NOT NULL DEFAULT 0, "ditolak_pada" INTEGER NULL)''',
  '''CREATE TABLE "pengaturan_sinkron" ("id" INTEGER NOT NULL DEFAULT 1 CHECK("id" = 1), "sejak" TEXT NULL, "pemilik_id" TEXT NULL, "terakhir_sinkron" INTEGER NULL, PRIMARY KEY ("id"))''',
  '''CREATE TABLE "kemajuan_edukasi" ("pengguna_id" TEXT NOT NULL, "nomor_materi" INTEGER NOT NULL CHECK("nomor_materi" BETWEEN 1 AND 6), "dibaca_pada" INTEGER NULL, "nilai_terbaik" INTEGER NULL CHECK("nilai_terbaik" BETWEEN 0 AND 3), PRIMARY KEY ("pengguna_id", "nomor_materi"))''',
  '''INSERT INTO pengaturan_sinkron (id, sejak, pemilik_id, terakhir_sinkron) VALUES (1, '2026-12-01T00:00:00.123456Z', 'akun-a', 1764550000)''',
  '''INSERT INTO jadwal VALUES ('j1', '07:00', 'Asia/Jakarta', '2026-12-01', NULL, NULL, 1764547200, 1764547200)''',
  '''INSERT INTO log_minum VALUES ('l1', 'j1', '2026-12-01', 'diminum', 1, 1764550000)''',
  '''INSERT INTO tunda VALUES ('j1', '2026-12-02', 2)''',
  '''INSERT INTO antrean_kirim (jenis, data_id, dibuat_pada) VALUES ('jadwal', 'j1', 1764550000)''',
  '''INSERT INTO antrean_kirim (jenis, data_id, dibuat_pada, alasan_ditolak, jumlah_ditolak, ditolak_pada) VALUES ('log_minum', 'l1', 1764550001, 'tanggal_di_luar_jadwal', 3, 1764550002)''',
  '''INSERT INTO kemajuan_edukasi VALUES ('akun-a', 1, 1764550000, 2)''',
  'PRAGMA user_version = 3',
];

/// Skema versi 4 persis seperti dibuat aplikasi versi lama (diambil dari
/// sqlite_master), beserta data di tabel jadwal, log, dan haid.
const _skemaV4 = [
  '''CREATE TABLE "jadwal" ("id" TEXT NOT NULL, "jam" TEXT NOT NULL, "zona_waktu" TEXT NOT NULL DEFAULT 'Asia/Jakarta', "tanggal_mulai" TEXT NOT NULL, "tanggal_selesai" TEXT NULL, "dihapus_pada" INTEGER NULL, "dibuat_pada" INTEGER NOT NULL, "diperbarui_pada" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (tanggal_selesai IS NULL OR tanggal_selesai >= tanggal_mulai))''',
  '''CREATE TABLE "log_minum" ("id" TEXT NOT NULL, "jadwal_id" TEXT NOT NULL REFERENCES jadwal (id), "tanggal_terjadwal" TEXT NOT NULL, "status" TEXT NOT NULL CHECK("status" IN ('diminum', 'dilewati')), "jumlah_tunda" INTEGER NOT NULL DEFAULT 0 CHECK("jumlah_tunda" BETWEEN 0 AND 3), "dikonfirmasi_pada" INTEGER NOT NULL, PRIMARY KEY ("id"), UNIQUE ("jadwal_id", "tanggal_terjadwal"))''',
  '''CREATE TABLE "tunda" ("jadwal_id" TEXT NOT NULL REFERENCES jadwal (id), "tanggal_terjadwal" TEXT NOT NULL, "jumlah_tunda" INTEGER NOT NULL CHECK("jumlah_tunda" BETWEEN 0 AND 3), PRIMARY KEY ("jadwal_id", "tanggal_terjadwal"))''',
  '''CREATE TABLE "antrean_kirim" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "jenis" TEXT NOT NULL CHECK("jenis" IN ('jadwal', 'log_minum', 'periode_haid', 'profil')), "data_id" TEXT NOT NULL, "dibuat_pada" INTEGER NOT NULL, "alasan_ditolak" TEXT NULL, "jumlah_ditolak" INTEGER NOT NULL DEFAULT 0, "ditolak_pada" INTEGER NULL)''',
  '''CREATE TABLE "pengaturan_sinkron" ("id" INTEGER NOT NULL DEFAULT 1 CHECK("id" = 1), "sejak" TEXT NULL, "pemilik_id" TEXT NULL, "terakhir_sinkron" INTEGER NULL, PRIMARY KEY ("id"))''',
  '''CREATE TABLE "kemajuan_edukasi" ("pengguna_id" TEXT NOT NULL, "nomor_materi" INTEGER NOT NULL CHECK("nomor_materi" BETWEEN 1 AND 6), "dibaca_pada" INTEGER NULL, "nilai_terbaik" INTEGER NULL CHECK("nilai_terbaik" BETWEEN 0 AND 3), PRIMARY KEY ("pengguna_id", "nomor_materi"))''',
  '''CREATE TABLE "periode_haid" ("id" TEXT NOT NULL, "pengguna_id" TEXT NOT NULL, "mulai" TEXT NOT NULL, "selesai" TEXT NULL, "dihapus_pada" INTEGER NULL, "dibuat_pada" INTEGER NOT NULL, "diperbarui_pada" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (selesai IS NULL OR selesai >= mulai))''',
  '''CREATE TABLE "profil_pengguna" ("pengguna_id" TEXT NOT NULL, "pernah_haid" INTEGER NULL CHECK ("pernah_haid" IN (0, 1)), "diperbarui_pada" INTEGER NULL, "kartu_tanya_ditutup" INTEGER NOT NULL DEFAULT 0 CHECK ("kartu_tanya_ditutup" IN (0, 1)), PRIMARY KEY ("pengguna_id"))''',
  '''INSERT INTO pengaturan_sinkron (id, sejak, pemilik_id, terakhir_sinkron) VALUES (1, '2026-12-10T00:00:00.123456Z', 'akun-a', 1764550000)''',
  '''INSERT INTO jadwal VALUES ('j1', '07:00', 'Asia/Jakarta', '2026-12-01', NULL, NULL, 1764547200, 1764547200)''',
  '''INSERT INTO log_minum VALUES ('l1', 'j1', '2026-12-01', 'diminum', 1, 1764550000)''',
  '''INSERT INTO periode_haid VALUES ('p1', 'akun-a', '2026-12-05', NULL, NULL, 1764900000, 1764900000)''',
  '''INSERT INTO antrean_kirim (jenis, data_id, dibuat_pada) VALUES ('periode_haid', 'p1', 1764900000)''',
  'PRAGMA user_version = 4',
];

/// Skema versi 5 persis seperti dibuat aplikasi versi lama (diambil dari
/// sqlite_master), beserta data di tabel jadwal, log, haid, dan profil.
const _skemaV5 = [
  '''CREATE TABLE "jadwal" ("id" TEXT NOT NULL, "jam" TEXT NOT NULL, "zona_waktu" TEXT NOT NULL DEFAULT 'Asia/Jakarta', "tanggal_mulai" TEXT NOT NULL, "tanggal_selesai" TEXT NULL, "hari_minggu" INTEGER NULL CHECK("hari_minggu" BETWEEN 1 AND 7), "dihapus_pada" INTEGER NULL, "dibuat_pada" INTEGER NOT NULL, "diperbarui_pada" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (tanggal_selesai IS NULL OR tanggal_selesai >= tanggal_mulai))''',
  '''CREATE TABLE "log_minum" ("id" TEXT NOT NULL, "jadwal_id" TEXT NOT NULL REFERENCES jadwal (id), "tanggal_terjadwal" TEXT NOT NULL, "status" TEXT NOT NULL CHECK("status" IN ('diminum', 'dilewati')), "jumlah_tunda" INTEGER NOT NULL DEFAULT 0 CHECK("jumlah_tunda" BETWEEN 0 AND 3), "dikonfirmasi_pada" INTEGER NOT NULL, PRIMARY KEY ("id"), UNIQUE ("jadwal_id", "tanggal_terjadwal"))''',
  '''CREATE TABLE "tunda" ("jadwal_id" TEXT NOT NULL REFERENCES jadwal (id), "tanggal_terjadwal" TEXT NOT NULL, "jumlah_tunda" INTEGER NOT NULL CHECK("jumlah_tunda" BETWEEN 0 AND 3), PRIMARY KEY ("jadwal_id", "tanggal_terjadwal"))''',
  '''CREATE TABLE "antrean_kirim" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "jenis" TEXT NOT NULL CHECK("jenis" IN ('jadwal', 'log_minum', 'periode_haid', 'profil')), "data_id" TEXT NOT NULL, "dibuat_pada" INTEGER NOT NULL, "alasan_ditolak" TEXT NULL, "jumlah_ditolak" INTEGER NOT NULL DEFAULT 0, "ditolak_pada" INTEGER NULL)''',
  '''CREATE TABLE "pengaturan_sinkron" ("id" INTEGER NOT NULL DEFAULT 1 CHECK("id" = 1), "sejak" TEXT NULL, "pemilik_id" TEXT NULL, "terakhir_sinkron" INTEGER NULL, PRIMARY KEY ("id"))''',
  '''CREATE TABLE "kemajuan_edukasi" ("pengguna_id" TEXT NOT NULL, "nomor_materi" INTEGER NOT NULL CHECK("nomor_materi" BETWEEN 1 AND 6), "dibaca_pada" INTEGER NULL, "nilai_terbaik" INTEGER NULL CHECK("nilai_terbaik" BETWEEN 0 AND 3), PRIMARY KEY ("pengguna_id", "nomor_materi"))''',
  '''CREATE TABLE "periode_haid" ("id" TEXT NOT NULL, "pengguna_id" TEXT NOT NULL, "mulai" TEXT NOT NULL, "selesai" TEXT NULL, "dihapus_pada" INTEGER NULL, "dibuat_pada" INTEGER NOT NULL, "diperbarui_pada" INTEGER NOT NULL, PRIMARY KEY ("id"), CHECK (selesai IS NULL OR selesai >= mulai))''',
  '''CREATE TABLE "profil_pengguna" ("pengguna_id" TEXT NOT NULL, "pernah_haid" INTEGER NULL CHECK ("pernah_haid" IN (0, 1)), "diperbarui_pada" INTEGER NULL, "kartu_tanya_ditutup" INTEGER NOT NULL DEFAULT 0 CHECK ("kartu_tanya_ditutup" IN (0, 1)), PRIMARY KEY ("pengguna_id"))''',
  '''INSERT INTO pengaturan_sinkron (id, sejak, pemilik_id, terakhir_sinkron) VALUES (1, '2026-12-10T00:00:00.123456Z', 'akun-a', 1764550000)''',
  '''INSERT INTO jadwal VALUES ('j1', '07:00', 'Asia/Jakarta', '2026-12-01', NULL, 4, NULL, 1764547200, 1764547200)''',
  '''INSERT INTO log_minum VALUES ('l1', 'j1', '2026-12-01', 'diminum', 1, 1764550000)''',
  '''INSERT INTO periode_haid VALUES ('p1', 'akun-a', '2026-12-05', NULL, NULL, 1764900000, 1764900000)''',
  '''INSERT INTO antrean_kirim (jenis, data_id, dibuat_pada) VALUES ('periode_haid', 'p1', 1764900000)''',
  '''INSERT INTO profil_pengguna VALUES ('akun-a', 1, 1764900000, 1)''',
  'PRAGMA user_version = 5',
];

void main() {
  test(
    'migrasi versi 1 ke 2 menambah kolom tanpa mengubah data lama',
    () async {
      final db = AppDatabase(
        DatabaseConnection(
          NativeDatabase.memory(
            setup: (raw) {
              for (final perintah in _skemaV1) {
                raw.execute(perintah);
              }
            },
          ),
          closeStreamsSynchronously: true,
        ),
      );
      addTearDown(db.close);

      final pengaturan = await db.select(db.pengaturanSinkron).getSingle();
      // Migrasi berlanjut sampai versi 4, yang mengosongkan `sejak` agar
      // sinkron berikutnya penuh.
      expect(pengaturan.sejak, isNull);
      expect(pengaturan.pemilikId, isNull);
      expect(pengaturan.terakhirSinkron, isNull);

      final antrean = await db.select(db.antreanKirim).getSingle();
      expect(antrean.dataId, 'l1');
      expect(antrean.alasanDitolak, isNull);
      expect(antrean.jumlahDitolak, 0);
      expect(antrean.ditolakPada, isNull);

      expect(await db.select(db.jadwal).get(), hasLength(1));
      final log = await db.select(db.logMinum).getSingle();
      expect(log.jumlahTunda, 1);

      final versi = await db.customSelect('PRAGMA user_version').getSingle();
      expect(versi.read<int>('user_version'), 6);
      // Migrasi berlanjut sampai versi terbaru: tabel Edukasi ikut dibuat.
      expect(await db.select(db.kemajuanEdukasi).get(), isEmpty);
    },
  );

  test('migrasi versi 2 ke 3 menambah tabel Edukasi tanpa mengubah data', () async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(
          setup: (raw) {
            for (final perintah in _skemaV2) {
              raw.execute(perintah);
            }
          },
        ),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);

    final pengaturan = await db.select(db.pengaturanSinkron).getSingle();
    expect(pengaturan.pemilikId, 'akun-a');
    expect(await db.select(db.jadwal).get(), hasLength(1));
    expect((await db.select(db.antreanKirim).getSingle()).jumlahDitolak, 2);

    // Tabel baru kosong dan bisa dipakai, termasuk batas nilai 0-3.
    expect(await db.select(db.kemajuanEdukasi).get(), isEmpty);
    await db.customStatement(
      "INSERT INTO kemajuan_edukasi (pengguna_id, nomor_materi, nilai_terbaik) "
      "VALUES ('akun-a', 1, 3)",
    );
    expect(
      db.customStatement(
        "INSERT INTO kemajuan_edukasi (pengguna_id, nomor_materi, nilai_terbaik) "
        "VALUES ('akun-a', 2, 4)",
      ),
      throwsA(anything),
    );

    final versi = await db.customSelect('PRAGMA user_version').getSingle();
    expect(versi.read<int>('user_version'), 6);
  });

  test('migrasi versi 3 ke 4 menambah tabel haid tanpa mengubah data', () async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(
          setup: (raw) {
            for (final perintah in _skemaV3) {
              raw.execute(perintah);
            }
          },
        ),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);

    // Data lama utuh.
    final pengaturan = await db.select(db.pengaturanSinkron).getSingle();
    expect(pengaturan.pemilikId, 'akun-a');
    expect(pengaturan.terakhirSinkron, isNotNull);
    expect(pengaturan.sejak, isNull, reason: 'sinkron berikutnya penuh');
    expect((await db.select(db.jadwal).getSingle()).jam, '07:00');
    expect((await db.select(db.logMinum).getSingle()).jumlahTunda, 1);
    expect((await db.select(db.tunda).getSingle()).jumlahTunda, 2);
    expect((await db.select(db.kemajuanEdukasi).getSingle()).nilaiTerbaik, 2);

    // Antrean disusun ulang dengan isi, id, dan tanda ditolak yang sama.
    final antrean = await (db.select(
      db.antreanKirim,
    )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
    expect(antrean.map((a) => (a.id, a.jenis, a.dataId)), [
      (1, 'jadwal', 'j1'),
      (2, 'log_minum', 'l1'),
    ]);
    expect(antrean[1].alasanDitolak, 'tanggal_di_luar_jadwal');
    expect(antrean[1].jumlahDitolak, 3);
    expect(antrean[1].ditolakPada, isNotNull);

    // Jenis antrean baru diterima, jenis asing tetap ditolak.
    await db.customStatement(
      "INSERT INTO antrean_kirim (jenis, data_id, dibuat_pada) "
      "VALUES ('periode_haid', 'p1', 1), ('profil', 'akun-a', 1)",
    );
    expect(
      db.customStatement(
        "INSERT INTO antrean_kirim (jenis, data_id, dibuat_pada) "
        "VALUES ('lain', 'x', 1)",
      ),
      throwsA(anything),
    );
    expect((await db.select(db.antreanKirim).get()).map((a) => a.id).toSet(), {
      1,
      2,
      3,
      4,
    });

    // Tabel baru kosong dan bisa dipakai, termasuk aturan selesai >= mulai.
    expect(await db.select(db.periodeHaid).get(), isEmpty);
    expect(await db.select(db.profilPengguna).get(), isEmpty);
    await db.customStatement(
      "INSERT INTO periode_haid (id, pengguna_id, mulai, selesai, dibuat_pada, "
      "diperbarui_pada) VALUES ('p1', 'akun-a', '2026-12-01', '2026-12-03', 1, 1)",
    );
    expect(
      db.customStatement(
        "INSERT INTO periode_haid (id, pengguna_id, mulai, selesai, "
        "dibuat_pada, diperbarui_pada) "
        "VALUES ('p2', 'akun-a', '2026-12-05', '2026-12-04', 1, 1)",
      ),
      throwsA(anything),
    );

    final versi = await db.customSelect('PRAGMA user_version').getSingle();
    expect(versi.read<int>('user_version'), 6);
  });

  test(
    'migrasi versi 4 ke 5 menambah hari_minggu kosong tanpa mengubah data',
    () async {
      final db = AppDatabase(
        DatabaseConnection(
          NativeDatabase.memory(
            setup: (raw) {
              for (final perintah in _skemaV4) {
                raw.execute(perintah);
              }
            },
          ),
          closeStreamsSynchronously: true,
        ),
      );
      addTearDown(db.close);

      // Data lama utuh; jadwal lama tidak diberi hari.
      final jadwal = await db.select(db.jadwal).getSingle();
      expect(jadwal.jam, '07:00');
      expect(jadwal.hariMinggu, isNull);
      expect((await db.select(db.logMinum).getSingle()).jumlahTunda, 1);
      expect((await db.select(db.periodeHaid).getSingle()).mulai, '2026-12-05');
      expect((await db.select(db.antreanKirim).getSingle()).dataId, 'p1');
      final pengaturan = await db.select(db.pengaturanSinkron).getSingle();
      expect(pengaturan.sejak, '2026-12-10T00:00:00.123456Z');

      // Kolom baru menerima 1 sampai 7 dan menolak nilai lain.
      await db.customStatement(
        "UPDATE jadwal SET hari_minggu = 7 WHERE id = 'j1'",
      );
      expect(
        db.customStatement("UPDATE jadwal SET hari_minggu = 8 WHERE id = 'j1'"),
        throwsA(anything),
      );

      final versi = await db.customSelect('PRAGMA user_version').getSingle();
      expect(versi.read<int>('user_version'), 6);
    },
  );

  test(
    'migrasi versi 5 ke 6 menambah penanda panduan tanpa mengubah data',
    () async {
      final db = AppDatabase(
        DatabaseConnection(
          NativeDatabase.memory(
            setup: (raw) {
              for (final perintah in _skemaV5) {
                raw.execute(perintah);
              }
            },
          ),
          closeStreamsSynchronously: true,
        ),
      );
      addTearDown(db.close);

      // Data lama utuh, dan akun lama belum pernah melihat panduan.
      final profil = await db.select(db.profilPengguna).getSingle();
      expect(profil.penggunaId, 'akun-a');
      expect(profil.pernahHaid, isTrue);
      expect(profil.kartuTanyaDitutup, isTrue);
      expect(profil.panduanDitampilkan, isFalse);
      expect((await db.select(db.jadwal).getSingle()).hariMinggu, 4);
      expect((await db.select(db.logMinum).getSingle()).jumlahTunda, 1);
      expect((await db.select(db.periodeHaid).getSingle()).mulai, '2026-12-05');
      expect((await db.select(db.antreanKirim).getSingle()).dataId, 'p1');
      final pengaturan = await db.select(db.pengaturanSinkron).getSingle();
      expect(pengaturan.sejak, '2026-12-10T00:00:00.123456Z');

      final versi = await db.customSelect('PRAGMA user_version').getSingle();
      expect(versi.read<int>('user_version'), 6);
    },
  );
}
