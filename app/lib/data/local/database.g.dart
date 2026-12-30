// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $JadwalTable extends Jadwal with TableInfo<$JadwalTable, JadwalData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JadwalTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jamMeta = const VerificationMeta('jam');
  @override
  late final GeneratedColumn<String> jam = GeneratedColumn<String>(
    'jam',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _zonaWaktuMeta = const VerificationMeta(
    'zonaWaktu',
  );
  @override
  late final GeneratedColumn<String> zonaWaktu = GeneratedColumn<String>(
    'zona_waktu',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Asia/Jakarta'),
  );
  static const VerificationMeta _tanggalMulaiMeta = const VerificationMeta(
    'tanggalMulai',
  );
  @override
  late final GeneratedColumn<String> tanggalMulai = GeneratedColumn<String>(
    'tanggal_mulai',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tanggalSelesaiMeta = const VerificationMeta(
    'tanggalSelesai',
  );
  @override
  late final GeneratedColumn<String> tanggalSelesai = GeneratedColumn<String>(
    'tanggal_selesai',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hariMingguMeta = const VerificationMeta(
    'hariMinggu',
  );
  @override
  late final GeneratedColumn<int> hariMinggu = GeneratedColumn<int>(
    'hari_minggu',
    aliasedName,
    true,
    check: () => ComparableExpr(hariMinggu).isBetweenValues(1, 7),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dihapusPadaMeta = const VerificationMeta(
    'dihapusPada',
  );
  @override
  late final GeneratedColumn<DateTime> dihapusPada = GeneratedColumn<DateTime>(
    'dihapus_pada',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dibuatPadaMeta = const VerificationMeta(
    'dibuatPada',
  );
  @override
  late final GeneratedColumn<DateTime> dibuatPada = GeneratedColumn<DateTime>(
    'dibuat_pada',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _diperbaruiPadaMeta = const VerificationMeta(
    'diperbaruiPada',
  );
  @override
  late final GeneratedColumn<DateTime> diperbaruiPada =
      GeneratedColumn<DateTime>(
        'diperbarui_pada',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    jam,
    zonaWaktu,
    tanggalMulai,
    tanggalSelesai,
    hariMinggu,
    dihapusPada,
    dibuatPada,
    diperbaruiPada,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'jadwal';
  @override
  VerificationContext validateIntegrity(
    Insertable<JadwalData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('jam')) {
      context.handle(
        _jamMeta,
        jam.isAcceptableOrUnknown(data['jam']!, _jamMeta),
      );
    } else if (isInserting) {
      context.missing(_jamMeta);
    }
    if (data.containsKey('zona_waktu')) {
      context.handle(
        _zonaWaktuMeta,
        zonaWaktu.isAcceptableOrUnknown(data['zona_waktu']!, _zonaWaktuMeta),
      );
    }
    if (data.containsKey('tanggal_mulai')) {
      context.handle(
        _tanggalMulaiMeta,
        tanggalMulai.isAcceptableOrUnknown(
          data['tanggal_mulai']!,
          _tanggalMulaiMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_tanggalMulaiMeta);
    }
    if (data.containsKey('tanggal_selesai')) {
      context.handle(
        _tanggalSelesaiMeta,
        tanggalSelesai.isAcceptableOrUnknown(
          data['tanggal_selesai']!,
          _tanggalSelesaiMeta,
        ),
      );
    }
    if (data.containsKey('hari_minggu')) {
      context.handle(
        _hariMingguMeta,
        hariMinggu.isAcceptableOrUnknown(data['hari_minggu']!, _hariMingguMeta),
      );
    }
    if (data.containsKey('dihapus_pada')) {
      context.handle(
        _dihapusPadaMeta,
        dihapusPada.isAcceptableOrUnknown(
          data['dihapus_pada']!,
          _dihapusPadaMeta,
        ),
      );
    }
    if (data.containsKey('dibuat_pada')) {
      context.handle(
        _dibuatPadaMeta,
        dibuatPada.isAcceptableOrUnknown(data['dibuat_pada']!, _dibuatPadaMeta),
      );
    } else if (isInserting) {
      context.missing(_dibuatPadaMeta);
    }
    if (data.containsKey('diperbarui_pada')) {
      context.handle(
        _diperbaruiPadaMeta,
        diperbaruiPada.isAcceptableOrUnknown(
          data['diperbarui_pada']!,
          _diperbaruiPadaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_diperbaruiPadaMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  JadwalData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return JadwalData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      jam: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}jam'],
      )!,
      zonaWaktu: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}zona_waktu'],
      )!,
      tanggalMulai: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tanggal_mulai'],
      )!,
      tanggalSelesai: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tanggal_selesai'],
      ),
      hariMinggu: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hari_minggu'],
      ),
      dihapusPada: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}dihapus_pada'],
      ),
      dibuatPada: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}dibuat_pada'],
      )!,
      diperbaruiPada: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}diperbarui_pada'],
      )!,
    );
  }

  @override
  $JadwalTable createAlias(String alias) {
    return $JadwalTable(attachedDatabase, alias);
  }
}

class JadwalData extends DataClass implements Insertable<JadwalData> {
  /// UUID v4 yang dibuat di HP.
  final String id;
  final String jam;
  final String zonaWaktu;
  final String tanggalMulai;

  /// Kosong berarti jadwal masih berjalan.
  final String? tanggalSelesai;

  /// Hari minum mingguan: 1 (Senin) sampai 7 (Minggu), sama dengan server.
  /// Kosong untuk jadwal lama yang belum memilih hari. Tidak pernah diubah;
  /// mengganti hari berarti jadwal baru.
  final int? hariMinggu;

  /// Penghapusan lunak, agar penghapusan bisa dikirim ke server.
  final DateTime? dihapusPada;
  final DateTime dibuatPada;
  final DateTime diperbaruiPada;
  const JadwalData({
    required this.id,
    required this.jam,
    required this.zonaWaktu,
    required this.tanggalMulai,
    this.tanggalSelesai,
    this.hariMinggu,
    this.dihapusPada,
    required this.dibuatPada,
    required this.diperbaruiPada,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['jam'] = Variable<String>(jam);
    map['zona_waktu'] = Variable<String>(zonaWaktu);
    map['tanggal_mulai'] = Variable<String>(tanggalMulai);
    if (!nullToAbsent || tanggalSelesai != null) {
      map['tanggal_selesai'] = Variable<String>(tanggalSelesai);
    }
    if (!nullToAbsent || hariMinggu != null) {
      map['hari_minggu'] = Variable<int>(hariMinggu);
    }
    if (!nullToAbsent || dihapusPada != null) {
      map['dihapus_pada'] = Variable<DateTime>(dihapusPada);
    }
    map['dibuat_pada'] = Variable<DateTime>(dibuatPada);
    map['diperbarui_pada'] = Variable<DateTime>(diperbaruiPada);
    return map;
  }

  JadwalCompanion toCompanion(bool nullToAbsent) {
    return JadwalCompanion(
      id: Value(id),
      jam: Value(jam),
      zonaWaktu: Value(zonaWaktu),
      tanggalMulai: Value(tanggalMulai),
      tanggalSelesai: tanggalSelesai == null && nullToAbsent
          ? const Value.absent()
          : Value(tanggalSelesai),
      hariMinggu: hariMinggu == null && nullToAbsent
          ? const Value.absent()
          : Value(hariMinggu),
      dihapusPada: dihapusPada == null && nullToAbsent
          ? const Value.absent()
          : Value(dihapusPada),
      dibuatPada: Value(dibuatPada),
      diperbaruiPada: Value(diperbaruiPada),
    );
  }

  factory JadwalData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return JadwalData(
      id: serializer.fromJson<String>(json['id']),
      jam: serializer.fromJson<String>(json['jam']),
      zonaWaktu: serializer.fromJson<String>(json['zonaWaktu']),
      tanggalMulai: serializer.fromJson<String>(json['tanggalMulai']),
      tanggalSelesai: serializer.fromJson<String?>(json['tanggalSelesai']),
      hariMinggu: serializer.fromJson<int?>(json['hariMinggu']),
      dihapusPada: serializer.fromJson<DateTime?>(json['dihapusPada']),
      dibuatPada: serializer.fromJson<DateTime>(json['dibuatPada']),
      diperbaruiPada: serializer.fromJson<DateTime>(json['diperbaruiPada']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'jam': serializer.toJson<String>(jam),
      'zonaWaktu': serializer.toJson<String>(zonaWaktu),
      'tanggalMulai': serializer.toJson<String>(tanggalMulai),
      'tanggalSelesai': serializer.toJson<String?>(tanggalSelesai),
      'hariMinggu': serializer.toJson<int?>(hariMinggu),
      'dihapusPada': serializer.toJson<DateTime?>(dihapusPada),
      'dibuatPada': serializer.toJson<DateTime>(dibuatPada),
      'diperbaruiPada': serializer.toJson<DateTime>(diperbaruiPada),
    };
  }

  JadwalData copyWith({
    String? id,
    String? jam,
    String? zonaWaktu,
    String? tanggalMulai,
    Value<String?> tanggalSelesai = const Value.absent(),
    Value<int?> hariMinggu = const Value.absent(),
    Value<DateTime?> dihapusPada = const Value.absent(),
    DateTime? dibuatPada,
    DateTime? diperbaruiPada,
  }) => JadwalData(
    id: id ?? this.id,
    jam: jam ?? this.jam,
    zonaWaktu: zonaWaktu ?? this.zonaWaktu,
    tanggalMulai: tanggalMulai ?? this.tanggalMulai,
    tanggalSelesai: tanggalSelesai.present
        ? tanggalSelesai.value
        : this.tanggalSelesai,
    hariMinggu: hariMinggu.present ? hariMinggu.value : this.hariMinggu,
    dihapusPada: dihapusPada.present ? dihapusPada.value : this.dihapusPada,
    dibuatPada: dibuatPada ?? this.dibuatPada,
    diperbaruiPada: diperbaruiPada ?? this.diperbaruiPada,
  );
  JadwalData copyWithCompanion(JadwalCompanion data) {
    return JadwalData(
      id: data.id.present ? data.id.value : this.id,
      jam: data.jam.present ? data.jam.value : this.jam,
      zonaWaktu: data.zonaWaktu.present ? data.zonaWaktu.value : this.zonaWaktu,
      tanggalMulai: data.tanggalMulai.present
          ? data.tanggalMulai.value
          : this.tanggalMulai,
      tanggalSelesai: data.tanggalSelesai.present
          ? data.tanggalSelesai.value
          : this.tanggalSelesai,
      hariMinggu: data.hariMinggu.present
          ? data.hariMinggu.value
          : this.hariMinggu,
      dihapusPada: data.dihapusPada.present
          ? data.dihapusPada.value
          : this.dihapusPada,
      dibuatPada: data.dibuatPada.present
          ? data.dibuatPada.value
          : this.dibuatPada,
      diperbaruiPada: data.diperbaruiPada.present
          ? data.diperbaruiPada.value
          : this.diperbaruiPada,
    );
  }

  @override
  String toString() {
    return (StringBuffer('JadwalData(')
          ..write('id: $id, ')
          ..write('jam: $jam, ')
          ..write('zonaWaktu: $zonaWaktu, ')
          ..write('tanggalMulai: $tanggalMulai, ')
          ..write('tanggalSelesai: $tanggalSelesai, ')
          ..write('hariMinggu: $hariMinggu, ')
          ..write('dihapusPada: $dihapusPada, ')
          ..write('dibuatPada: $dibuatPada, ')
          ..write('diperbaruiPada: $diperbaruiPada')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    jam,
    zonaWaktu,
    tanggalMulai,
    tanggalSelesai,
    hariMinggu,
    dihapusPada,
    dibuatPada,
    diperbaruiPada,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JadwalData &&
          other.id == this.id &&
          other.jam == this.jam &&
          other.zonaWaktu == this.zonaWaktu &&
          other.tanggalMulai == this.tanggalMulai &&
          other.tanggalSelesai == this.tanggalSelesai &&
          other.hariMinggu == this.hariMinggu &&
          other.dihapusPada == this.dihapusPada &&
          other.dibuatPada == this.dibuatPada &&
          other.diperbaruiPada == this.diperbaruiPada);
}

class JadwalCompanion extends UpdateCompanion<JadwalData> {
  final Value<String> id;
  final Value<String> jam;
  final Value<String> zonaWaktu;
  final Value<String> tanggalMulai;
  final Value<String?> tanggalSelesai;
  final Value<int?> hariMinggu;
  final Value<DateTime?> dihapusPada;
  final Value<DateTime> dibuatPada;
  final Value<DateTime> diperbaruiPada;
  final Value<int> rowid;
  const JadwalCompanion({
    this.id = const Value.absent(),
    this.jam = const Value.absent(),
    this.zonaWaktu = const Value.absent(),
    this.tanggalMulai = const Value.absent(),
    this.tanggalSelesai = const Value.absent(),
    this.hariMinggu = const Value.absent(),
    this.dihapusPada = const Value.absent(),
    this.dibuatPada = const Value.absent(),
    this.diperbaruiPada = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  JadwalCompanion.insert({
    required String id,
    required String jam,
    this.zonaWaktu = const Value.absent(),
    required String tanggalMulai,
    this.tanggalSelesai = const Value.absent(),
    this.hariMinggu = const Value.absent(),
    this.dihapusPada = const Value.absent(),
    required DateTime dibuatPada,
    required DateTime diperbaruiPada,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       jam = Value(jam),
       tanggalMulai = Value(tanggalMulai),
       dibuatPada = Value(dibuatPada),
       diperbaruiPada = Value(diperbaruiPada);
  static Insertable<JadwalData> custom({
    Expression<String>? id,
    Expression<String>? jam,
    Expression<String>? zonaWaktu,
    Expression<String>? tanggalMulai,
    Expression<String>? tanggalSelesai,
    Expression<int>? hariMinggu,
    Expression<DateTime>? dihapusPada,
    Expression<DateTime>? dibuatPada,
    Expression<DateTime>? diperbaruiPada,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (jam != null) 'jam': jam,
      if (zonaWaktu != null) 'zona_waktu': zonaWaktu,
      if (tanggalMulai != null) 'tanggal_mulai': tanggalMulai,
      if (tanggalSelesai != null) 'tanggal_selesai': tanggalSelesai,
      if (hariMinggu != null) 'hari_minggu': hariMinggu,
      if (dihapusPada != null) 'dihapus_pada': dihapusPada,
      if (dibuatPada != null) 'dibuat_pada': dibuatPada,
      if (diperbaruiPada != null) 'diperbarui_pada': diperbaruiPada,
      if (rowid != null) 'rowid': rowid,
    });
  }

  JadwalCompanion copyWith({
    Value<String>? id,
    Value<String>? jam,
    Value<String>? zonaWaktu,
    Value<String>? tanggalMulai,
    Value<String?>? tanggalSelesai,
    Value<int?>? hariMinggu,
    Value<DateTime?>? dihapusPada,
    Value<DateTime>? dibuatPada,
    Value<DateTime>? diperbaruiPada,
    Value<int>? rowid,
  }) {
    return JadwalCompanion(
      id: id ?? this.id,
      jam: jam ?? this.jam,
      zonaWaktu: zonaWaktu ?? this.zonaWaktu,
      tanggalMulai: tanggalMulai ?? this.tanggalMulai,
      tanggalSelesai: tanggalSelesai ?? this.tanggalSelesai,
      hariMinggu: hariMinggu ?? this.hariMinggu,
      dihapusPada: dihapusPada ?? this.dihapusPada,
      dibuatPada: dibuatPada ?? this.dibuatPada,
      diperbaruiPada: diperbaruiPada ?? this.diperbaruiPada,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (jam.present) {
      map['jam'] = Variable<String>(jam.value);
    }
    if (zonaWaktu.present) {
      map['zona_waktu'] = Variable<String>(zonaWaktu.value);
    }
    if (tanggalMulai.present) {
      map['tanggal_mulai'] = Variable<String>(tanggalMulai.value);
    }
    if (tanggalSelesai.present) {
      map['tanggal_selesai'] = Variable<String>(tanggalSelesai.value);
    }
    if (hariMinggu.present) {
      map['hari_minggu'] = Variable<int>(hariMinggu.value);
    }
    if (dihapusPada.present) {
      map['dihapus_pada'] = Variable<DateTime>(dihapusPada.value);
    }
    if (dibuatPada.present) {
      map['dibuat_pada'] = Variable<DateTime>(dibuatPada.value);
    }
    if (diperbaruiPada.present) {
      map['diperbarui_pada'] = Variable<DateTime>(diperbaruiPada.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JadwalCompanion(')
          ..write('id: $id, ')
          ..write('jam: $jam, ')
          ..write('zonaWaktu: $zonaWaktu, ')
          ..write('tanggalMulai: $tanggalMulai, ')
          ..write('tanggalSelesai: $tanggalSelesai, ')
          ..write('hariMinggu: $hariMinggu, ')
          ..write('dihapusPada: $dihapusPada, ')
          ..write('dibuatPada: $dibuatPada, ')
          ..write('diperbaruiPada: $diperbaruiPada, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LogMinumTable extends LogMinum
    with TableInfo<$LogMinumTable, LogMinumData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LogMinumTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jadwalIdMeta = const VerificationMeta(
    'jadwalId',
  );
  @override
  late final GeneratedColumn<String> jadwalId = GeneratedColumn<String>(
    'jadwal_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES jadwal (id)',
    ),
  );
  static const VerificationMeta _tanggalTerjadwalMeta = const VerificationMeta(
    'tanggalTerjadwal',
  );
  @override
  late final GeneratedColumn<String> tanggalTerjadwal = GeneratedColumn<String>(
    'tanggal_terjadwal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    check: () => status.isIn(const ['diminum', 'dilewati']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jumlahTundaMeta = const VerificationMeta(
    'jumlahTunda',
  );
  @override
  late final GeneratedColumn<int> jumlahTunda = GeneratedColumn<int>(
    'jumlah_tunda',
    aliasedName,
    false,
    check: () => ComparableExpr(jumlahTunda).isBetweenValues(0, 3),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _dikonfirmasiPadaMeta = const VerificationMeta(
    'dikonfirmasiPada',
  );
  @override
  late final GeneratedColumn<DateTime> dikonfirmasiPada =
      GeneratedColumn<DateTime>(
        'dikonfirmasi_pada',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    jadwalId,
    tanggalTerjadwal,
    status,
    jumlahTunda,
    dikonfirmasiPada,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'log_minum';
  @override
  VerificationContext validateIntegrity(
    Insertable<LogMinumData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('jadwal_id')) {
      context.handle(
        _jadwalIdMeta,
        jadwalId.isAcceptableOrUnknown(data['jadwal_id']!, _jadwalIdMeta),
      );
    } else if (isInserting) {
      context.missing(_jadwalIdMeta);
    }
    if (data.containsKey('tanggal_terjadwal')) {
      context.handle(
        _tanggalTerjadwalMeta,
        tanggalTerjadwal.isAcceptableOrUnknown(
          data['tanggal_terjadwal']!,
          _tanggalTerjadwalMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_tanggalTerjadwalMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('jumlah_tunda')) {
      context.handle(
        _jumlahTundaMeta,
        jumlahTunda.isAcceptableOrUnknown(
          data['jumlah_tunda']!,
          _jumlahTundaMeta,
        ),
      );
    }
    if (data.containsKey('dikonfirmasi_pada')) {
      context.handle(
        _dikonfirmasiPadaMeta,
        dikonfirmasiPada.isAcceptableOrUnknown(
          data['dikonfirmasi_pada']!,
          _dikonfirmasiPadaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dikonfirmasiPadaMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {jadwalId, tanggalTerjadwal},
  ];
  @override
  LogMinumData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LogMinumData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      jadwalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}jadwal_id'],
      )!,
      tanggalTerjadwal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tanggal_terjadwal'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      jumlahTunda: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}jumlah_tunda'],
      )!,
      dikonfirmasiPada: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}dikonfirmasi_pada'],
      )!,
    );
  }

  @override
  $LogMinumTable createAlias(String alias) {
    return $LogMinumTable(attachedDatabase, alias);
  }
}

class LogMinumData extends DataClass implements Insertable<LogMinumData> {
  final String id;
  final String jadwalId;
  final String tanggalTerjadwal;
  final String status;
  final int jumlahTunda;
  final DateTime dikonfirmasiPada;
  const LogMinumData({
    required this.id,
    required this.jadwalId,
    required this.tanggalTerjadwal,
    required this.status,
    required this.jumlahTunda,
    required this.dikonfirmasiPada,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['jadwal_id'] = Variable<String>(jadwalId);
    map['tanggal_terjadwal'] = Variable<String>(tanggalTerjadwal);
    map['status'] = Variable<String>(status);
    map['jumlah_tunda'] = Variable<int>(jumlahTunda);
    map['dikonfirmasi_pada'] = Variable<DateTime>(dikonfirmasiPada);
    return map;
  }

  LogMinumCompanion toCompanion(bool nullToAbsent) {
    return LogMinumCompanion(
      id: Value(id),
      jadwalId: Value(jadwalId),
      tanggalTerjadwal: Value(tanggalTerjadwal),
      status: Value(status),
      jumlahTunda: Value(jumlahTunda),
      dikonfirmasiPada: Value(dikonfirmasiPada),
    );
  }

  factory LogMinumData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LogMinumData(
      id: serializer.fromJson<String>(json['id']),
      jadwalId: serializer.fromJson<String>(json['jadwalId']),
      tanggalTerjadwal: serializer.fromJson<String>(json['tanggalTerjadwal']),
      status: serializer.fromJson<String>(json['status']),
      jumlahTunda: serializer.fromJson<int>(json['jumlahTunda']),
      dikonfirmasiPada: serializer.fromJson<DateTime>(json['dikonfirmasiPada']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'jadwalId': serializer.toJson<String>(jadwalId),
      'tanggalTerjadwal': serializer.toJson<String>(tanggalTerjadwal),
      'status': serializer.toJson<String>(status),
      'jumlahTunda': serializer.toJson<int>(jumlahTunda),
      'dikonfirmasiPada': serializer.toJson<DateTime>(dikonfirmasiPada),
    };
  }

  LogMinumData copyWith({
    String? id,
    String? jadwalId,
    String? tanggalTerjadwal,
    String? status,
    int? jumlahTunda,
    DateTime? dikonfirmasiPada,
  }) => LogMinumData(
    id: id ?? this.id,
    jadwalId: jadwalId ?? this.jadwalId,
    tanggalTerjadwal: tanggalTerjadwal ?? this.tanggalTerjadwal,
    status: status ?? this.status,
    jumlahTunda: jumlahTunda ?? this.jumlahTunda,
    dikonfirmasiPada: dikonfirmasiPada ?? this.dikonfirmasiPada,
  );
  LogMinumData copyWithCompanion(LogMinumCompanion data) {
    return LogMinumData(
      id: data.id.present ? data.id.value : this.id,
      jadwalId: data.jadwalId.present ? data.jadwalId.value : this.jadwalId,
      tanggalTerjadwal: data.tanggalTerjadwal.present
          ? data.tanggalTerjadwal.value
          : this.tanggalTerjadwal,
      status: data.status.present ? data.status.value : this.status,
      jumlahTunda: data.jumlahTunda.present
          ? data.jumlahTunda.value
          : this.jumlahTunda,
      dikonfirmasiPada: data.dikonfirmasiPada.present
          ? data.dikonfirmasiPada.value
          : this.dikonfirmasiPada,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LogMinumData(')
          ..write('id: $id, ')
          ..write('jadwalId: $jadwalId, ')
          ..write('tanggalTerjadwal: $tanggalTerjadwal, ')
          ..write('status: $status, ')
          ..write('jumlahTunda: $jumlahTunda, ')
          ..write('dikonfirmasiPada: $dikonfirmasiPada')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    jadwalId,
    tanggalTerjadwal,
    status,
    jumlahTunda,
    dikonfirmasiPada,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LogMinumData &&
          other.id == this.id &&
          other.jadwalId == this.jadwalId &&
          other.tanggalTerjadwal == this.tanggalTerjadwal &&
          other.status == this.status &&
          other.jumlahTunda == this.jumlahTunda &&
          other.dikonfirmasiPada == this.dikonfirmasiPada);
}

class LogMinumCompanion extends UpdateCompanion<LogMinumData> {
  final Value<String> id;
  final Value<String> jadwalId;
  final Value<String> tanggalTerjadwal;
  final Value<String> status;
  final Value<int> jumlahTunda;
  final Value<DateTime> dikonfirmasiPada;
  final Value<int> rowid;
  const LogMinumCompanion({
    this.id = const Value.absent(),
    this.jadwalId = const Value.absent(),
    this.tanggalTerjadwal = const Value.absent(),
    this.status = const Value.absent(),
    this.jumlahTunda = const Value.absent(),
    this.dikonfirmasiPada = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LogMinumCompanion.insert({
    required String id,
    required String jadwalId,
    required String tanggalTerjadwal,
    required String status,
    this.jumlahTunda = const Value.absent(),
    required DateTime dikonfirmasiPada,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       jadwalId = Value(jadwalId),
       tanggalTerjadwal = Value(tanggalTerjadwal),
       status = Value(status),
       dikonfirmasiPada = Value(dikonfirmasiPada);
  static Insertable<LogMinumData> custom({
    Expression<String>? id,
    Expression<String>? jadwalId,
    Expression<String>? tanggalTerjadwal,
    Expression<String>? status,
    Expression<int>? jumlahTunda,
    Expression<DateTime>? dikonfirmasiPada,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (jadwalId != null) 'jadwal_id': jadwalId,
      if (tanggalTerjadwal != null) 'tanggal_terjadwal': tanggalTerjadwal,
      if (status != null) 'status': status,
      if (jumlahTunda != null) 'jumlah_tunda': jumlahTunda,
      if (dikonfirmasiPada != null) 'dikonfirmasi_pada': dikonfirmasiPada,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LogMinumCompanion copyWith({
    Value<String>? id,
    Value<String>? jadwalId,
    Value<String>? tanggalTerjadwal,
    Value<String>? status,
    Value<int>? jumlahTunda,
    Value<DateTime>? dikonfirmasiPada,
    Value<int>? rowid,
  }) {
    return LogMinumCompanion(
      id: id ?? this.id,
      jadwalId: jadwalId ?? this.jadwalId,
      tanggalTerjadwal: tanggalTerjadwal ?? this.tanggalTerjadwal,
      status: status ?? this.status,
      jumlahTunda: jumlahTunda ?? this.jumlahTunda,
      dikonfirmasiPada: dikonfirmasiPada ?? this.dikonfirmasiPada,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (jadwalId.present) {
      map['jadwal_id'] = Variable<String>(jadwalId.value);
    }
    if (tanggalTerjadwal.present) {
      map['tanggal_terjadwal'] = Variable<String>(tanggalTerjadwal.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (jumlahTunda.present) {
      map['jumlah_tunda'] = Variable<int>(jumlahTunda.value);
    }
    if (dikonfirmasiPada.present) {
      map['dikonfirmasi_pada'] = Variable<DateTime>(dikonfirmasiPada.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LogMinumCompanion(')
          ..write('id: $id, ')
          ..write('jadwalId: $jadwalId, ')
          ..write('tanggalTerjadwal: $tanggalTerjadwal, ')
          ..write('status: $status, ')
          ..write('jumlahTunda: $jumlahTunda, ')
          ..write('dikonfirmasiPada: $dikonfirmasiPada, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TundaTable extends Tunda with TableInfo<$TundaTable, TundaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TundaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _jadwalIdMeta = const VerificationMeta(
    'jadwalId',
  );
  @override
  late final GeneratedColumn<String> jadwalId = GeneratedColumn<String>(
    'jadwal_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES jadwal (id)',
    ),
  );
  static const VerificationMeta _tanggalTerjadwalMeta = const VerificationMeta(
    'tanggalTerjadwal',
  );
  @override
  late final GeneratedColumn<String> tanggalTerjadwal = GeneratedColumn<String>(
    'tanggal_terjadwal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jumlahTundaMeta = const VerificationMeta(
    'jumlahTunda',
  );
  @override
  late final GeneratedColumn<int> jumlahTunda = GeneratedColumn<int>(
    'jumlah_tunda',
    aliasedName,
    false,
    check: () => ComparableExpr(jumlahTunda).isBetweenValues(0, 3),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    jadwalId,
    tanggalTerjadwal,
    jumlahTunda,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tunda';
  @override
  VerificationContext validateIntegrity(
    Insertable<TundaData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('jadwal_id')) {
      context.handle(
        _jadwalIdMeta,
        jadwalId.isAcceptableOrUnknown(data['jadwal_id']!, _jadwalIdMeta),
      );
    } else if (isInserting) {
      context.missing(_jadwalIdMeta);
    }
    if (data.containsKey('tanggal_terjadwal')) {
      context.handle(
        _tanggalTerjadwalMeta,
        tanggalTerjadwal.isAcceptableOrUnknown(
          data['tanggal_terjadwal']!,
          _tanggalTerjadwalMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_tanggalTerjadwalMeta);
    }
    if (data.containsKey('jumlah_tunda')) {
      context.handle(
        _jumlahTundaMeta,
        jumlahTunda.isAcceptableOrUnknown(
          data['jumlah_tunda']!,
          _jumlahTundaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_jumlahTundaMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {jadwalId, tanggalTerjadwal};
  @override
  TundaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TundaData(
      jadwalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}jadwal_id'],
      )!,
      tanggalTerjadwal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tanggal_terjadwal'],
      )!,
      jumlahTunda: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}jumlah_tunda'],
      )!,
    );
  }

  @override
  $TundaTable createAlias(String alias) {
    return $TundaTable(attachedDatabase, alias);
  }
}

class TundaData extends DataClass implements Insertable<TundaData> {
  final String jadwalId;
  final String tanggalTerjadwal;
  final int jumlahTunda;
  const TundaData({
    required this.jadwalId,
    required this.tanggalTerjadwal,
    required this.jumlahTunda,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['jadwal_id'] = Variable<String>(jadwalId);
    map['tanggal_terjadwal'] = Variable<String>(tanggalTerjadwal);
    map['jumlah_tunda'] = Variable<int>(jumlahTunda);
    return map;
  }

  TundaCompanion toCompanion(bool nullToAbsent) {
    return TundaCompanion(
      jadwalId: Value(jadwalId),
      tanggalTerjadwal: Value(tanggalTerjadwal),
      jumlahTunda: Value(jumlahTunda),
    );
  }

  factory TundaData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TundaData(
      jadwalId: serializer.fromJson<String>(json['jadwalId']),
      tanggalTerjadwal: serializer.fromJson<String>(json['tanggalTerjadwal']),
      jumlahTunda: serializer.fromJson<int>(json['jumlahTunda']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'jadwalId': serializer.toJson<String>(jadwalId),
      'tanggalTerjadwal': serializer.toJson<String>(tanggalTerjadwal),
      'jumlahTunda': serializer.toJson<int>(jumlahTunda),
    };
  }

  TundaData copyWith({
    String? jadwalId,
    String? tanggalTerjadwal,
    int? jumlahTunda,
  }) => TundaData(
    jadwalId: jadwalId ?? this.jadwalId,
    tanggalTerjadwal: tanggalTerjadwal ?? this.tanggalTerjadwal,
    jumlahTunda: jumlahTunda ?? this.jumlahTunda,
  );
  TundaData copyWithCompanion(TundaCompanion data) {
    return TundaData(
      jadwalId: data.jadwalId.present ? data.jadwalId.value : this.jadwalId,
      tanggalTerjadwal: data.tanggalTerjadwal.present
          ? data.tanggalTerjadwal.value
          : this.tanggalTerjadwal,
      jumlahTunda: data.jumlahTunda.present
          ? data.jumlahTunda.value
          : this.jumlahTunda,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TundaData(')
          ..write('jadwalId: $jadwalId, ')
          ..write('tanggalTerjadwal: $tanggalTerjadwal, ')
          ..write('jumlahTunda: $jumlahTunda')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(jadwalId, tanggalTerjadwal, jumlahTunda);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TundaData &&
          other.jadwalId == this.jadwalId &&
          other.tanggalTerjadwal == this.tanggalTerjadwal &&
          other.jumlahTunda == this.jumlahTunda);
}

class TundaCompanion extends UpdateCompanion<TundaData> {
  final Value<String> jadwalId;
  final Value<String> tanggalTerjadwal;
  final Value<int> jumlahTunda;
  final Value<int> rowid;
  const TundaCompanion({
    this.jadwalId = const Value.absent(),
    this.tanggalTerjadwal = const Value.absent(),
    this.jumlahTunda = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TundaCompanion.insert({
    required String jadwalId,
    required String tanggalTerjadwal,
    required int jumlahTunda,
    this.rowid = const Value.absent(),
  }) : jadwalId = Value(jadwalId),
       tanggalTerjadwal = Value(tanggalTerjadwal),
       jumlahTunda = Value(jumlahTunda);
  static Insertable<TundaData> custom({
    Expression<String>? jadwalId,
    Expression<String>? tanggalTerjadwal,
    Expression<int>? jumlahTunda,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (jadwalId != null) 'jadwal_id': jadwalId,
      if (tanggalTerjadwal != null) 'tanggal_terjadwal': tanggalTerjadwal,
      if (jumlahTunda != null) 'jumlah_tunda': jumlahTunda,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TundaCompanion copyWith({
    Value<String>? jadwalId,
    Value<String>? tanggalTerjadwal,
    Value<int>? jumlahTunda,
    Value<int>? rowid,
  }) {
    return TundaCompanion(
      jadwalId: jadwalId ?? this.jadwalId,
      tanggalTerjadwal: tanggalTerjadwal ?? this.tanggalTerjadwal,
      jumlahTunda: jumlahTunda ?? this.jumlahTunda,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (jadwalId.present) {
      map['jadwal_id'] = Variable<String>(jadwalId.value);
    }
    if (tanggalTerjadwal.present) {
      map['tanggal_terjadwal'] = Variable<String>(tanggalTerjadwal.value);
    }
    if (jumlahTunda.present) {
      map['jumlah_tunda'] = Variable<int>(jumlahTunda.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TundaCompanion(')
          ..write('jadwalId: $jadwalId, ')
          ..write('tanggalTerjadwal: $tanggalTerjadwal, ')
          ..write('jumlahTunda: $jumlahTunda, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AntreanKirimTable extends AntreanKirim
    with TableInfo<$AntreanKirimTable, AntreanKirimData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AntreanKirimTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _jenisMeta = const VerificationMeta('jenis');
  @override
  late final GeneratedColumn<String> jenis = GeneratedColumn<String>(
    'jenis',
    aliasedName,
    false,
    check: () =>
        jenis.isIn(const ['jadwal', 'log_minum', 'periode_haid', 'profil']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataIdMeta = const VerificationMeta('dataId');
  @override
  late final GeneratedColumn<String> dataId = GeneratedColumn<String>(
    'data_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dibuatPadaMeta = const VerificationMeta(
    'dibuatPada',
  );
  @override
  late final GeneratedColumn<DateTime> dibuatPada = GeneratedColumn<DateTime>(
    'dibuat_pada',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _alasanDitolakMeta = const VerificationMeta(
    'alasanDitolak',
  );
  @override
  late final GeneratedColumn<String> alasanDitolak = GeneratedColumn<String>(
    'alasan_ditolak',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _jumlahDitolakMeta = const VerificationMeta(
    'jumlahDitolak',
  );
  @override
  late final GeneratedColumn<int> jumlahDitolak = GeneratedColumn<int>(
    'jumlah_ditolak',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _ditolakPadaMeta = const VerificationMeta(
    'ditolakPada',
  );
  @override
  late final GeneratedColumn<DateTime> ditolakPada = GeneratedColumn<DateTime>(
    'ditolak_pada',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    jenis,
    dataId,
    dibuatPada,
    alasanDitolak,
    jumlahDitolak,
    ditolakPada,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'antrean_kirim';
  @override
  VerificationContext validateIntegrity(
    Insertable<AntreanKirimData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('jenis')) {
      context.handle(
        _jenisMeta,
        jenis.isAcceptableOrUnknown(data['jenis']!, _jenisMeta),
      );
    } else if (isInserting) {
      context.missing(_jenisMeta);
    }
    if (data.containsKey('data_id')) {
      context.handle(
        _dataIdMeta,
        dataId.isAcceptableOrUnknown(data['data_id']!, _dataIdMeta),
      );
    } else if (isInserting) {
      context.missing(_dataIdMeta);
    }
    if (data.containsKey('dibuat_pada')) {
      context.handle(
        _dibuatPadaMeta,
        dibuatPada.isAcceptableOrUnknown(data['dibuat_pada']!, _dibuatPadaMeta),
      );
    } else if (isInserting) {
      context.missing(_dibuatPadaMeta);
    }
    if (data.containsKey('alasan_ditolak')) {
      context.handle(
        _alasanDitolakMeta,
        alasanDitolak.isAcceptableOrUnknown(
          data['alasan_ditolak']!,
          _alasanDitolakMeta,
        ),
      );
    }
    if (data.containsKey('jumlah_ditolak')) {
      context.handle(
        _jumlahDitolakMeta,
        jumlahDitolak.isAcceptableOrUnknown(
          data['jumlah_ditolak']!,
          _jumlahDitolakMeta,
        ),
      );
    }
    if (data.containsKey('ditolak_pada')) {
      context.handle(
        _ditolakPadaMeta,
        ditolakPada.isAcceptableOrUnknown(
          data['ditolak_pada']!,
          _ditolakPadaMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AntreanKirimData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AntreanKirimData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      jenis: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}jenis'],
      )!,
      dataId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}data_id'],
      )!,
      dibuatPada: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}dibuat_pada'],
      )!,
      alasanDitolak: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alasan_ditolak'],
      ),
      jumlahDitolak: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}jumlah_ditolak'],
      )!,
      ditolakPada: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ditolak_pada'],
      ),
    );
  }

  @override
  $AntreanKirimTable createAlias(String alias) {
    return $AntreanKirimTable(attachedDatabase, alias);
  }
}

class AntreanKirimData extends DataClass
    implements Insertable<AntreanKirimData> {
  final int id;

  /// `jadwal`, `log_minum`, `periode_haid`, atau `profil`.
  final String jenis;
  final String dataId;
  final DateTime dibuatPada;

  /// Alasan dari daftar `ditolak` balasan /sinkron terakhir untuk entri ini.
  /// Kosong bila belum pernah ditolak.
  final String? alasanDitolak;

  /// Berapa kali entri ini ditolak server. Dipakai untuk berhenti mengirim
  /// ulang alasan yang mungkin sementara.
  final int jumlahDitolak;

  /// Kapan terakhir ditolak (UTC), untuk jeda sebelum dicoba lagi.
  final DateTime? ditolakPada;
  const AntreanKirimData({
    required this.id,
    required this.jenis,
    required this.dataId,
    required this.dibuatPada,
    this.alasanDitolak,
    required this.jumlahDitolak,
    this.ditolakPada,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['jenis'] = Variable<String>(jenis);
    map['data_id'] = Variable<String>(dataId);
    map['dibuat_pada'] = Variable<DateTime>(dibuatPada);
    if (!nullToAbsent || alasanDitolak != null) {
      map['alasan_ditolak'] = Variable<String>(alasanDitolak);
    }
    map['jumlah_ditolak'] = Variable<int>(jumlahDitolak);
    if (!nullToAbsent || ditolakPada != null) {
      map['ditolak_pada'] = Variable<DateTime>(ditolakPada);
    }
    return map;
  }

  AntreanKirimCompanion toCompanion(bool nullToAbsent) {
    return AntreanKirimCompanion(
      id: Value(id),
      jenis: Value(jenis),
      dataId: Value(dataId),
      dibuatPada: Value(dibuatPada),
      alasanDitolak: alasanDitolak == null && nullToAbsent
          ? const Value.absent()
          : Value(alasanDitolak),
      jumlahDitolak: Value(jumlahDitolak),
      ditolakPada: ditolakPada == null && nullToAbsent
          ? const Value.absent()
          : Value(ditolakPada),
    );
  }

  factory AntreanKirimData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AntreanKirimData(
      id: serializer.fromJson<int>(json['id']),
      jenis: serializer.fromJson<String>(json['jenis']),
      dataId: serializer.fromJson<String>(json['dataId']),
      dibuatPada: serializer.fromJson<DateTime>(json['dibuatPada']),
      alasanDitolak: serializer.fromJson<String?>(json['alasanDitolak']),
      jumlahDitolak: serializer.fromJson<int>(json['jumlahDitolak']),
      ditolakPada: serializer.fromJson<DateTime?>(json['ditolakPada']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'jenis': serializer.toJson<String>(jenis),
      'dataId': serializer.toJson<String>(dataId),
      'dibuatPada': serializer.toJson<DateTime>(dibuatPada),
      'alasanDitolak': serializer.toJson<String?>(alasanDitolak),
      'jumlahDitolak': serializer.toJson<int>(jumlahDitolak),
      'ditolakPada': serializer.toJson<DateTime?>(ditolakPada),
    };
  }

  AntreanKirimData copyWith({
    int? id,
    String? jenis,
    String? dataId,
    DateTime? dibuatPada,
    Value<String?> alasanDitolak = const Value.absent(),
    int? jumlahDitolak,
    Value<DateTime?> ditolakPada = const Value.absent(),
  }) => AntreanKirimData(
    id: id ?? this.id,
    jenis: jenis ?? this.jenis,
    dataId: dataId ?? this.dataId,
    dibuatPada: dibuatPada ?? this.dibuatPada,
    alasanDitolak: alasanDitolak.present
        ? alasanDitolak.value
        : this.alasanDitolak,
    jumlahDitolak: jumlahDitolak ?? this.jumlahDitolak,
    ditolakPada: ditolakPada.present ? ditolakPada.value : this.ditolakPada,
  );
  AntreanKirimData copyWithCompanion(AntreanKirimCompanion data) {
    return AntreanKirimData(
      id: data.id.present ? data.id.value : this.id,
      jenis: data.jenis.present ? data.jenis.value : this.jenis,
      dataId: data.dataId.present ? data.dataId.value : this.dataId,
      dibuatPada: data.dibuatPada.present
          ? data.dibuatPada.value
          : this.dibuatPada,
      alasanDitolak: data.alasanDitolak.present
          ? data.alasanDitolak.value
          : this.alasanDitolak,
      jumlahDitolak: data.jumlahDitolak.present
          ? data.jumlahDitolak.value
          : this.jumlahDitolak,
      ditolakPada: data.ditolakPada.present
          ? data.ditolakPada.value
          : this.ditolakPada,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AntreanKirimData(')
          ..write('id: $id, ')
          ..write('jenis: $jenis, ')
          ..write('dataId: $dataId, ')
          ..write('dibuatPada: $dibuatPada, ')
          ..write('alasanDitolak: $alasanDitolak, ')
          ..write('jumlahDitolak: $jumlahDitolak, ')
          ..write('ditolakPada: $ditolakPada')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    jenis,
    dataId,
    dibuatPada,
    alasanDitolak,
    jumlahDitolak,
    ditolakPada,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AntreanKirimData &&
          other.id == this.id &&
          other.jenis == this.jenis &&
          other.dataId == this.dataId &&
          other.dibuatPada == this.dibuatPada &&
          other.alasanDitolak == this.alasanDitolak &&
          other.jumlahDitolak == this.jumlahDitolak &&
          other.ditolakPada == this.ditolakPada);
}

class AntreanKirimCompanion extends UpdateCompanion<AntreanKirimData> {
  final Value<int> id;
  final Value<String> jenis;
  final Value<String> dataId;
  final Value<DateTime> dibuatPada;
  final Value<String?> alasanDitolak;
  final Value<int> jumlahDitolak;
  final Value<DateTime?> ditolakPada;
  const AntreanKirimCompanion({
    this.id = const Value.absent(),
    this.jenis = const Value.absent(),
    this.dataId = const Value.absent(),
    this.dibuatPada = const Value.absent(),
    this.alasanDitolak = const Value.absent(),
    this.jumlahDitolak = const Value.absent(),
    this.ditolakPada = const Value.absent(),
  });
  AntreanKirimCompanion.insert({
    this.id = const Value.absent(),
    required String jenis,
    required String dataId,
    required DateTime dibuatPada,
    this.alasanDitolak = const Value.absent(),
    this.jumlahDitolak = const Value.absent(),
    this.ditolakPada = const Value.absent(),
  }) : jenis = Value(jenis),
       dataId = Value(dataId),
       dibuatPada = Value(dibuatPada);
  static Insertable<AntreanKirimData> custom({
    Expression<int>? id,
    Expression<String>? jenis,
    Expression<String>? dataId,
    Expression<DateTime>? dibuatPada,
    Expression<String>? alasanDitolak,
    Expression<int>? jumlahDitolak,
    Expression<DateTime>? ditolakPada,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (jenis != null) 'jenis': jenis,
      if (dataId != null) 'data_id': dataId,
      if (dibuatPada != null) 'dibuat_pada': dibuatPada,
      if (alasanDitolak != null) 'alasan_ditolak': alasanDitolak,
      if (jumlahDitolak != null) 'jumlah_ditolak': jumlahDitolak,
      if (ditolakPada != null) 'ditolak_pada': ditolakPada,
    });
  }

  AntreanKirimCompanion copyWith({
    Value<int>? id,
    Value<String>? jenis,
    Value<String>? dataId,
    Value<DateTime>? dibuatPada,
    Value<String?>? alasanDitolak,
    Value<int>? jumlahDitolak,
    Value<DateTime?>? ditolakPada,
  }) {
    return AntreanKirimCompanion(
      id: id ?? this.id,
      jenis: jenis ?? this.jenis,
      dataId: dataId ?? this.dataId,
      dibuatPada: dibuatPada ?? this.dibuatPada,
      alasanDitolak: alasanDitolak ?? this.alasanDitolak,
      jumlahDitolak: jumlahDitolak ?? this.jumlahDitolak,
      ditolakPada: ditolakPada ?? this.ditolakPada,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (jenis.present) {
      map['jenis'] = Variable<String>(jenis.value);
    }
    if (dataId.present) {
      map['data_id'] = Variable<String>(dataId.value);
    }
    if (dibuatPada.present) {
      map['dibuat_pada'] = Variable<DateTime>(dibuatPada.value);
    }
    if (alasanDitolak.present) {
      map['alasan_ditolak'] = Variable<String>(alasanDitolak.value);
    }
    if (jumlahDitolak.present) {
      map['jumlah_ditolak'] = Variable<int>(jumlahDitolak.value);
    }
    if (ditolakPada.present) {
      map['ditolak_pada'] = Variable<DateTime>(ditolakPada.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AntreanKirimCompanion(')
          ..write('id: $id, ')
          ..write('jenis: $jenis, ')
          ..write('dataId: $dataId, ')
          ..write('dibuatPada: $dibuatPada, ')
          ..write('alasanDitolak: $alasanDitolak, ')
          ..write('jumlahDitolak: $jumlahDitolak, ')
          ..write('ditolakPada: $ditolakPada')
          ..write(')'))
        .toString();
  }
}

class $PengaturanSinkronTable extends PengaturanSinkron
    with TableInfo<$PengaturanSinkronTable, PengaturanSinkronData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PengaturanSinkronTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    check: () => id.equals(1),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _sejakMeta = const VerificationMeta('sejak');
  @override
  late final GeneratedColumn<String> sejak = GeneratedColumn<String>(
    'sejak',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pemilikIdMeta = const VerificationMeta(
    'pemilikId',
  );
  @override
  late final GeneratedColumn<String> pemilikId = GeneratedColumn<String>(
    'pemilik_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _terakhirSinkronMeta = const VerificationMeta(
    'terakhirSinkron',
  );
  @override
  late final GeneratedColumn<DateTime> terakhirSinkron =
      GeneratedColumn<DateTime>(
        'terakhir_sinkron',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [id, sejak, pemilikId, terakhirSinkron];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pengaturan_sinkron';
  @override
  VerificationContext validateIntegrity(
    Insertable<PengaturanSinkronData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sejak')) {
      context.handle(
        _sejakMeta,
        sejak.isAcceptableOrUnknown(data['sejak']!, _sejakMeta),
      );
    }
    if (data.containsKey('pemilik_id')) {
      context.handle(
        _pemilikIdMeta,
        pemilikId.isAcceptableOrUnknown(data['pemilik_id']!, _pemilikIdMeta),
      );
    }
    if (data.containsKey('terakhir_sinkron')) {
      context.handle(
        _terakhirSinkronMeta,
        terakhirSinkron.isAcceptableOrUnknown(
          data['terakhir_sinkron']!,
          _terakhirSinkronMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PengaturanSinkronData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PengaturanSinkronData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sejak: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sejak'],
      ),
      pemilikId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pemilik_id'],
      ),
      terakhirSinkron: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}terakhir_sinkron'],
      ),
    );
  }

  @override
  $PengaturanSinkronTable createAlias(String alias) {
    return $PengaturanSinkronTable(attachedDatabase, alias);
  }
}

class PengaturanSinkronData extends DataClass
    implements Insertable<PengaturanSinkronData> {
  final int id;

  /// Nilai `waktu_server` dari sinkron sukses terakhir, disimpan apa adanya
  /// seperti yang dikirim server. Kosong sebelum sinkron pertama.
  final String? sejak;

  /// Id akun pemilik data di HP ini, diisi saat pertama kali masuk atau
  /// daftar. Akun lain tidak bisa masuk sebelum data dihapus.
  /// Tetap tersimpan setelah keluar.
  final String? pemilikId;

  /// Waktu HP saat sinkron terakhir berhasil (UTC), untuk ditampilkan.
  final DateTime? terakhirSinkron;
  const PengaturanSinkronData({
    required this.id,
    this.sejak,
    this.pemilikId,
    this.terakhirSinkron,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || sejak != null) {
      map['sejak'] = Variable<String>(sejak);
    }
    if (!nullToAbsent || pemilikId != null) {
      map['pemilik_id'] = Variable<String>(pemilikId);
    }
    if (!nullToAbsent || terakhirSinkron != null) {
      map['terakhir_sinkron'] = Variable<DateTime>(terakhirSinkron);
    }
    return map;
  }

  PengaturanSinkronCompanion toCompanion(bool nullToAbsent) {
    return PengaturanSinkronCompanion(
      id: Value(id),
      sejak: sejak == null && nullToAbsent
          ? const Value.absent()
          : Value(sejak),
      pemilikId: pemilikId == null && nullToAbsent
          ? const Value.absent()
          : Value(pemilikId),
      terakhirSinkron: terakhirSinkron == null && nullToAbsent
          ? const Value.absent()
          : Value(terakhirSinkron),
    );
  }

  factory PengaturanSinkronData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PengaturanSinkronData(
      id: serializer.fromJson<int>(json['id']),
      sejak: serializer.fromJson<String?>(json['sejak']),
      pemilikId: serializer.fromJson<String?>(json['pemilikId']),
      terakhirSinkron: serializer.fromJson<DateTime?>(json['terakhirSinkron']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sejak': serializer.toJson<String?>(sejak),
      'pemilikId': serializer.toJson<String?>(pemilikId),
      'terakhirSinkron': serializer.toJson<DateTime?>(terakhirSinkron),
    };
  }

  PengaturanSinkronData copyWith({
    int? id,
    Value<String?> sejak = const Value.absent(),
    Value<String?> pemilikId = const Value.absent(),
    Value<DateTime?> terakhirSinkron = const Value.absent(),
  }) => PengaturanSinkronData(
    id: id ?? this.id,
    sejak: sejak.present ? sejak.value : this.sejak,
    pemilikId: pemilikId.present ? pemilikId.value : this.pemilikId,
    terakhirSinkron: terakhirSinkron.present
        ? terakhirSinkron.value
        : this.terakhirSinkron,
  );
  PengaturanSinkronData copyWithCompanion(PengaturanSinkronCompanion data) {
    return PengaturanSinkronData(
      id: data.id.present ? data.id.value : this.id,
      sejak: data.sejak.present ? data.sejak.value : this.sejak,
      pemilikId: data.pemilikId.present ? data.pemilikId.value : this.pemilikId,
      terakhirSinkron: data.terakhirSinkron.present
          ? data.terakhirSinkron.value
          : this.terakhirSinkron,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PengaturanSinkronData(')
          ..write('id: $id, ')
          ..write('sejak: $sejak, ')
          ..write('pemilikId: $pemilikId, ')
          ..write('terakhirSinkron: $terakhirSinkron')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, sejak, pemilikId, terakhirSinkron);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PengaturanSinkronData &&
          other.id == this.id &&
          other.sejak == this.sejak &&
          other.pemilikId == this.pemilikId &&
          other.terakhirSinkron == this.terakhirSinkron);
}

class PengaturanSinkronCompanion
    extends UpdateCompanion<PengaturanSinkronData> {
  final Value<int> id;
  final Value<String?> sejak;
  final Value<String?> pemilikId;
  final Value<DateTime?> terakhirSinkron;
  const PengaturanSinkronCompanion({
    this.id = const Value.absent(),
    this.sejak = const Value.absent(),
    this.pemilikId = const Value.absent(),
    this.terakhirSinkron = const Value.absent(),
  });
  PengaturanSinkronCompanion.insert({
    this.id = const Value.absent(),
    this.sejak = const Value.absent(),
    this.pemilikId = const Value.absent(),
    this.terakhirSinkron = const Value.absent(),
  });
  static Insertable<PengaturanSinkronData> custom({
    Expression<int>? id,
    Expression<String>? sejak,
    Expression<String>? pemilikId,
    Expression<DateTime>? terakhirSinkron,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sejak != null) 'sejak': sejak,
      if (pemilikId != null) 'pemilik_id': pemilikId,
      if (terakhirSinkron != null) 'terakhir_sinkron': terakhirSinkron,
    });
  }

  PengaturanSinkronCompanion copyWith({
    Value<int>? id,
    Value<String?>? sejak,
    Value<String?>? pemilikId,
    Value<DateTime?>? terakhirSinkron,
  }) {
    return PengaturanSinkronCompanion(
      id: id ?? this.id,
      sejak: sejak ?? this.sejak,
      pemilikId: pemilikId ?? this.pemilikId,
      terakhirSinkron: terakhirSinkron ?? this.terakhirSinkron,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sejak.present) {
      map['sejak'] = Variable<String>(sejak.value);
    }
    if (pemilikId.present) {
      map['pemilik_id'] = Variable<String>(pemilikId.value);
    }
    if (terakhirSinkron.present) {
      map['terakhir_sinkron'] = Variable<DateTime>(terakhirSinkron.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PengaturanSinkronCompanion(')
          ..write('id: $id, ')
          ..write('sejak: $sejak, ')
          ..write('pemilikId: $pemilikId, ')
          ..write('terakhirSinkron: $terakhirSinkron')
          ..write(')'))
        .toString();
  }
}

class $KemajuanEdukasiTable extends KemajuanEdukasi
    with TableInfo<$KemajuanEdukasiTable, KemajuanEdukasiData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KemajuanEdukasiTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _penggunaIdMeta = const VerificationMeta(
    'penggunaId',
  );
  @override
  late final GeneratedColumn<String> penggunaId = GeneratedColumn<String>(
    'pengguna_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomorMateriMeta = const VerificationMeta(
    'nomorMateri',
  );
  @override
  late final GeneratedColumn<int> nomorMateri = GeneratedColumn<int>(
    'nomor_materi',
    aliasedName,
    false,
    check: () => ComparableExpr(nomorMateri).isBetweenValues(1, 6),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dibacaPadaMeta = const VerificationMeta(
    'dibacaPada',
  );
  @override
  late final GeneratedColumn<DateTime> dibacaPada = GeneratedColumn<DateTime>(
    'dibaca_pada',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nilaiTerbaikMeta = const VerificationMeta(
    'nilaiTerbaik',
  );
  @override
  late final GeneratedColumn<int> nilaiTerbaik = GeneratedColumn<int>(
    'nilai_terbaik',
    aliasedName,
    true,
    check: () => ComparableExpr(nilaiTerbaik).isBetweenValues(0, 3),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    penggunaId,
    nomorMateri,
    dibacaPada,
    nilaiTerbaik,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kemajuan_edukasi';
  @override
  VerificationContext validateIntegrity(
    Insertable<KemajuanEdukasiData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('pengguna_id')) {
      context.handle(
        _penggunaIdMeta,
        penggunaId.isAcceptableOrUnknown(data['pengguna_id']!, _penggunaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_penggunaIdMeta);
    }
    if (data.containsKey('nomor_materi')) {
      context.handle(
        _nomorMateriMeta,
        nomorMateri.isAcceptableOrUnknown(
          data['nomor_materi']!,
          _nomorMateriMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nomorMateriMeta);
    }
    if (data.containsKey('dibaca_pada')) {
      context.handle(
        _dibacaPadaMeta,
        dibacaPada.isAcceptableOrUnknown(data['dibaca_pada']!, _dibacaPadaMeta),
      );
    }
    if (data.containsKey('nilai_terbaik')) {
      context.handle(
        _nilaiTerbaikMeta,
        nilaiTerbaik.isAcceptableOrUnknown(
          data['nilai_terbaik']!,
          _nilaiTerbaikMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {penggunaId, nomorMateri};
  @override
  KemajuanEdukasiData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KemajuanEdukasiData(
      penggunaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pengguna_id'],
      )!,
      nomorMateri: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}nomor_materi'],
      )!,
      dibacaPada: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}dibaca_pada'],
      ),
      nilaiTerbaik: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}nilai_terbaik'],
      ),
    );
  }

  @override
  $KemajuanEdukasiTable createAlias(String alias) {
    return $KemajuanEdukasiTable(attachedDatabase, alias);
  }
}

class KemajuanEdukasiData extends DataClass
    implements Insertable<KemajuanEdukasiData> {
  final String penggunaId;

  /// Nomor materi 1 sampai 6 (sama dengan nomor kuisnya).
  final int nomorMateri;

  /// Kapan materi pertama kali selesai dibaca (UTC). Kosong bila belum.
  final DateTime? dibacaPada;

  /// Nilai terbaik kuis materi ini (0 sampai 3). Kosong bila belum pernah
  /// mengerjakan. Hanya pernah naik.
  final int? nilaiTerbaik;
  const KemajuanEdukasiData({
    required this.penggunaId,
    required this.nomorMateri,
    this.dibacaPada,
    this.nilaiTerbaik,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['pengguna_id'] = Variable<String>(penggunaId);
    map['nomor_materi'] = Variable<int>(nomorMateri);
    if (!nullToAbsent || dibacaPada != null) {
      map['dibaca_pada'] = Variable<DateTime>(dibacaPada);
    }
    if (!nullToAbsent || nilaiTerbaik != null) {
      map['nilai_terbaik'] = Variable<int>(nilaiTerbaik);
    }
    return map;
  }

  KemajuanEdukasiCompanion toCompanion(bool nullToAbsent) {
    return KemajuanEdukasiCompanion(
      penggunaId: Value(penggunaId),
      nomorMateri: Value(nomorMateri),
      dibacaPada: dibacaPada == null && nullToAbsent
          ? const Value.absent()
          : Value(dibacaPada),
      nilaiTerbaik: nilaiTerbaik == null && nullToAbsent
          ? const Value.absent()
          : Value(nilaiTerbaik),
    );
  }

  factory KemajuanEdukasiData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KemajuanEdukasiData(
      penggunaId: serializer.fromJson<String>(json['penggunaId']),
      nomorMateri: serializer.fromJson<int>(json['nomorMateri']),
      dibacaPada: serializer.fromJson<DateTime?>(json['dibacaPada']),
      nilaiTerbaik: serializer.fromJson<int?>(json['nilaiTerbaik']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'penggunaId': serializer.toJson<String>(penggunaId),
      'nomorMateri': serializer.toJson<int>(nomorMateri),
      'dibacaPada': serializer.toJson<DateTime?>(dibacaPada),
      'nilaiTerbaik': serializer.toJson<int?>(nilaiTerbaik),
    };
  }

  KemajuanEdukasiData copyWith({
    String? penggunaId,
    int? nomorMateri,
    Value<DateTime?> dibacaPada = const Value.absent(),
    Value<int?> nilaiTerbaik = const Value.absent(),
  }) => KemajuanEdukasiData(
    penggunaId: penggunaId ?? this.penggunaId,
    nomorMateri: nomorMateri ?? this.nomorMateri,
    dibacaPada: dibacaPada.present ? dibacaPada.value : this.dibacaPada,
    nilaiTerbaik: nilaiTerbaik.present ? nilaiTerbaik.value : this.nilaiTerbaik,
  );
  KemajuanEdukasiData copyWithCompanion(KemajuanEdukasiCompanion data) {
    return KemajuanEdukasiData(
      penggunaId: data.penggunaId.present
          ? data.penggunaId.value
          : this.penggunaId,
      nomorMateri: data.nomorMateri.present
          ? data.nomorMateri.value
          : this.nomorMateri,
      dibacaPada: data.dibacaPada.present
          ? data.dibacaPada.value
          : this.dibacaPada,
      nilaiTerbaik: data.nilaiTerbaik.present
          ? data.nilaiTerbaik.value
          : this.nilaiTerbaik,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KemajuanEdukasiData(')
          ..write('penggunaId: $penggunaId, ')
          ..write('nomorMateri: $nomorMateri, ')
          ..write('dibacaPada: $dibacaPada, ')
          ..write('nilaiTerbaik: $nilaiTerbaik')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(penggunaId, nomorMateri, dibacaPada, nilaiTerbaik);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KemajuanEdukasiData &&
          other.penggunaId == this.penggunaId &&
          other.nomorMateri == this.nomorMateri &&
          other.dibacaPada == this.dibacaPada &&
          other.nilaiTerbaik == this.nilaiTerbaik);
}

class KemajuanEdukasiCompanion extends UpdateCompanion<KemajuanEdukasiData> {
  final Value<String> penggunaId;
  final Value<int> nomorMateri;
  final Value<DateTime?> dibacaPada;
  final Value<int?> nilaiTerbaik;
  final Value<int> rowid;
  const KemajuanEdukasiCompanion({
    this.penggunaId = const Value.absent(),
    this.nomorMateri = const Value.absent(),
    this.dibacaPada = const Value.absent(),
    this.nilaiTerbaik = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KemajuanEdukasiCompanion.insert({
    required String penggunaId,
    required int nomorMateri,
    this.dibacaPada = const Value.absent(),
    this.nilaiTerbaik = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : penggunaId = Value(penggunaId),
       nomorMateri = Value(nomorMateri);
  static Insertable<KemajuanEdukasiData> custom({
    Expression<String>? penggunaId,
    Expression<int>? nomorMateri,
    Expression<DateTime>? dibacaPada,
    Expression<int>? nilaiTerbaik,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (penggunaId != null) 'pengguna_id': penggunaId,
      if (nomorMateri != null) 'nomor_materi': nomorMateri,
      if (dibacaPada != null) 'dibaca_pada': dibacaPada,
      if (nilaiTerbaik != null) 'nilai_terbaik': nilaiTerbaik,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KemajuanEdukasiCompanion copyWith({
    Value<String>? penggunaId,
    Value<int>? nomorMateri,
    Value<DateTime?>? dibacaPada,
    Value<int?>? nilaiTerbaik,
    Value<int>? rowid,
  }) {
    return KemajuanEdukasiCompanion(
      penggunaId: penggunaId ?? this.penggunaId,
      nomorMateri: nomorMateri ?? this.nomorMateri,
      dibacaPada: dibacaPada ?? this.dibacaPada,
      nilaiTerbaik: nilaiTerbaik ?? this.nilaiTerbaik,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (penggunaId.present) {
      map['pengguna_id'] = Variable<String>(penggunaId.value);
    }
    if (nomorMateri.present) {
      map['nomor_materi'] = Variable<int>(nomorMateri.value);
    }
    if (dibacaPada.present) {
      map['dibaca_pada'] = Variable<DateTime>(dibacaPada.value);
    }
    if (nilaiTerbaik.present) {
      map['nilai_terbaik'] = Variable<int>(nilaiTerbaik.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KemajuanEdukasiCompanion(')
          ..write('penggunaId: $penggunaId, ')
          ..write('nomorMateri: $nomorMateri, ')
          ..write('dibacaPada: $dibacaPada, ')
          ..write('nilaiTerbaik: $nilaiTerbaik, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PeriodeHaidTable extends PeriodeHaid
    with TableInfo<$PeriodeHaidTable, PeriodeHaidData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PeriodeHaidTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _penggunaIdMeta = const VerificationMeta(
    'penggunaId',
  );
  @override
  late final GeneratedColumn<String> penggunaId = GeneratedColumn<String>(
    'pengguna_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mulaiMeta = const VerificationMeta('mulai');
  @override
  late final GeneratedColumn<String> mulai = GeneratedColumn<String>(
    'mulai',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _selesaiMeta = const VerificationMeta(
    'selesai',
  );
  @override
  late final GeneratedColumn<String> selesai = GeneratedColumn<String>(
    'selesai',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dihapusPadaMeta = const VerificationMeta(
    'dihapusPada',
  );
  @override
  late final GeneratedColumn<DateTime> dihapusPada = GeneratedColumn<DateTime>(
    'dihapus_pada',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dibuatPadaMeta = const VerificationMeta(
    'dibuatPada',
  );
  @override
  late final GeneratedColumn<DateTime> dibuatPada = GeneratedColumn<DateTime>(
    'dibuat_pada',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _diperbaruiPadaMeta = const VerificationMeta(
    'diperbaruiPada',
  );
  @override
  late final GeneratedColumn<DateTime> diperbaruiPada =
      GeneratedColumn<DateTime>(
        'diperbarui_pada',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    penggunaId,
    mulai,
    selesai,
    dihapusPada,
    dibuatPada,
    diperbaruiPada,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'periode_haid';
  @override
  VerificationContext validateIntegrity(
    Insertable<PeriodeHaidData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('pengguna_id')) {
      context.handle(
        _penggunaIdMeta,
        penggunaId.isAcceptableOrUnknown(data['pengguna_id']!, _penggunaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_penggunaIdMeta);
    }
    if (data.containsKey('mulai')) {
      context.handle(
        _mulaiMeta,
        mulai.isAcceptableOrUnknown(data['mulai']!, _mulaiMeta),
      );
    } else if (isInserting) {
      context.missing(_mulaiMeta);
    }
    if (data.containsKey('selesai')) {
      context.handle(
        _selesaiMeta,
        selesai.isAcceptableOrUnknown(data['selesai']!, _selesaiMeta),
      );
    }
    if (data.containsKey('dihapus_pada')) {
      context.handle(
        _dihapusPadaMeta,
        dihapusPada.isAcceptableOrUnknown(
          data['dihapus_pada']!,
          _dihapusPadaMeta,
        ),
      );
    }
    if (data.containsKey('dibuat_pada')) {
      context.handle(
        _dibuatPadaMeta,
        dibuatPada.isAcceptableOrUnknown(data['dibuat_pada']!, _dibuatPadaMeta),
      );
    } else if (isInserting) {
      context.missing(_dibuatPadaMeta);
    }
    if (data.containsKey('diperbarui_pada')) {
      context.handle(
        _diperbaruiPadaMeta,
        diperbaruiPada.isAcceptableOrUnknown(
          data['diperbarui_pada']!,
          _diperbaruiPadaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_diperbaruiPadaMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PeriodeHaidData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PeriodeHaidData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      penggunaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pengguna_id'],
      )!,
      mulai: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mulai'],
      )!,
      selesai: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}selesai'],
      ),
      dihapusPada: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}dihapus_pada'],
      ),
      dibuatPada: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}dibuat_pada'],
      )!,
      diperbaruiPada: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}diperbarui_pada'],
      )!,
    );
  }

  @override
  $PeriodeHaidTable createAlias(String alias) {
    return $PeriodeHaidTable(attachedDatabase, alias);
  }
}

class PeriodeHaidData extends DataClass implements Insertable<PeriodeHaidData> {
  /// UUID v4 yang dibuat di HP.
  final String id;
  final String penggunaId;
  final String mulai;

  /// Kosong berarti haid masih berjalan.
  final String? selesai;

  /// Penghapusan lunak untuk membatalkan salah tekan.
  final DateTime? dihapusPada;
  final DateTime dibuatPada;
  final DateTime diperbaruiPada;
  const PeriodeHaidData({
    required this.id,
    required this.penggunaId,
    required this.mulai,
    this.selesai,
    this.dihapusPada,
    required this.dibuatPada,
    required this.diperbaruiPada,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['pengguna_id'] = Variable<String>(penggunaId);
    map['mulai'] = Variable<String>(mulai);
    if (!nullToAbsent || selesai != null) {
      map['selesai'] = Variable<String>(selesai);
    }
    if (!nullToAbsent || dihapusPada != null) {
      map['dihapus_pada'] = Variable<DateTime>(dihapusPada);
    }
    map['dibuat_pada'] = Variable<DateTime>(dibuatPada);
    map['diperbarui_pada'] = Variable<DateTime>(diperbaruiPada);
    return map;
  }

  PeriodeHaidCompanion toCompanion(bool nullToAbsent) {
    return PeriodeHaidCompanion(
      id: Value(id),
      penggunaId: Value(penggunaId),
      mulai: Value(mulai),
      selesai: selesai == null && nullToAbsent
          ? const Value.absent()
          : Value(selesai),
      dihapusPada: dihapusPada == null && nullToAbsent
          ? const Value.absent()
          : Value(dihapusPada),
      dibuatPada: Value(dibuatPada),
      diperbaruiPada: Value(diperbaruiPada),
    );
  }

  factory PeriodeHaidData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PeriodeHaidData(
      id: serializer.fromJson<String>(json['id']),
      penggunaId: serializer.fromJson<String>(json['penggunaId']),
      mulai: serializer.fromJson<String>(json['mulai']),
      selesai: serializer.fromJson<String?>(json['selesai']),
      dihapusPada: serializer.fromJson<DateTime?>(json['dihapusPada']),
      dibuatPada: serializer.fromJson<DateTime>(json['dibuatPada']),
      diperbaruiPada: serializer.fromJson<DateTime>(json['diperbaruiPada']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'penggunaId': serializer.toJson<String>(penggunaId),
      'mulai': serializer.toJson<String>(mulai),
      'selesai': serializer.toJson<String?>(selesai),
      'dihapusPada': serializer.toJson<DateTime?>(dihapusPada),
      'dibuatPada': serializer.toJson<DateTime>(dibuatPada),
      'diperbaruiPada': serializer.toJson<DateTime>(diperbaruiPada),
    };
  }

  PeriodeHaidData copyWith({
    String? id,
    String? penggunaId,
    String? mulai,
    Value<String?> selesai = const Value.absent(),
    Value<DateTime?> dihapusPada = const Value.absent(),
    DateTime? dibuatPada,
    DateTime? diperbaruiPada,
  }) => PeriodeHaidData(
    id: id ?? this.id,
    penggunaId: penggunaId ?? this.penggunaId,
    mulai: mulai ?? this.mulai,
    selesai: selesai.present ? selesai.value : this.selesai,
    dihapusPada: dihapusPada.present ? dihapusPada.value : this.dihapusPada,
    dibuatPada: dibuatPada ?? this.dibuatPada,
    diperbaruiPada: diperbaruiPada ?? this.diperbaruiPada,
  );
  PeriodeHaidData copyWithCompanion(PeriodeHaidCompanion data) {
    return PeriodeHaidData(
      id: data.id.present ? data.id.value : this.id,
      penggunaId: data.penggunaId.present
          ? data.penggunaId.value
          : this.penggunaId,
      mulai: data.mulai.present ? data.mulai.value : this.mulai,
      selesai: data.selesai.present ? data.selesai.value : this.selesai,
      dihapusPada: data.dihapusPada.present
          ? data.dihapusPada.value
          : this.dihapusPada,
      dibuatPada: data.dibuatPada.present
          ? data.dibuatPada.value
          : this.dibuatPada,
      diperbaruiPada: data.diperbaruiPada.present
          ? data.diperbaruiPada.value
          : this.diperbaruiPada,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PeriodeHaidData(')
          ..write('id: $id, ')
          ..write('penggunaId: $penggunaId, ')
          ..write('mulai: $mulai, ')
          ..write('selesai: $selesai, ')
          ..write('dihapusPada: $dihapusPada, ')
          ..write('dibuatPada: $dibuatPada, ')
          ..write('diperbaruiPada: $diperbaruiPada')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    penggunaId,
    mulai,
    selesai,
    dihapusPada,
    dibuatPada,
    diperbaruiPada,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PeriodeHaidData &&
          other.id == this.id &&
          other.penggunaId == this.penggunaId &&
          other.mulai == this.mulai &&
          other.selesai == this.selesai &&
          other.dihapusPada == this.dihapusPada &&
          other.dibuatPada == this.dibuatPada &&
          other.diperbaruiPada == this.diperbaruiPada);
}

class PeriodeHaidCompanion extends UpdateCompanion<PeriodeHaidData> {
  final Value<String> id;
  final Value<String> penggunaId;
  final Value<String> mulai;
  final Value<String?> selesai;
  final Value<DateTime?> dihapusPada;
  final Value<DateTime> dibuatPada;
  final Value<DateTime> diperbaruiPada;
  final Value<int> rowid;
  const PeriodeHaidCompanion({
    this.id = const Value.absent(),
    this.penggunaId = const Value.absent(),
    this.mulai = const Value.absent(),
    this.selesai = const Value.absent(),
    this.dihapusPada = const Value.absent(),
    this.dibuatPada = const Value.absent(),
    this.diperbaruiPada = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PeriodeHaidCompanion.insert({
    required String id,
    required String penggunaId,
    required String mulai,
    this.selesai = const Value.absent(),
    this.dihapusPada = const Value.absent(),
    required DateTime dibuatPada,
    required DateTime diperbaruiPada,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       penggunaId = Value(penggunaId),
       mulai = Value(mulai),
       dibuatPada = Value(dibuatPada),
       diperbaruiPada = Value(diperbaruiPada);
  static Insertable<PeriodeHaidData> custom({
    Expression<String>? id,
    Expression<String>? penggunaId,
    Expression<String>? mulai,
    Expression<String>? selesai,
    Expression<DateTime>? dihapusPada,
    Expression<DateTime>? dibuatPada,
    Expression<DateTime>? diperbaruiPada,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (penggunaId != null) 'pengguna_id': penggunaId,
      if (mulai != null) 'mulai': mulai,
      if (selesai != null) 'selesai': selesai,
      if (dihapusPada != null) 'dihapus_pada': dihapusPada,
      if (dibuatPada != null) 'dibuat_pada': dibuatPada,
      if (diperbaruiPada != null) 'diperbarui_pada': diperbaruiPada,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PeriodeHaidCompanion copyWith({
    Value<String>? id,
    Value<String>? penggunaId,
    Value<String>? mulai,
    Value<String?>? selesai,
    Value<DateTime?>? dihapusPada,
    Value<DateTime>? dibuatPada,
    Value<DateTime>? diperbaruiPada,
    Value<int>? rowid,
  }) {
    return PeriodeHaidCompanion(
      id: id ?? this.id,
      penggunaId: penggunaId ?? this.penggunaId,
      mulai: mulai ?? this.mulai,
      selesai: selesai ?? this.selesai,
      dihapusPada: dihapusPada ?? this.dihapusPada,
      dibuatPada: dibuatPada ?? this.dibuatPada,
      diperbaruiPada: diperbaruiPada ?? this.diperbaruiPada,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (penggunaId.present) {
      map['pengguna_id'] = Variable<String>(penggunaId.value);
    }
    if (mulai.present) {
      map['mulai'] = Variable<String>(mulai.value);
    }
    if (selesai.present) {
      map['selesai'] = Variable<String>(selesai.value);
    }
    if (dihapusPada.present) {
      map['dihapus_pada'] = Variable<DateTime>(dihapusPada.value);
    }
    if (dibuatPada.present) {
      map['dibuat_pada'] = Variable<DateTime>(dibuatPada.value);
    }
    if (diperbaruiPada.present) {
      map['diperbarui_pada'] = Variable<DateTime>(diperbaruiPada.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PeriodeHaidCompanion(')
          ..write('id: $id, ')
          ..write('penggunaId: $penggunaId, ')
          ..write('mulai: $mulai, ')
          ..write('selesai: $selesai, ')
          ..write('dihapusPada: $dihapusPada, ')
          ..write('dibuatPada: $dibuatPada, ')
          ..write('diperbaruiPada: $diperbaruiPada, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProfilPenggunaTable extends ProfilPengguna
    with TableInfo<$ProfilPenggunaTable, ProfilPenggunaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfilPenggunaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _penggunaIdMeta = const VerificationMeta(
    'penggunaId',
  );
  @override
  late final GeneratedColumn<String> penggunaId = GeneratedColumn<String>(
    'pengguna_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pernahHaidMeta = const VerificationMeta(
    'pernahHaid',
  );
  @override
  late final GeneratedColumn<bool> pernahHaid = GeneratedColumn<bool>(
    'pernah_haid',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("pernah_haid" IN (0, 1))',
    ),
  );
  static const VerificationMeta _diperbaruiPadaMeta = const VerificationMeta(
    'diperbaruiPada',
  );
  @override
  late final GeneratedColumn<DateTime> diperbaruiPada =
      GeneratedColumn<DateTime>(
        'diperbarui_pada',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _kartuTanyaDitutupMeta = const VerificationMeta(
    'kartuTanyaDitutup',
  );
  @override
  late final GeneratedColumn<bool> kartuTanyaDitutup = GeneratedColumn<bool>(
    'kartu_tanya_ditutup',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("kartu_tanya_ditutup" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _panduanDitampilkanMeta =
      const VerificationMeta('panduanDitampilkan');
  @override
  late final GeneratedColumn<bool> panduanDitampilkan = GeneratedColumn<bool>(
    'panduan_ditampilkan',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("panduan_ditampilkan" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    penggunaId,
    pernahHaid,
    diperbaruiPada,
    kartuTanyaDitutup,
    panduanDitampilkan,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profil_pengguna';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProfilPenggunaData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('pengguna_id')) {
      context.handle(
        _penggunaIdMeta,
        penggunaId.isAcceptableOrUnknown(data['pengguna_id']!, _penggunaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_penggunaIdMeta);
    }
    if (data.containsKey('pernah_haid')) {
      context.handle(
        _pernahHaidMeta,
        pernahHaid.isAcceptableOrUnknown(data['pernah_haid']!, _pernahHaidMeta),
      );
    }
    if (data.containsKey('diperbarui_pada')) {
      context.handle(
        _diperbaruiPadaMeta,
        diperbaruiPada.isAcceptableOrUnknown(
          data['diperbarui_pada']!,
          _diperbaruiPadaMeta,
        ),
      );
    }
    if (data.containsKey('kartu_tanya_ditutup')) {
      context.handle(
        _kartuTanyaDitutupMeta,
        kartuTanyaDitutup.isAcceptableOrUnknown(
          data['kartu_tanya_ditutup']!,
          _kartuTanyaDitutupMeta,
        ),
      );
    }
    if (data.containsKey('panduan_ditampilkan')) {
      context.handle(
        _panduanDitampilkanMeta,
        panduanDitampilkan.isAcceptableOrUnknown(
          data['panduan_ditampilkan']!,
          _panduanDitampilkanMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {penggunaId};
  @override
  ProfilPenggunaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProfilPenggunaData(
      penggunaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pengguna_id'],
      )!,
      pernahHaid: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}pernah_haid'],
      ),
      diperbaruiPada: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}diperbarui_pada'],
      ),
      kartuTanyaDitutup: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}kartu_tanya_ditutup'],
      )!,
      panduanDitampilkan: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}panduan_ditampilkan'],
      )!,
    );
  }

  @override
  $ProfilPenggunaTable createAlias(String alias) {
    return $ProfilPenggunaTable(attachedDatabase, alias);
  }
}

class ProfilPenggunaData extends DataClass
    implements Insertable<ProfilPenggunaData> {
  final String penggunaId;

  /// `true` Sudah, `false` Belum, kosong bila belum dijawab.
  final bool? pernahHaid;

  /// Kapan jawaban terakhir diubah (UTC). Server memakai "terbaru menang".
  final DateTime? diperbaruiPada;

  /// Kartu "Sudah pernah haid?" di Beranda sudah ditutup (tombol X).
  /// Hanya di HP, tidak dikirim ke server.
  final bool kartuTanyaDitutup;

  /// Panduan penggunaan sudah pernah tampil sendiri untuk akun ini.
  /// Hanya di HP, tidak dikirim ke server.
  final bool panduanDitampilkan;
  const ProfilPenggunaData({
    required this.penggunaId,
    this.pernahHaid,
    this.diperbaruiPada,
    required this.kartuTanyaDitutup,
    required this.panduanDitampilkan,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['pengguna_id'] = Variable<String>(penggunaId);
    if (!nullToAbsent || pernahHaid != null) {
      map['pernah_haid'] = Variable<bool>(pernahHaid);
    }
    if (!nullToAbsent || diperbaruiPada != null) {
      map['diperbarui_pada'] = Variable<DateTime>(diperbaruiPada);
    }
    map['kartu_tanya_ditutup'] = Variable<bool>(kartuTanyaDitutup);
    map['panduan_ditampilkan'] = Variable<bool>(panduanDitampilkan);
    return map;
  }

  ProfilPenggunaCompanion toCompanion(bool nullToAbsent) {
    return ProfilPenggunaCompanion(
      penggunaId: Value(penggunaId),
      pernahHaid: pernahHaid == null && nullToAbsent
          ? const Value.absent()
          : Value(pernahHaid),
      diperbaruiPada: diperbaruiPada == null && nullToAbsent
          ? const Value.absent()
          : Value(diperbaruiPada),
      kartuTanyaDitutup: Value(kartuTanyaDitutup),
      panduanDitampilkan: Value(panduanDitampilkan),
    );
  }

  factory ProfilPenggunaData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProfilPenggunaData(
      penggunaId: serializer.fromJson<String>(json['penggunaId']),
      pernahHaid: serializer.fromJson<bool?>(json['pernahHaid']),
      diperbaruiPada: serializer.fromJson<DateTime?>(json['diperbaruiPada']),
      kartuTanyaDitutup: serializer.fromJson<bool>(json['kartuTanyaDitutup']),
      panduanDitampilkan: serializer.fromJson<bool>(json['panduanDitampilkan']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'penggunaId': serializer.toJson<String>(penggunaId),
      'pernahHaid': serializer.toJson<bool?>(pernahHaid),
      'diperbaruiPada': serializer.toJson<DateTime?>(diperbaruiPada),
      'kartuTanyaDitutup': serializer.toJson<bool>(kartuTanyaDitutup),
      'panduanDitampilkan': serializer.toJson<bool>(panduanDitampilkan),
    };
  }

  ProfilPenggunaData copyWith({
    String? penggunaId,
    Value<bool?> pernahHaid = const Value.absent(),
    Value<DateTime?> diperbaruiPada = const Value.absent(),
    bool? kartuTanyaDitutup,
    bool? panduanDitampilkan,
  }) => ProfilPenggunaData(
    penggunaId: penggunaId ?? this.penggunaId,
    pernahHaid: pernahHaid.present ? pernahHaid.value : this.pernahHaid,
    diperbaruiPada: diperbaruiPada.present
        ? diperbaruiPada.value
        : this.diperbaruiPada,
    kartuTanyaDitutup: kartuTanyaDitutup ?? this.kartuTanyaDitutup,
    panduanDitampilkan: panduanDitampilkan ?? this.panduanDitampilkan,
  );
  ProfilPenggunaData copyWithCompanion(ProfilPenggunaCompanion data) {
    return ProfilPenggunaData(
      penggunaId: data.penggunaId.present
          ? data.penggunaId.value
          : this.penggunaId,
      pernahHaid: data.pernahHaid.present
          ? data.pernahHaid.value
          : this.pernahHaid,
      diperbaruiPada: data.diperbaruiPada.present
          ? data.diperbaruiPada.value
          : this.diperbaruiPada,
      kartuTanyaDitutup: data.kartuTanyaDitutup.present
          ? data.kartuTanyaDitutup.value
          : this.kartuTanyaDitutup,
      panduanDitampilkan: data.panduanDitampilkan.present
          ? data.panduanDitampilkan.value
          : this.panduanDitampilkan,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProfilPenggunaData(')
          ..write('penggunaId: $penggunaId, ')
          ..write('pernahHaid: $pernahHaid, ')
          ..write('diperbaruiPada: $diperbaruiPada, ')
          ..write('kartuTanyaDitutup: $kartuTanyaDitutup, ')
          ..write('panduanDitampilkan: $panduanDitampilkan')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    penggunaId,
    pernahHaid,
    diperbaruiPada,
    kartuTanyaDitutup,
    panduanDitampilkan,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProfilPenggunaData &&
          other.penggunaId == this.penggunaId &&
          other.pernahHaid == this.pernahHaid &&
          other.diperbaruiPada == this.diperbaruiPada &&
          other.kartuTanyaDitutup == this.kartuTanyaDitutup &&
          other.panduanDitampilkan == this.panduanDitampilkan);
}

class ProfilPenggunaCompanion extends UpdateCompanion<ProfilPenggunaData> {
  final Value<String> penggunaId;
  final Value<bool?> pernahHaid;
  final Value<DateTime?> diperbaruiPada;
  final Value<bool> kartuTanyaDitutup;
  final Value<bool> panduanDitampilkan;
  final Value<int> rowid;
  const ProfilPenggunaCompanion({
    this.penggunaId = const Value.absent(),
    this.pernahHaid = const Value.absent(),
    this.diperbaruiPada = const Value.absent(),
    this.kartuTanyaDitutup = const Value.absent(),
    this.panduanDitampilkan = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProfilPenggunaCompanion.insert({
    required String penggunaId,
    this.pernahHaid = const Value.absent(),
    this.diperbaruiPada = const Value.absent(),
    this.kartuTanyaDitutup = const Value.absent(),
    this.panduanDitampilkan = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : penggunaId = Value(penggunaId);
  static Insertable<ProfilPenggunaData> custom({
    Expression<String>? penggunaId,
    Expression<bool>? pernahHaid,
    Expression<DateTime>? diperbaruiPada,
    Expression<bool>? kartuTanyaDitutup,
    Expression<bool>? panduanDitampilkan,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (penggunaId != null) 'pengguna_id': penggunaId,
      if (pernahHaid != null) 'pernah_haid': pernahHaid,
      if (diperbaruiPada != null) 'diperbarui_pada': diperbaruiPada,
      if (kartuTanyaDitutup != null) 'kartu_tanya_ditutup': kartuTanyaDitutup,
      if (panduanDitampilkan != null) 'panduan_ditampilkan': panduanDitampilkan,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProfilPenggunaCompanion copyWith({
    Value<String>? penggunaId,
    Value<bool?>? pernahHaid,
    Value<DateTime?>? diperbaruiPada,
    Value<bool>? kartuTanyaDitutup,
    Value<bool>? panduanDitampilkan,
    Value<int>? rowid,
  }) {
    return ProfilPenggunaCompanion(
      penggunaId: penggunaId ?? this.penggunaId,
      pernahHaid: pernahHaid ?? this.pernahHaid,
      diperbaruiPada: diperbaruiPada ?? this.diperbaruiPada,
      kartuTanyaDitutup: kartuTanyaDitutup ?? this.kartuTanyaDitutup,
      panduanDitampilkan: panduanDitampilkan ?? this.panduanDitampilkan,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (penggunaId.present) {
      map['pengguna_id'] = Variable<String>(penggunaId.value);
    }
    if (pernahHaid.present) {
      map['pernah_haid'] = Variable<bool>(pernahHaid.value);
    }
    if (diperbaruiPada.present) {
      map['diperbarui_pada'] = Variable<DateTime>(diperbaruiPada.value);
    }
    if (kartuTanyaDitutup.present) {
      map['kartu_tanya_ditutup'] = Variable<bool>(kartuTanyaDitutup.value);
    }
    if (panduanDitampilkan.present) {
      map['panduan_ditampilkan'] = Variable<bool>(panduanDitampilkan.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfilPenggunaCompanion(')
          ..write('penggunaId: $penggunaId, ')
          ..write('pernahHaid: $pernahHaid, ')
          ..write('diperbaruiPada: $diperbaruiPada, ')
          ..write('kartuTanyaDitutup: $kartuTanyaDitutup, ')
          ..write('panduanDitampilkan: $panduanDitampilkan, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $JadwalTable jadwal = $JadwalTable(this);
  late final $LogMinumTable logMinum = $LogMinumTable(this);
  late final $TundaTable tunda = $TundaTable(this);
  late final $AntreanKirimTable antreanKirim = $AntreanKirimTable(this);
  late final $PengaturanSinkronTable pengaturanSinkron =
      $PengaturanSinkronTable(this);
  late final $KemajuanEdukasiTable kemajuanEdukasi = $KemajuanEdukasiTable(
    this,
  );
  late final $PeriodeHaidTable periodeHaid = $PeriodeHaidTable(this);
  late final $ProfilPenggunaTable profilPengguna = $ProfilPenggunaTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    jadwal,
    logMinum,
    tunda,
    antreanKirim,
    pengaturanSinkron,
    kemajuanEdukasi,
    periodeHaid,
    profilPengguna,
  ];
}

typedef $$JadwalTableCreateCompanionBuilder = JadwalCompanion Function({
  required String id,
  required String jam,
  Value<String> zonaWaktu,
  required String tanggalMulai,
  Value<String?> tanggalSelesai,
  Value<int?> hariMinggu,
  Value<DateTime?> dihapusPada,
  required DateTime dibuatPada,
  required DateTime diperbaruiPada,
  Value<int> rowid,
});
typedef $$JadwalTableUpdateCompanionBuilder = JadwalCompanion Function({
  Value<String> id,
  Value<String> jam,
  Value<String> zonaWaktu,
  Value<String> tanggalMulai,
  Value<String?> tanggalSelesai,
  Value<int?> hariMinggu,
  Value<DateTime?> dihapusPada,
  Value<DateTime> dibuatPada,
  Value<DateTime> diperbaruiPada,
  Value<int> rowid,
});

final class $$JadwalTableReferences
    extends BaseReferences<_$AppDatabase, $JadwalTable, JadwalData> {
  $$JadwalTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$LogMinumTable, List<LogMinumData>>
  _logMinumRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.logMinum,
    aliasName: 'jadwal__id__log_minum__jadwal_id',
  );

  $$LogMinumTableProcessedTableManager get logMinumRefs {
    final manager = $$LogMinumTableTableManager(
      $_db,
      $_db.logMinum,
    ).filter((f) => f.jadwalId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_logMinumRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TundaTable, List<TundaData>> _tundaRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.tunda,
    aliasName: 'jadwal__id__tunda__jadwal_id',
  );

  $$TundaTableProcessedTableManager get tundaRefs {
    final manager = $$TundaTableTableManager(
      $_db,
      $_db.tunda,
    ).filter((f) => f.jadwalId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_tundaRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$JadwalTableFilterComposer
    extends Composer<_$AppDatabase, $JadwalTable> {
  $$JadwalTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get jam => $composableBuilder(
    column: $table.jam,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get zonaWaktu => $composableBuilder(
    column: $table.zonaWaktu,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tanggalMulai => $composableBuilder(
    column: $table.tanggalMulai,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tanggalSelesai => $composableBuilder(
    column: $table.tanggalSelesai,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hariMinggu => $composableBuilder(
    column: $table.hariMinggu,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dihapusPada => $composableBuilder(
    column: $table.dihapusPada,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dibuatPada => $composableBuilder(
    column: $table.dibuatPada,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get diperbaruiPada => $composableBuilder(
    column: $table.diperbaruiPada,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> logMinumRefs(
    Expression<bool> Function($$LogMinumTableFilterComposer f) f,
  ) {
    final $$LogMinumTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.logMinum,
      getReferencedColumn: (t) => t.jadwalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LogMinumTableFilterComposer(
            $db: $db,
            $table: $db.logMinum,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> tundaRefs(
    Expression<bool> Function($$TundaTableFilterComposer f) f,
  ) {
    final $$TundaTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tunda,
      getReferencedColumn: (t) => t.jadwalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TundaTableFilterComposer(
            $db: $db,
            $table: $db.tunda,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$JadwalTableOrderingComposer
    extends Composer<_$AppDatabase, $JadwalTable> {
  $$JadwalTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get jam => $composableBuilder(
    column: $table.jam,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get zonaWaktu => $composableBuilder(
    column: $table.zonaWaktu,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tanggalMulai => $composableBuilder(
    column: $table.tanggalMulai,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tanggalSelesai => $composableBuilder(
    column: $table.tanggalSelesai,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hariMinggu => $composableBuilder(
    column: $table.hariMinggu,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dihapusPada => $composableBuilder(
    column: $table.dihapusPada,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dibuatPada => $composableBuilder(
    column: $table.dibuatPada,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get diperbaruiPada => $composableBuilder(
    column: $table.diperbaruiPada,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$JadwalTableAnnotationComposer
    extends Composer<_$AppDatabase, $JadwalTable> {
  $$JadwalTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get jam =>
      $composableBuilder(column: $table.jam, builder: (column) => column);

  GeneratedColumn<String> get zonaWaktu =>
      $composableBuilder(column: $table.zonaWaktu, builder: (column) => column);

  GeneratedColumn<String> get tanggalMulai => $composableBuilder(
    column: $table.tanggalMulai,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tanggalSelesai => $composableBuilder(
    column: $table.tanggalSelesai,
    builder: (column) => column,
  );

  GeneratedColumn<int> get hariMinggu => $composableBuilder(
    column: $table.hariMinggu,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get dihapusPada => $composableBuilder(
    column: $table.dihapusPada,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get dibuatPada => $composableBuilder(
    column: $table.dibuatPada,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get diperbaruiPada => $composableBuilder(
    column: $table.diperbaruiPada,
    builder: (column) => column,
  );

  Expression<T> logMinumRefs<T extends Object>(
    Expression<T> Function($$LogMinumTableAnnotationComposer a) f,
  ) {
    final $$LogMinumTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.logMinum,
      getReferencedColumn: (t) => t.jadwalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LogMinumTableAnnotationComposer(
            $db: $db,
            $table: $db.logMinum,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> tundaRefs<T extends Object>(
    Expression<T> Function($$TundaTableAnnotationComposer a) f,
  ) {
    final $$TundaTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tunda,
      getReferencedColumn: (t) => t.jadwalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TundaTableAnnotationComposer(
            $db: $db,
            $table: $db.tunda,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$JadwalTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $JadwalTable,
          JadwalData,
          $$JadwalTableFilterComposer,
          $$JadwalTableOrderingComposer,
          $$JadwalTableAnnotationComposer,
          $$JadwalTableCreateCompanionBuilder,
          $$JadwalTableUpdateCompanionBuilder,
          (JadwalData, $$JadwalTableReferences),
          JadwalData,
          PrefetchHooks Function({bool logMinumRefs, bool tundaRefs})
        > {
  $$JadwalTableTableManager(_$AppDatabase db, $JadwalTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$JadwalTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$JadwalTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$JadwalTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> jam = const Value.absent(),
                Value<String> zonaWaktu = const Value.absent(),
                Value<String> tanggalMulai = const Value.absent(),
                Value<String?> tanggalSelesai = const Value.absent(),
                Value<int?> hariMinggu = const Value.absent(),
                Value<DateTime?> dihapusPada = const Value.absent(),
                Value<DateTime> dibuatPada = const Value.absent(),
                Value<DateTime> diperbaruiPada = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => JadwalCompanion(
                id: id,
                jam: jam,
                zonaWaktu: zonaWaktu,
                tanggalMulai: tanggalMulai,
                tanggalSelesai: tanggalSelesai,
                hariMinggu: hariMinggu,
                dihapusPada: dihapusPada,
                dibuatPada: dibuatPada,
                diperbaruiPada: diperbaruiPada,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String jam,
                Value<String> zonaWaktu = const Value.absent(),
                required String tanggalMulai,
                Value<String?> tanggalSelesai = const Value.absent(),
                Value<int?> hariMinggu = const Value.absent(),
                Value<DateTime?> dihapusPada = const Value.absent(),
                required DateTime dibuatPada,
                required DateTime diperbaruiPada,
                Value<int> rowid = const Value.absent(),
              }) => JadwalCompanion.insert(
                id: id,
                jam: jam,
                zonaWaktu: zonaWaktu,
                tanggalMulai: tanggalMulai,
                tanggalSelesai: tanggalSelesai,
                hariMinggu: hariMinggu,
                dihapusPada: dihapusPada,
                dibuatPada: dibuatPada,
                diperbaruiPada: diperbaruiPada,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$JadwalTable, JadwalData>(table),
                  $$JadwalTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({logMinumRefs = false, tundaRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (logMinumRefs) db.logMinum,
                if (tundaRefs) db.tunda,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (logMinumRefs)
                    await $_getPrefetchedDataByColumns<
                      JadwalData,
                      $JadwalTable,
                      LogMinumData,
                      $LogMinumTable
                    >(
                      currentTable: table,
                      referencedTable: $$JadwalTableReferences
                          ._logMinumRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$JadwalTableReferences(db, table, p0).logMinumRefs,
                      currentColumn: 'id',
                      referencedColumn: 'jadwal_id',
                      typedResults: items,
                    ),
                  if (tundaRefs)
                    await $_getPrefetchedDataByColumns<
                      JadwalData,
                      $JadwalTable,
                      TundaData,
                      $TundaTable
                    >(
                      currentTable: table,
                      referencedTable: $$JadwalTableReferences._tundaRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$JadwalTableReferences(db, table, p0).tundaRefs,
                      currentColumn: 'id',
                      referencedColumn: 'jadwal_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$JadwalTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $JadwalTable,
      JadwalData,
      $$JadwalTableFilterComposer,
      $$JadwalTableOrderingComposer,
      $$JadwalTableAnnotationComposer,
      $$JadwalTableCreateCompanionBuilder,
      $$JadwalTableUpdateCompanionBuilder,
      (JadwalData, $$JadwalTableReferences),
      JadwalData,
      PrefetchHooks Function({bool logMinumRefs, bool tundaRefs})
    >;
typedef $$LogMinumTableCreateCompanionBuilder = LogMinumCompanion Function({
  required String id,
  required String jadwalId,
  required String tanggalTerjadwal,
  required String status,
  Value<int> jumlahTunda,
  required DateTime dikonfirmasiPada,
  Value<int> rowid,
});
typedef $$LogMinumTableUpdateCompanionBuilder = LogMinumCompanion Function({
  Value<String> id,
  Value<String> jadwalId,
  Value<String> tanggalTerjadwal,
  Value<String> status,
  Value<int> jumlahTunda,
  Value<DateTime> dikonfirmasiPada,
  Value<int> rowid,
});

final class $$LogMinumTableReferences
    extends BaseReferences<_$AppDatabase, $LogMinumTable, LogMinumData> {
  $$LogMinumTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $JadwalTable _jadwalIdTable(_$AppDatabase db) =>
      db.jadwal.createAlias('log_minum__jadwal_id__jadwal__id');

  $$JadwalTableProcessedTableManager get jadwalId {
    final $_column = $_itemColumn<String>('jadwal_id')!;

    final manager = $$JadwalTableTableManager(
      $_db,
      $_db.jadwal,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_jadwalIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LogMinumTableFilterComposer
    extends Composer<_$AppDatabase, $LogMinumTable> {
  $$LogMinumTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tanggalTerjadwal => $composableBuilder(
    column: $table.tanggalTerjadwal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get jumlahTunda => $composableBuilder(
    column: $table.jumlahTunda,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dikonfirmasiPada => $composableBuilder(
    column: $table.dikonfirmasiPada,
    builder: (column) => ColumnFilters(column),
  );

  $$JadwalTableFilterComposer get jadwalId {
    final $$JadwalTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.jadwalId,
      referencedTable: $db.jadwal,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JadwalTableFilterComposer(
            $db: $db,
            $table: $db.jadwal,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LogMinumTableOrderingComposer
    extends Composer<_$AppDatabase, $LogMinumTable> {
  $$LogMinumTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tanggalTerjadwal => $composableBuilder(
    column: $table.tanggalTerjadwal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get jumlahTunda => $composableBuilder(
    column: $table.jumlahTunda,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dikonfirmasiPada => $composableBuilder(
    column: $table.dikonfirmasiPada,
    builder: (column) => ColumnOrderings(column),
  );

  $$JadwalTableOrderingComposer get jadwalId {
    final $$JadwalTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.jadwalId,
      referencedTable: $db.jadwal,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JadwalTableOrderingComposer(
            $db: $db,
            $table: $db.jadwal,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LogMinumTableAnnotationComposer
    extends Composer<_$AppDatabase, $LogMinumTable> {
  $$LogMinumTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get tanggalTerjadwal => $composableBuilder(
    column: $table.tanggalTerjadwal,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get jumlahTunda => $composableBuilder(
    column: $table.jumlahTunda,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get dikonfirmasiPada => $composableBuilder(
    column: $table.dikonfirmasiPada,
    builder: (column) => column,
  );

  $$JadwalTableAnnotationComposer get jadwalId {
    final $$JadwalTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.jadwalId,
      referencedTable: $db.jadwal,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JadwalTableAnnotationComposer(
            $db: $db,
            $table: $db.jadwal,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LogMinumTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LogMinumTable,
          LogMinumData,
          $$LogMinumTableFilterComposer,
          $$LogMinumTableOrderingComposer,
          $$LogMinumTableAnnotationComposer,
          $$LogMinumTableCreateCompanionBuilder,
          $$LogMinumTableUpdateCompanionBuilder,
          (LogMinumData, $$LogMinumTableReferences),
          LogMinumData,
          PrefetchHooks Function({bool jadwalId})
        > {
  $$LogMinumTableTableManager(_$AppDatabase db, $LogMinumTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LogMinumTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LogMinumTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LogMinumTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> jadwalId = const Value.absent(),
                Value<String> tanggalTerjadwal = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> jumlahTunda = const Value.absent(),
                Value<DateTime> dikonfirmasiPada = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LogMinumCompanion(
                id: id,
                jadwalId: jadwalId,
                tanggalTerjadwal: tanggalTerjadwal,
                status: status,
                jumlahTunda: jumlahTunda,
                dikonfirmasiPada: dikonfirmasiPada,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String jadwalId,
                required String tanggalTerjadwal,
                required String status,
                Value<int> jumlahTunda = const Value.absent(),
                required DateTime dikonfirmasiPada,
                Value<int> rowid = const Value.absent(),
              }) => LogMinumCompanion.insert(
                id: id,
                jadwalId: jadwalId,
                tanggalTerjadwal: tanggalTerjadwal,
                status: status,
                jumlahTunda: jumlahTunda,
                dikonfirmasiPada: dikonfirmasiPada,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LogMinumTable, LogMinumData>(table),
                  $$LogMinumTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({jadwalId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (jadwalId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.jadwalId,
                        referencedTable: $$LogMinumTableReferences
                            ._jadwalIdTable(db),
                        referencedColumn: $$LogMinumTableReferences
                            ._jadwalIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LogMinumTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LogMinumTable,
      LogMinumData,
      $$LogMinumTableFilterComposer,
      $$LogMinumTableOrderingComposer,
      $$LogMinumTableAnnotationComposer,
      $$LogMinumTableCreateCompanionBuilder,
      $$LogMinumTableUpdateCompanionBuilder,
      (LogMinumData, $$LogMinumTableReferences),
      LogMinumData,
      PrefetchHooks Function({bool jadwalId})
    >;
typedef $$TundaTableCreateCompanionBuilder = TundaCompanion Function({
  required String jadwalId,
  required String tanggalTerjadwal,
  required int jumlahTunda,
  Value<int> rowid,
});
typedef $$TundaTableUpdateCompanionBuilder = TundaCompanion Function({
  Value<String> jadwalId,
  Value<String> tanggalTerjadwal,
  Value<int> jumlahTunda,
  Value<int> rowid,
});

final class $$TundaTableReferences
    extends BaseReferences<_$AppDatabase, $TundaTable, TundaData> {
  $$TundaTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $JadwalTable _jadwalIdTable(_$AppDatabase db) =>
      db.jadwal.createAlias('tunda__jadwal_id__jadwal__id');

  $$JadwalTableProcessedTableManager get jadwalId {
    final $_column = $_itemColumn<String>('jadwal_id')!;

    final manager = $$JadwalTableTableManager(
      $_db,
      $_db.jadwal,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_jadwalIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TundaTableFilterComposer extends Composer<_$AppDatabase, $TundaTable> {
  $$TundaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get tanggalTerjadwal => $composableBuilder(
    column: $table.tanggalTerjadwal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get jumlahTunda => $composableBuilder(
    column: $table.jumlahTunda,
    builder: (column) => ColumnFilters(column),
  );

  $$JadwalTableFilterComposer get jadwalId {
    final $$JadwalTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.jadwalId,
      referencedTable: $db.jadwal,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JadwalTableFilterComposer(
            $db: $db,
            $table: $db.jadwal,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TundaTableOrderingComposer
    extends Composer<_$AppDatabase, $TundaTable> {
  $$TundaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get tanggalTerjadwal => $composableBuilder(
    column: $table.tanggalTerjadwal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get jumlahTunda => $composableBuilder(
    column: $table.jumlahTunda,
    builder: (column) => ColumnOrderings(column),
  );

  $$JadwalTableOrderingComposer get jadwalId {
    final $$JadwalTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.jadwalId,
      referencedTable: $db.jadwal,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JadwalTableOrderingComposer(
            $db: $db,
            $table: $db.jadwal,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TundaTableAnnotationComposer
    extends Composer<_$AppDatabase, $TundaTable> {
  $$TundaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get tanggalTerjadwal => $composableBuilder(
    column: $table.tanggalTerjadwal,
    builder: (column) => column,
  );

  GeneratedColumn<int> get jumlahTunda => $composableBuilder(
    column: $table.jumlahTunda,
    builder: (column) => column,
  );

  $$JadwalTableAnnotationComposer get jadwalId {
    final $$JadwalTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.jadwalId,
      referencedTable: $db.jadwal,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JadwalTableAnnotationComposer(
            $db: $db,
            $table: $db.jadwal,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TundaTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TundaTable,
          TundaData,
          $$TundaTableFilterComposer,
          $$TundaTableOrderingComposer,
          $$TundaTableAnnotationComposer,
          $$TundaTableCreateCompanionBuilder,
          $$TundaTableUpdateCompanionBuilder,
          (TundaData, $$TundaTableReferences),
          TundaData,
          PrefetchHooks Function({bool jadwalId})
        > {
  $$TundaTableTableManager(_$AppDatabase db, $TundaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TundaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TundaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TundaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> jadwalId = const Value.absent(),
                Value<String> tanggalTerjadwal = const Value.absent(),
                Value<int> jumlahTunda = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TundaCompanion(
                jadwalId: jadwalId,
                tanggalTerjadwal: tanggalTerjadwal,
                jumlahTunda: jumlahTunda,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String jadwalId,
                required String tanggalTerjadwal,
                required int jumlahTunda,
                Value<int> rowid = const Value.absent(),
              }) => TundaCompanion.insert(
                jadwalId: jadwalId,
                tanggalTerjadwal: tanggalTerjadwal,
                jumlahTunda: jumlahTunda,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TundaTable, TundaData>(table),
                  $$TundaTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({jadwalId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (jadwalId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.jadwalId,
                        referencedTable: $$TundaTableReferences._jadwalIdTable(
                          db,
                        ),
                        referencedColumn: $$TundaTableReferences
                            ._jadwalIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TundaTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TundaTable,
      TundaData,
      $$TundaTableFilterComposer,
      $$TundaTableOrderingComposer,
      $$TundaTableAnnotationComposer,
      $$TundaTableCreateCompanionBuilder,
      $$TundaTableUpdateCompanionBuilder,
      (TundaData, $$TundaTableReferences),
      TundaData,
      PrefetchHooks Function({bool jadwalId})
    >;
typedef $$AntreanKirimTableCreateCompanionBuilder =
    AntreanKirimCompanion Function({
      Value<int> id,
      required String jenis,
      required String dataId,
      required DateTime dibuatPada,
      Value<String?> alasanDitolak,
      Value<int> jumlahDitolak,
      Value<DateTime?> ditolakPada,
    });
typedef $$AntreanKirimTableUpdateCompanionBuilder =
    AntreanKirimCompanion Function({
      Value<int> id,
      Value<String> jenis,
      Value<String> dataId,
      Value<DateTime> dibuatPada,
      Value<String?> alasanDitolak,
      Value<int> jumlahDitolak,
      Value<DateTime?> ditolakPada,
    });

class $$AntreanKirimTableFilterComposer
    extends Composer<_$AppDatabase, $AntreanKirimTable> {
  $$AntreanKirimTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get jenis => $composableBuilder(
    column: $table.jenis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dataId => $composableBuilder(
    column: $table.dataId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dibuatPada => $composableBuilder(
    column: $table.dibuatPada,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get alasanDitolak => $composableBuilder(
    column: $table.alasanDitolak,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get jumlahDitolak => $composableBuilder(
    column: $table.jumlahDitolak,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get ditolakPada => $composableBuilder(
    column: $table.ditolakPada,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AntreanKirimTableOrderingComposer
    extends Composer<_$AppDatabase, $AntreanKirimTable> {
  $$AntreanKirimTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get jenis => $composableBuilder(
    column: $table.jenis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dataId => $composableBuilder(
    column: $table.dataId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dibuatPada => $composableBuilder(
    column: $table.dibuatPada,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get alasanDitolak => $composableBuilder(
    column: $table.alasanDitolak,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get jumlahDitolak => $composableBuilder(
    column: $table.jumlahDitolak,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get ditolakPada => $composableBuilder(
    column: $table.ditolakPada,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AntreanKirimTableAnnotationComposer
    extends Composer<_$AppDatabase, $AntreanKirimTable> {
  $$AntreanKirimTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get jenis =>
      $composableBuilder(column: $table.jenis, builder: (column) => column);

  GeneratedColumn<String> get dataId =>
      $composableBuilder(column: $table.dataId, builder: (column) => column);

  GeneratedColumn<DateTime> get dibuatPada => $composableBuilder(
    column: $table.dibuatPada,
    builder: (column) => column,
  );

  GeneratedColumn<String> get alasanDitolak => $composableBuilder(
    column: $table.alasanDitolak,
    builder: (column) => column,
  );

  GeneratedColumn<int> get jumlahDitolak => $composableBuilder(
    column: $table.jumlahDitolak,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get ditolakPada => $composableBuilder(
    column: $table.ditolakPada,
    builder: (column) => column,
  );
}

class $$AntreanKirimTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AntreanKirimTable,
          AntreanKirimData,
          $$AntreanKirimTableFilterComposer,
          $$AntreanKirimTableOrderingComposer,
          $$AntreanKirimTableAnnotationComposer,
          $$AntreanKirimTableCreateCompanionBuilder,
          $$AntreanKirimTableUpdateCompanionBuilder,
          (
            AntreanKirimData,
            BaseReferences<_$AppDatabase, $AntreanKirimTable, AntreanKirimData>,
          ),
          AntreanKirimData,
          PrefetchHooks Function()
        > {
  $$AntreanKirimTableTableManager(_$AppDatabase db, $AntreanKirimTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AntreanKirimTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AntreanKirimTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AntreanKirimTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> jenis = const Value.absent(),
                Value<String> dataId = const Value.absent(),
                Value<DateTime> dibuatPada = const Value.absent(),
                Value<String?> alasanDitolak = const Value.absent(),
                Value<int> jumlahDitolak = const Value.absent(),
                Value<DateTime?> ditolakPada = const Value.absent(),
              }) => AntreanKirimCompanion(
                id: id,
                jenis: jenis,
                dataId: dataId,
                dibuatPada: dibuatPada,
                alasanDitolak: alasanDitolak,
                jumlahDitolak: jumlahDitolak,
                ditolakPada: ditolakPada,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String jenis,
                required String dataId,
                required DateTime dibuatPada,
                Value<String?> alasanDitolak = const Value.absent(),
                Value<int> jumlahDitolak = const Value.absent(),
                Value<DateTime?> ditolakPada = const Value.absent(),
              }) => AntreanKirimCompanion.insert(
                id: id,
                jenis: jenis,
                dataId: dataId,
                dibuatPada: dibuatPada,
                alasanDitolak: alasanDitolak,
                jumlahDitolak: jumlahDitolak,
                ditolakPada: ditolakPada,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AntreanKirimTable, AntreanKirimData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AntreanKirimTable,
                    AntreanKirimData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AntreanKirimTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AntreanKirimTable,
      AntreanKirimData,
      $$AntreanKirimTableFilterComposer,
      $$AntreanKirimTableOrderingComposer,
      $$AntreanKirimTableAnnotationComposer,
      $$AntreanKirimTableCreateCompanionBuilder,
      $$AntreanKirimTableUpdateCompanionBuilder,
      (
        AntreanKirimData,
        BaseReferences<_$AppDatabase, $AntreanKirimTable, AntreanKirimData>,
      ),
      AntreanKirimData,
      PrefetchHooks Function()
    >;
typedef $$PengaturanSinkronTableCreateCompanionBuilder =
    PengaturanSinkronCompanion Function({
      Value<int> id,
      Value<String?> sejak,
      Value<String?> pemilikId,
      Value<DateTime?> terakhirSinkron,
    });
typedef $$PengaturanSinkronTableUpdateCompanionBuilder =
    PengaturanSinkronCompanion Function({
      Value<int> id,
      Value<String?> sejak,
      Value<String?> pemilikId,
      Value<DateTime?> terakhirSinkron,
    });

class $$PengaturanSinkronTableFilterComposer
    extends Composer<_$AppDatabase, $PengaturanSinkronTable> {
  $$PengaturanSinkronTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sejak => $composableBuilder(
    column: $table.sejak,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pemilikId => $composableBuilder(
    column: $table.pemilikId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get terakhirSinkron => $composableBuilder(
    column: $table.terakhirSinkron,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PengaturanSinkronTableOrderingComposer
    extends Composer<_$AppDatabase, $PengaturanSinkronTable> {
  $$PengaturanSinkronTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sejak => $composableBuilder(
    column: $table.sejak,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pemilikId => $composableBuilder(
    column: $table.pemilikId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get terakhirSinkron => $composableBuilder(
    column: $table.terakhirSinkron,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PengaturanSinkronTableAnnotationComposer
    extends Composer<_$AppDatabase, $PengaturanSinkronTable> {
  $$PengaturanSinkronTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sejak =>
      $composableBuilder(column: $table.sejak, builder: (column) => column);

  GeneratedColumn<String> get pemilikId =>
      $composableBuilder(column: $table.pemilikId, builder: (column) => column);

  GeneratedColumn<DateTime> get terakhirSinkron => $composableBuilder(
    column: $table.terakhirSinkron,
    builder: (column) => column,
  );
}

class $$PengaturanSinkronTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PengaturanSinkronTable,
          PengaturanSinkronData,
          $$PengaturanSinkronTableFilterComposer,
          $$PengaturanSinkronTableOrderingComposer,
          $$PengaturanSinkronTableAnnotationComposer,
          $$PengaturanSinkronTableCreateCompanionBuilder,
          $$PengaturanSinkronTableUpdateCompanionBuilder,
          (
            PengaturanSinkronData,
            BaseReferences<
              _$AppDatabase,
              $PengaturanSinkronTable,
              PengaturanSinkronData
            >,
          ),
          PengaturanSinkronData,
          PrefetchHooks Function()
        > {
  $$PengaturanSinkronTableTableManager(
    _$AppDatabase db,
    $PengaturanSinkronTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PengaturanSinkronTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PengaturanSinkronTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PengaturanSinkronTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> sejak = const Value.absent(),
                Value<String?> pemilikId = const Value.absent(),
                Value<DateTime?> terakhirSinkron = const Value.absent(),
              }) => PengaturanSinkronCompanion(
                id: id,
                sejak: sejak,
                pemilikId: pemilikId,
                terakhirSinkron: terakhirSinkron,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> sejak = const Value.absent(),
                Value<String?> pemilikId = const Value.absent(),
                Value<DateTime?> terakhirSinkron = const Value.absent(),
              }) => PengaturanSinkronCompanion.insert(
                id: id,
                sejak: sejak,
                pemilikId: pemilikId,
                terakhirSinkron: terakhirSinkron,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PengaturanSinkronTable, PengaturanSinkronData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $PengaturanSinkronTable,
                    PengaturanSinkronData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PengaturanSinkronTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PengaturanSinkronTable,
      PengaturanSinkronData,
      $$PengaturanSinkronTableFilterComposer,
      $$PengaturanSinkronTableOrderingComposer,
      $$PengaturanSinkronTableAnnotationComposer,
      $$PengaturanSinkronTableCreateCompanionBuilder,
      $$PengaturanSinkronTableUpdateCompanionBuilder,
      (
        PengaturanSinkronData,
        BaseReferences<
          _$AppDatabase,
          $PengaturanSinkronTable,
          PengaturanSinkronData
        >,
      ),
      PengaturanSinkronData,
      PrefetchHooks Function()
    >;
typedef $$KemajuanEdukasiTableCreateCompanionBuilder =
    KemajuanEdukasiCompanion Function({
      required String penggunaId,
      required int nomorMateri,
      Value<DateTime?> dibacaPada,
      Value<int?> nilaiTerbaik,
      Value<int> rowid,
    });
typedef $$KemajuanEdukasiTableUpdateCompanionBuilder =
    KemajuanEdukasiCompanion Function({
      Value<String> penggunaId,
      Value<int> nomorMateri,
      Value<DateTime?> dibacaPada,
      Value<int?> nilaiTerbaik,
      Value<int> rowid,
    });

class $$KemajuanEdukasiTableFilterComposer
    extends Composer<_$AppDatabase, $KemajuanEdukasiTable> {
  $$KemajuanEdukasiTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get penggunaId => $composableBuilder(
    column: $table.penggunaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nomorMateri => $composableBuilder(
    column: $table.nomorMateri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dibacaPada => $composableBuilder(
    column: $table.dibacaPada,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nilaiTerbaik => $composableBuilder(
    column: $table.nilaiTerbaik,
    builder: (column) => ColumnFilters(column),
  );
}

class $$KemajuanEdukasiTableOrderingComposer
    extends Composer<_$AppDatabase, $KemajuanEdukasiTable> {
  $$KemajuanEdukasiTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get penggunaId => $composableBuilder(
    column: $table.penggunaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nomorMateri => $composableBuilder(
    column: $table.nomorMateri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dibacaPada => $composableBuilder(
    column: $table.dibacaPada,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nilaiTerbaik => $composableBuilder(
    column: $table.nilaiTerbaik,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$KemajuanEdukasiTableAnnotationComposer
    extends Composer<_$AppDatabase, $KemajuanEdukasiTable> {
  $$KemajuanEdukasiTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get penggunaId => $composableBuilder(
    column: $table.penggunaId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get nomorMateri => $composableBuilder(
    column: $table.nomorMateri,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get dibacaPada => $composableBuilder(
    column: $table.dibacaPada,
    builder: (column) => column,
  );

  GeneratedColumn<int> get nilaiTerbaik => $composableBuilder(
    column: $table.nilaiTerbaik,
    builder: (column) => column,
  );
}

class $$KemajuanEdukasiTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KemajuanEdukasiTable,
          KemajuanEdukasiData,
          $$KemajuanEdukasiTableFilterComposer,
          $$KemajuanEdukasiTableOrderingComposer,
          $$KemajuanEdukasiTableAnnotationComposer,
          $$KemajuanEdukasiTableCreateCompanionBuilder,
          $$KemajuanEdukasiTableUpdateCompanionBuilder,
          (
            KemajuanEdukasiData,
            BaseReferences<
              _$AppDatabase,
              $KemajuanEdukasiTable,
              KemajuanEdukasiData
            >,
          ),
          KemajuanEdukasiData,
          PrefetchHooks Function()
        > {
  $$KemajuanEdukasiTableTableManager(
    _$AppDatabase db,
    $KemajuanEdukasiTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KemajuanEdukasiTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KemajuanEdukasiTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KemajuanEdukasiTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> penggunaId = const Value.absent(),
                Value<int> nomorMateri = const Value.absent(),
                Value<DateTime?> dibacaPada = const Value.absent(),
                Value<int?> nilaiTerbaik = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => KemajuanEdukasiCompanion(
                penggunaId: penggunaId,
                nomorMateri: nomorMateri,
                dibacaPada: dibacaPada,
                nilaiTerbaik: nilaiTerbaik,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String penggunaId,
                required int nomorMateri,
                Value<DateTime?> dibacaPada = const Value.absent(),
                Value<int?> nilaiTerbaik = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => KemajuanEdukasiCompanion.insert(
                penggunaId: penggunaId,
                nomorMateri: nomorMateri,
                dibacaPada: dibacaPada,
                nilaiTerbaik: nilaiTerbaik,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$KemajuanEdukasiTable, KemajuanEdukasiData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $KemajuanEdukasiTable,
                    KemajuanEdukasiData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$KemajuanEdukasiTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KemajuanEdukasiTable,
      KemajuanEdukasiData,
      $$KemajuanEdukasiTableFilterComposer,
      $$KemajuanEdukasiTableOrderingComposer,
      $$KemajuanEdukasiTableAnnotationComposer,
      $$KemajuanEdukasiTableCreateCompanionBuilder,
      $$KemajuanEdukasiTableUpdateCompanionBuilder,
      (
        KemajuanEdukasiData,
        BaseReferences<
          _$AppDatabase,
          $KemajuanEdukasiTable,
          KemajuanEdukasiData
        >,
      ),
      KemajuanEdukasiData,
      PrefetchHooks Function()
    >;
typedef $$PeriodeHaidTableCreateCompanionBuilder =
    PeriodeHaidCompanion Function({
      required String id,
      required String penggunaId,
      required String mulai,
      Value<String?> selesai,
      Value<DateTime?> dihapusPada,
      required DateTime dibuatPada,
      required DateTime diperbaruiPada,
      Value<int> rowid,
    });
typedef $$PeriodeHaidTableUpdateCompanionBuilder =
    PeriodeHaidCompanion Function({
      Value<String> id,
      Value<String> penggunaId,
      Value<String> mulai,
      Value<String?> selesai,
      Value<DateTime?> dihapusPada,
      Value<DateTime> dibuatPada,
      Value<DateTime> diperbaruiPada,
      Value<int> rowid,
    });

class $$PeriodeHaidTableFilterComposer
    extends Composer<_$AppDatabase, $PeriodeHaidTable> {
  $$PeriodeHaidTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get penggunaId => $composableBuilder(
    column: $table.penggunaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mulai => $composableBuilder(
    column: $table.mulai,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get selesai => $composableBuilder(
    column: $table.selesai,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dihapusPada => $composableBuilder(
    column: $table.dihapusPada,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dibuatPada => $composableBuilder(
    column: $table.dibuatPada,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get diperbaruiPada => $composableBuilder(
    column: $table.diperbaruiPada,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PeriodeHaidTableOrderingComposer
    extends Composer<_$AppDatabase, $PeriodeHaidTable> {
  $$PeriodeHaidTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get penggunaId => $composableBuilder(
    column: $table.penggunaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mulai => $composableBuilder(
    column: $table.mulai,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get selesai => $composableBuilder(
    column: $table.selesai,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dihapusPada => $composableBuilder(
    column: $table.dihapusPada,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dibuatPada => $composableBuilder(
    column: $table.dibuatPada,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get diperbaruiPada => $composableBuilder(
    column: $table.diperbaruiPada,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PeriodeHaidTableAnnotationComposer
    extends Composer<_$AppDatabase, $PeriodeHaidTable> {
  $$PeriodeHaidTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get penggunaId => $composableBuilder(
    column: $table.penggunaId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mulai =>
      $composableBuilder(column: $table.mulai, builder: (column) => column);

  GeneratedColumn<String> get selesai =>
      $composableBuilder(column: $table.selesai, builder: (column) => column);

  GeneratedColumn<DateTime> get dihapusPada => $composableBuilder(
    column: $table.dihapusPada,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get dibuatPada => $composableBuilder(
    column: $table.dibuatPada,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get diperbaruiPada => $composableBuilder(
    column: $table.diperbaruiPada,
    builder: (column) => column,
  );
}

class $$PeriodeHaidTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PeriodeHaidTable,
          PeriodeHaidData,
          $$PeriodeHaidTableFilterComposer,
          $$PeriodeHaidTableOrderingComposer,
          $$PeriodeHaidTableAnnotationComposer,
          $$PeriodeHaidTableCreateCompanionBuilder,
          $$PeriodeHaidTableUpdateCompanionBuilder,
          (
            PeriodeHaidData,
            BaseReferences<_$AppDatabase, $PeriodeHaidTable, PeriodeHaidData>,
          ),
          PeriodeHaidData,
          PrefetchHooks Function()
        > {
  $$PeriodeHaidTableTableManager(_$AppDatabase db, $PeriodeHaidTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PeriodeHaidTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PeriodeHaidTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PeriodeHaidTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> penggunaId = const Value.absent(),
                Value<String> mulai = const Value.absent(),
                Value<String?> selesai = const Value.absent(),
                Value<DateTime?> dihapusPada = const Value.absent(),
                Value<DateTime> dibuatPada = const Value.absent(),
                Value<DateTime> diperbaruiPada = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PeriodeHaidCompanion(
                id: id,
                penggunaId: penggunaId,
                mulai: mulai,
                selesai: selesai,
                dihapusPada: dihapusPada,
                dibuatPada: dibuatPada,
                diperbaruiPada: diperbaruiPada,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String penggunaId,
                required String mulai,
                Value<String?> selesai = const Value.absent(),
                Value<DateTime?> dihapusPada = const Value.absent(),
                required DateTime dibuatPada,
                required DateTime diperbaruiPada,
                Value<int> rowid = const Value.absent(),
              }) => PeriodeHaidCompanion.insert(
                id: id,
                penggunaId: penggunaId,
                mulai: mulai,
                selesai: selesai,
                dihapusPada: dihapusPada,
                dibuatPada: dibuatPada,
                diperbaruiPada: diperbaruiPada,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PeriodeHaidTable, PeriodeHaidData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PeriodeHaidTable,
                    PeriodeHaidData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PeriodeHaidTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PeriodeHaidTable,
      PeriodeHaidData,
      $$PeriodeHaidTableFilterComposer,
      $$PeriodeHaidTableOrderingComposer,
      $$PeriodeHaidTableAnnotationComposer,
      $$PeriodeHaidTableCreateCompanionBuilder,
      $$PeriodeHaidTableUpdateCompanionBuilder,
      (
        PeriodeHaidData,
        BaseReferences<_$AppDatabase, $PeriodeHaidTable, PeriodeHaidData>,
      ),
      PeriodeHaidData,
      PrefetchHooks Function()
    >;
typedef $$ProfilPenggunaTableCreateCompanionBuilder =
    ProfilPenggunaCompanion Function({
      required String penggunaId,
      Value<bool?> pernahHaid,
      Value<DateTime?> diperbaruiPada,
      Value<bool> kartuTanyaDitutup,
      Value<bool> panduanDitampilkan,
      Value<int> rowid,
    });
typedef $$ProfilPenggunaTableUpdateCompanionBuilder =
    ProfilPenggunaCompanion Function({
      Value<String> penggunaId,
      Value<bool?> pernahHaid,
      Value<DateTime?> diperbaruiPada,
      Value<bool> kartuTanyaDitutup,
      Value<bool> panduanDitampilkan,
      Value<int> rowid,
    });

class $$ProfilPenggunaTableFilterComposer
    extends Composer<_$AppDatabase, $ProfilPenggunaTable> {
  $$ProfilPenggunaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get penggunaId => $composableBuilder(
    column: $table.penggunaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get pernahHaid => $composableBuilder(
    column: $table.pernahHaid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get diperbaruiPada => $composableBuilder(
    column: $table.diperbaruiPada,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get kartuTanyaDitutup => $composableBuilder(
    column: $table.kartuTanyaDitutup,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get panduanDitampilkan => $composableBuilder(
    column: $table.panduanDitampilkan,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProfilPenggunaTableOrderingComposer
    extends Composer<_$AppDatabase, $ProfilPenggunaTable> {
  $$ProfilPenggunaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get penggunaId => $composableBuilder(
    column: $table.penggunaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get pernahHaid => $composableBuilder(
    column: $table.pernahHaid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get diperbaruiPada => $composableBuilder(
    column: $table.diperbaruiPada,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get kartuTanyaDitutup => $composableBuilder(
    column: $table.kartuTanyaDitutup,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get panduanDitampilkan => $composableBuilder(
    column: $table.panduanDitampilkan,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProfilPenggunaTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProfilPenggunaTable> {
  $$ProfilPenggunaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get penggunaId => $composableBuilder(
    column: $table.penggunaId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get pernahHaid => $composableBuilder(
    column: $table.pernahHaid,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get diperbaruiPada => $composableBuilder(
    column: $table.diperbaruiPada,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get kartuTanyaDitutup => $composableBuilder(
    column: $table.kartuTanyaDitutup,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get panduanDitampilkan => $composableBuilder(
    column: $table.panduanDitampilkan,
    builder: (column) => column,
  );
}

class $$ProfilPenggunaTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProfilPenggunaTable,
          ProfilPenggunaData,
          $$ProfilPenggunaTableFilterComposer,
          $$ProfilPenggunaTableOrderingComposer,
          $$ProfilPenggunaTableAnnotationComposer,
          $$ProfilPenggunaTableCreateCompanionBuilder,
          $$ProfilPenggunaTableUpdateCompanionBuilder,
          (
            ProfilPenggunaData,
            BaseReferences<
              _$AppDatabase,
              $ProfilPenggunaTable,
              ProfilPenggunaData
            >,
          ),
          ProfilPenggunaData,
          PrefetchHooks Function()
        > {
  $$ProfilPenggunaTableTableManager(
    _$AppDatabase db,
    $ProfilPenggunaTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProfilPenggunaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProfilPenggunaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProfilPenggunaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> penggunaId = const Value.absent(),
                Value<bool?> pernahHaid = const Value.absent(),
                Value<DateTime?> diperbaruiPada = const Value.absent(),
                Value<bool> kartuTanyaDitutup = const Value.absent(),
                Value<bool> panduanDitampilkan = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProfilPenggunaCompanion(
                penggunaId: penggunaId,
                pernahHaid: pernahHaid,
                diperbaruiPada: diperbaruiPada,
                kartuTanyaDitutup: kartuTanyaDitutup,
                panduanDitampilkan: panduanDitampilkan,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String penggunaId,
                Value<bool?> pernahHaid = const Value.absent(),
                Value<DateTime?> diperbaruiPada = const Value.absent(),
                Value<bool> kartuTanyaDitutup = const Value.absent(),
                Value<bool> panduanDitampilkan = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProfilPenggunaCompanion.insert(
                penggunaId: penggunaId,
                pernahHaid: pernahHaid,
                diperbaruiPada: diperbaruiPada,
                kartuTanyaDitutup: kartuTanyaDitutup,
                panduanDitampilkan: panduanDitampilkan,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProfilPenggunaTable, ProfilPenggunaData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ProfilPenggunaTable,
                    ProfilPenggunaData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProfilPenggunaTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProfilPenggunaTable,
      ProfilPenggunaData,
      $$ProfilPenggunaTableFilterComposer,
      $$ProfilPenggunaTableOrderingComposer,
      $$ProfilPenggunaTableAnnotationComposer,
      $$ProfilPenggunaTableCreateCompanionBuilder,
      $$ProfilPenggunaTableUpdateCompanionBuilder,
      (
        ProfilPenggunaData,
        BaseReferences<_$AppDatabase, $ProfilPenggunaTable, ProfilPenggunaData>,
      ),
      ProfilPenggunaData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$JadwalTableTableManager get jadwal =>
      $$JadwalTableTableManager(_db, _db.jadwal);
  $$LogMinumTableTableManager get logMinum =>
      $$LogMinumTableTableManager(_db, _db.logMinum);
  $$TundaTableTableManager get tunda =>
      $$TundaTableTableManager(_db, _db.tunda);
  $$AntreanKirimTableTableManager get antreanKirim =>
      $$AntreanKirimTableTableManager(_db, _db.antreanKirim);
  $$PengaturanSinkronTableTableManager get pengaturanSinkron =>
      $$PengaturanSinkronTableTableManager(_db, _db.pengaturanSinkron);
  $$KemajuanEdukasiTableTableManager get kemajuanEdukasi =>
      $$KemajuanEdukasiTableTableManager(_db, _db.kemajuanEdukasi);
  $$PeriodeHaidTableTableManager get periodeHaid =>
      $$PeriodeHaidTableTableManager(_db, _db.periodeHaid);
  $$ProfilPenggunaTableTableManager get profilPengguna =>
      $$ProfilPenggunaTableTableManager(_db, _db.profilPengguna);
}
