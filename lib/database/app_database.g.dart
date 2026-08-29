// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $InventoryRowsTable extends InventoryRows
    with TableInfo<$InventoryRowsTable, InventoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InventoryRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _assetKeyMeta = const VerificationMeta(
    'assetKey',
  );
  @override
  late final GeneratedColumn<String> assetKey = GeneratedColumn<String>(
    'asset_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemTypeMeta = const VerificationMeta(
    'itemType',
  );
  @override
  late final GeneratedColumn<String> itemType = GeneratedColumn<String>(
    'item_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _glpiIdMeta = const VerificationMeta('glpiId');
  @override
  late final GeneratedColumn<int> glpiId = GeneratedColumn<int>(
    'glpi_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _serialMeta = const VerificationMeta('serial');
  @override
  late final GeneratedColumn<String> serial = GeneratedColumn<String>(
    'serial',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _inventoryNumberMeta = const VerificationMeta(
    'inventoryNumber',
  );
  @override
  late final GeneratedColumn<String> inventoryNumber = GeneratedColumn<String>(
    'inventory_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _ownerNameMeta = const VerificationMeta(
    'ownerName',
  );
  @override
  late final GeneratedColumn<String> ownerName = GeneratedColumn<String>(
    'owner_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _searchTextMeta = const VerificationMeta(
    'searchText',
  );
  @override
  late final GeneratedColumn<String> searchText = GeneratedColumn<String>(
    'search_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rawJsonMeta = const VerificationMeta(
    'rawJson',
  );
  @override
  late final GeneratedColumn<String> rawJson = GeneratedColumn<String>(
    'raw_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncGenerationMeta = const VerificationMeta(
    'syncGeneration',
  );
  @override
  late final GeneratedColumn<int> syncGeneration = GeneratedColumn<int>(
    'sync_generation',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    assetKey,
    itemType,
    glpiId,
    name,
    serial,
    inventoryNumber,
    ownerName,
    searchText,
    rawJson,
    syncGeneration,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'inventory_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<InventoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('asset_key')) {
      context.handle(
        _assetKeyMeta,
        assetKey.isAcceptableOrUnknown(data['asset_key']!, _assetKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_assetKeyMeta);
    }
    if (data.containsKey('item_type')) {
      context.handle(
        _itemTypeMeta,
        itemType.isAcceptableOrUnknown(data['item_type']!, _itemTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_itemTypeMeta);
    }
    if (data.containsKey('glpi_id')) {
      context.handle(
        _glpiIdMeta,
        glpiId.isAcceptableOrUnknown(data['glpi_id']!, _glpiIdMeta),
      );
    } else if (isInserting) {
      context.missing(_glpiIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('serial')) {
      context.handle(
        _serialMeta,
        serial.isAcceptableOrUnknown(data['serial']!, _serialMeta),
      );
    }
    if (data.containsKey('inventory_number')) {
      context.handle(
        _inventoryNumberMeta,
        inventoryNumber.isAcceptableOrUnknown(
          data['inventory_number']!,
          _inventoryNumberMeta,
        ),
      );
    }
    if (data.containsKey('owner_name')) {
      context.handle(
        _ownerNameMeta,
        ownerName.isAcceptableOrUnknown(data['owner_name']!, _ownerNameMeta),
      );
    }
    if (data.containsKey('search_text')) {
      context.handle(
        _searchTextMeta,
        searchText.isAcceptableOrUnknown(data['search_text']!, _searchTextMeta),
      );
    } else if (isInserting) {
      context.missing(_searchTextMeta);
    }
    if (data.containsKey('raw_json')) {
      context.handle(
        _rawJsonMeta,
        rawJson.isAcceptableOrUnknown(data['raw_json']!, _rawJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_rawJsonMeta);
    }
    if (data.containsKey('sync_generation')) {
      context.handle(
        _syncGenerationMeta,
        syncGeneration.isAcceptableOrUnknown(
          data['sync_generation']!,
          _syncGenerationMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_syncGenerationMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {assetKey};
  @override
  InventoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InventoryRow(
      assetKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asset_key'],
      )!,
      itemType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_type'],
      )!,
      glpiId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}glpi_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      serial: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}serial'],
      )!,
      inventoryNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}inventory_number'],
      )!,
      ownerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_name'],
      )!,
      searchText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}search_text'],
      )!,
      rawJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_json'],
      )!,
      syncGeneration: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_generation'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $InventoryRowsTable createAlias(String alias) {
    return $InventoryRowsTable(attachedDatabase, alias);
  }
}

class InventoryRow extends DataClass implements Insertable<InventoryRow> {
  final String assetKey;
  final String itemType;
  final int glpiId;
  final String name;
  final String serial;
  final String inventoryNumber;
  final String ownerName;
  final String searchText;
  final String rawJson;
  final int syncGeneration;
  final DateTime updatedAt;
  const InventoryRow({
    required this.assetKey,
    required this.itemType,
    required this.glpiId,
    required this.name,
    required this.serial,
    required this.inventoryNumber,
    required this.ownerName,
    required this.searchText,
    required this.rawJson,
    required this.syncGeneration,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['asset_key'] = Variable<String>(assetKey);
    map['item_type'] = Variable<String>(itemType);
    map['glpi_id'] = Variable<int>(glpiId);
    map['name'] = Variable<String>(name);
    map['serial'] = Variable<String>(serial);
    map['inventory_number'] = Variable<String>(inventoryNumber);
    map['owner_name'] = Variable<String>(ownerName);
    map['search_text'] = Variable<String>(searchText);
    map['raw_json'] = Variable<String>(rawJson);
    map['sync_generation'] = Variable<int>(syncGeneration);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  InventoryRowsCompanion toCompanion(bool nullToAbsent) {
    return InventoryRowsCompanion(
      assetKey: Value(assetKey),
      itemType: Value(itemType),
      glpiId: Value(glpiId),
      name: Value(name),
      serial: Value(serial),
      inventoryNumber: Value(inventoryNumber),
      ownerName: Value(ownerName),
      searchText: Value(searchText),
      rawJson: Value(rawJson),
      syncGeneration: Value(syncGeneration),
      updatedAt: Value(updatedAt),
    );
  }

  factory InventoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InventoryRow(
      assetKey: serializer.fromJson<String>(json['assetKey']),
      itemType: serializer.fromJson<String>(json['itemType']),
      glpiId: serializer.fromJson<int>(json['glpiId']),
      name: serializer.fromJson<String>(json['name']),
      serial: serializer.fromJson<String>(json['serial']),
      inventoryNumber: serializer.fromJson<String>(json['inventoryNumber']),
      ownerName: serializer.fromJson<String>(json['ownerName']),
      searchText: serializer.fromJson<String>(json['searchText']),
      rawJson: serializer.fromJson<String>(json['rawJson']),
      syncGeneration: serializer.fromJson<int>(json['syncGeneration']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'assetKey': serializer.toJson<String>(assetKey),
      'itemType': serializer.toJson<String>(itemType),
      'glpiId': serializer.toJson<int>(glpiId),
      'name': serializer.toJson<String>(name),
      'serial': serializer.toJson<String>(serial),
      'inventoryNumber': serializer.toJson<String>(inventoryNumber),
      'ownerName': serializer.toJson<String>(ownerName),
      'searchText': serializer.toJson<String>(searchText),
      'rawJson': serializer.toJson<String>(rawJson),
      'syncGeneration': serializer.toJson<int>(syncGeneration),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  InventoryRow copyWith({
    String? assetKey,
    String? itemType,
    int? glpiId,
    String? name,
    String? serial,
    String? inventoryNumber,
    String? ownerName,
    String? searchText,
    String? rawJson,
    int? syncGeneration,
    DateTime? updatedAt,
  }) => InventoryRow(
    assetKey: assetKey ?? this.assetKey,
    itemType: itemType ?? this.itemType,
    glpiId: glpiId ?? this.glpiId,
    name: name ?? this.name,
    serial: serial ?? this.serial,
    inventoryNumber: inventoryNumber ?? this.inventoryNumber,
    ownerName: ownerName ?? this.ownerName,
    searchText: searchText ?? this.searchText,
    rawJson: rawJson ?? this.rawJson,
    syncGeneration: syncGeneration ?? this.syncGeneration,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  InventoryRow copyWithCompanion(InventoryRowsCompanion data) {
    return InventoryRow(
      assetKey: data.assetKey.present ? data.assetKey.value : this.assetKey,
      itemType: data.itemType.present ? data.itemType.value : this.itemType,
      glpiId: data.glpiId.present ? data.glpiId.value : this.glpiId,
      name: data.name.present ? data.name.value : this.name,
      serial: data.serial.present ? data.serial.value : this.serial,
      inventoryNumber: data.inventoryNumber.present
          ? data.inventoryNumber.value
          : this.inventoryNumber,
      ownerName: data.ownerName.present ? data.ownerName.value : this.ownerName,
      searchText: data.searchText.present
          ? data.searchText.value
          : this.searchText,
      rawJson: data.rawJson.present ? data.rawJson.value : this.rawJson,
      syncGeneration: data.syncGeneration.present
          ? data.syncGeneration.value
          : this.syncGeneration,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InventoryRow(')
          ..write('assetKey: $assetKey, ')
          ..write('itemType: $itemType, ')
          ..write('glpiId: $glpiId, ')
          ..write('name: $name, ')
          ..write('serial: $serial, ')
          ..write('inventoryNumber: $inventoryNumber, ')
          ..write('ownerName: $ownerName, ')
          ..write('searchText: $searchText, ')
          ..write('rawJson: $rawJson, ')
          ..write('syncGeneration: $syncGeneration, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    assetKey,
    itemType,
    glpiId,
    name,
    serial,
    inventoryNumber,
    ownerName,
    searchText,
    rawJson,
    syncGeneration,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InventoryRow &&
          other.assetKey == this.assetKey &&
          other.itemType == this.itemType &&
          other.glpiId == this.glpiId &&
          other.name == this.name &&
          other.serial == this.serial &&
          other.inventoryNumber == this.inventoryNumber &&
          other.ownerName == this.ownerName &&
          other.searchText == this.searchText &&
          other.rawJson == this.rawJson &&
          other.syncGeneration == this.syncGeneration &&
          other.updatedAt == this.updatedAt);
}

class InventoryRowsCompanion extends UpdateCompanion<InventoryRow> {
  final Value<String> assetKey;
  final Value<String> itemType;
  final Value<int> glpiId;
  final Value<String> name;
  final Value<String> serial;
  final Value<String> inventoryNumber;
  final Value<String> ownerName;
  final Value<String> searchText;
  final Value<String> rawJson;
  final Value<int> syncGeneration;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const InventoryRowsCompanion({
    this.assetKey = const Value.absent(),
    this.itemType = const Value.absent(),
    this.glpiId = const Value.absent(),
    this.name = const Value.absent(),
    this.serial = const Value.absent(),
    this.inventoryNumber = const Value.absent(),
    this.ownerName = const Value.absent(),
    this.searchText = const Value.absent(),
    this.rawJson = const Value.absent(),
    this.syncGeneration = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InventoryRowsCompanion.insert({
    required String assetKey,
    required String itemType,
    required int glpiId,
    this.name = const Value.absent(),
    this.serial = const Value.absent(),
    this.inventoryNumber = const Value.absent(),
    this.ownerName = const Value.absent(),
    required String searchText,
    required String rawJson,
    required int syncGeneration,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : assetKey = Value(assetKey),
       itemType = Value(itemType),
       glpiId = Value(glpiId),
       searchText = Value(searchText),
       rawJson = Value(rawJson),
       syncGeneration = Value(syncGeneration),
       updatedAt = Value(updatedAt);
  static Insertable<InventoryRow> custom({
    Expression<String>? assetKey,
    Expression<String>? itemType,
    Expression<int>? glpiId,
    Expression<String>? name,
    Expression<String>? serial,
    Expression<String>? inventoryNumber,
    Expression<String>? ownerName,
    Expression<String>? searchText,
    Expression<String>? rawJson,
    Expression<int>? syncGeneration,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (assetKey != null) 'asset_key': assetKey,
      if (itemType != null) 'item_type': itemType,
      if (glpiId != null) 'glpi_id': glpiId,
      if (name != null) 'name': name,
      if (serial != null) 'serial': serial,
      if (inventoryNumber != null) 'inventory_number': inventoryNumber,
      if (ownerName != null) 'owner_name': ownerName,
      if (searchText != null) 'search_text': searchText,
      if (rawJson != null) 'raw_json': rawJson,
      if (syncGeneration != null) 'sync_generation': syncGeneration,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InventoryRowsCompanion copyWith({
    Value<String>? assetKey,
    Value<String>? itemType,
    Value<int>? glpiId,
    Value<String>? name,
    Value<String>? serial,
    Value<String>? inventoryNumber,
    Value<String>? ownerName,
    Value<String>? searchText,
    Value<String>? rawJson,
    Value<int>? syncGeneration,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return InventoryRowsCompanion(
      assetKey: assetKey ?? this.assetKey,
      itemType: itemType ?? this.itemType,
      glpiId: glpiId ?? this.glpiId,
      name: name ?? this.name,
      serial: serial ?? this.serial,
      inventoryNumber: inventoryNumber ?? this.inventoryNumber,
      ownerName: ownerName ?? this.ownerName,
      searchText: searchText ?? this.searchText,
      rawJson: rawJson ?? this.rawJson,
      syncGeneration: syncGeneration ?? this.syncGeneration,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (assetKey.present) {
      map['asset_key'] = Variable<String>(assetKey.value);
    }
    if (itemType.present) {
      map['item_type'] = Variable<String>(itemType.value);
    }
    if (glpiId.present) {
      map['glpi_id'] = Variable<int>(glpiId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (serial.present) {
      map['serial'] = Variable<String>(serial.value);
    }
    if (inventoryNumber.present) {
      map['inventory_number'] = Variable<String>(inventoryNumber.value);
    }
    if (ownerName.present) {
      map['owner_name'] = Variable<String>(ownerName.value);
    }
    if (searchText.present) {
      map['search_text'] = Variable<String>(searchText.value);
    }
    if (rawJson.present) {
      map['raw_json'] = Variable<String>(rawJson.value);
    }
    if (syncGeneration.present) {
      map['sync_generation'] = Variable<int>(syncGeneration.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InventoryRowsCompanion(')
          ..write('assetKey: $assetKey, ')
          ..write('itemType: $itemType, ')
          ..write('glpiId: $glpiId, ')
          ..write('name: $name, ')
          ..write('serial: $serial, ')
          ..write('inventoryNumber: $inventoryNumber, ')
          ..write('ownerName: $ownerName, ')
          ..write('searchText: $searchText, ')
          ..write('rawJson: $rawJson, ')
          ..write('syncGeneration: $syncGeneration, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OfflineQueueRowsTable extends OfflineQueueRows
    with TableInfo<$OfflineQueueRowsTable, OfflineQueueRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OfflineQueueRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta(
    'idempotencyKey',
  );
  @override
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _actionTypeMeta = const VerificationMeta(
    'actionType',
  );
  @override
  late final GeneratedColumn<int> actionType = GeneratedColumn<int>(
    'action_type',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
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
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    idempotencyKey,
    actionType,
    payloadJson,
    status,
    attempts,
    lastError,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'offline_queue_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<OfflineQueueRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(
          data['idempotency_key']!,
          _idempotencyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idempotencyKeyMeta);
    }
    if (data.containsKey('action_type')) {
      context.handle(
        _actionTypeMeta,
        actionType.isAcceptableOrUnknown(data['action_type']!, _actionTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_actionTypeMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OfflineQueueRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OfflineQueueRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      actionType: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}action_type'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $OfflineQueueRowsTable createAlias(String alias) {
    return $OfflineQueueRowsTable(attachedDatabase, alias);
  }
}

class OfflineQueueRow extends DataClass implements Insertable<OfflineQueueRow> {
  final String id;
  final String idempotencyKey;
  final int actionType;
  final String payloadJson;
  final String status;
  final int attempts;
  final String? lastError;
  final DateTime createdAt;
  final DateTime updatedAt;
  const OfflineQueueRow({
    required this.id,
    required this.idempotencyKey,
    required this.actionType,
    required this.payloadJson,
    required this.status,
    required this.attempts,
    this.lastError,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    map['action_type'] = Variable<int>(actionType);
    map['payload_json'] = Variable<String>(payloadJson);
    map['status'] = Variable<String>(status);
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  OfflineQueueRowsCompanion toCompanion(bool nullToAbsent) {
    return OfflineQueueRowsCompanion(
      id: Value(id),
      idempotencyKey: Value(idempotencyKey),
      actionType: Value(actionType),
      payloadJson: Value(payloadJson),
      status: Value(status),
      attempts: Value(attempts),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory OfflineQueueRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OfflineQueueRow(
      id: serializer.fromJson<String>(json['id']),
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      actionType: serializer.fromJson<int>(json['actionType']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      status: serializer.fromJson<String>(json['status']),
      attempts: serializer.fromJson<int>(json['attempts']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'actionType': serializer.toJson<int>(actionType),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'status': serializer.toJson<String>(status),
      'attempts': serializer.toJson<int>(attempts),
      'lastError': serializer.toJson<String?>(lastError),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  OfflineQueueRow copyWith({
    String? id,
    String? idempotencyKey,
    int? actionType,
    String? payloadJson,
    String? status,
    int? attempts,
    Value<String?> lastError = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => OfflineQueueRow(
    id: id ?? this.id,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    actionType: actionType ?? this.actionType,
    payloadJson: payloadJson ?? this.payloadJson,
    status: status ?? this.status,
    attempts: attempts ?? this.attempts,
    lastError: lastError.present ? lastError.value : this.lastError,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  OfflineQueueRow copyWithCompanion(OfflineQueueRowsCompanion data) {
    return OfflineQueueRow(
      id: data.id.present ? data.id.value : this.id,
      idempotencyKey: data.idempotencyKey.present
          ? data.idempotencyKey.value
          : this.idempotencyKey,
      actionType: data.actionType.present
          ? data.actionType.value
          : this.actionType,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      status: data.status.present ? data.status.value : this.status,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OfflineQueueRow(')
          ..write('id: $id, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('actionType: $actionType, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    idempotencyKey,
    actionType,
    payloadJson,
    status,
    attempts,
    lastError,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OfflineQueueRow &&
          other.id == this.id &&
          other.idempotencyKey == this.idempotencyKey &&
          other.actionType == this.actionType &&
          other.payloadJson == this.payloadJson &&
          other.status == this.status &&
          other.attempts == this.attempts &&
          other.lastError == this.lastError &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class OfflineQueueRowsCompanion extends UpdateCompanion<OfflineQueueRow> {
  final Value<String> id;
  final Value<String> idempotencyKey;
  final Value<int> actionType;
  final Value<String> payloadJson;
  final Value<String> status;
  final Value<int> attempts;
  final Value<String?> lastError;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const OfflineQueueRowsCompanion({
    this.id = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.actionType = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OfflineQueueRowsCompanion.insert({
    required String id,
    required String idempotencyKey,
    required int actionType,
    required String payloadJson,
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       idempotencyKey = Value(idempotencyKey),
       actionType = Value(actionType),
       payloadJson = Value(payloadJson),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<OfflineQueueRow> custom({
    Expression<String>? id,
    Expression<String>? idempotencyKey,
    Expression<int>? actionType,
    Expression<String>? payloadJson,
    Expression<String>? status,
    Expression<int>? attempts,
    Expression<String>? lastError,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (actionType != null) 'action_type': actionType,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (status != null) 'status': status,
      if (attempts != null) 'attempts': attempts,
      if (lastError != null) 'last_error': lastError,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OfflineQueueRowsCompanion copyWith({
    Value<String>? id,
    Value<String>? idempotencyKey,
    Value<int>? actionType,
    Value<String>? payloadJson,
    Value<String>? status,
    Value<int>? attempts,
    Value<String?>? lastError,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return OfflineQueueRowsCompanion(
      id: id ?? this.id,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      actionType: actionType ?? this.actionType,
      payloadJson: payloadJson ?? this.payloadJson,
      status: status ?? this.status,
      attempts: attempts ?? this.attempts,
      lastError: lastError ?? this.lastError,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (actionType.present) {
      map['action_type'] = Variable<int>(actionType.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OfflineQueueRowsCompanion(')
          ..write('id: $id, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('actionType: $actionType, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncStateRowsTable extends SyncStateRows
    with TableInfo<$SyncStateRowsTable, SyncStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStateRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _itemTypeMeta = const VerificationMeta(
    'itemType',
  );
  @override
  late final GeneratedColumn<String> itemType = GeneratedColumn<String>(
    'item_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastSuccessfulSyncMeta =
      const VerificationMeta('lastSuccessfulSync');
  @override
  late final GeneratedColumn<DateTime> lastSuccessfulSync =
      GeneratedColumn<DateTime>(
        'last_successful_sync',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastGenerationMeta = const VerificationMeta(
    'lastGeneration',
  );
  @override
  late final GeneratedColumn<int> lastGeneration = GeneratedColumn<int>(
    'last_generation',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    itemType,
    lastSuccessfulSync,
    lastGeneration,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_state_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('item_type')) {
      context.handle(
        _itemTypeMeta,
        itemType.isAcceptableOrUnknown(data['item_type']!, _itemTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_itemTypeMeta);
    }
    if (data.containsKey('last_successful_sync')) {
      context.handle(
        _lastSuccessfulSyncMeta,
        lastSuccessfulSync.isAcceptableOrUnknown(
          data['last_successful_sync']!,
          _lastSuccessfulSyncMeta,
        ),
      );
    }
    if (data.containsKey('last_generation')) {
      context.handle(
        _lastGenerationMeta,
        lastGeneration.isAcceptableOrUnknown(
          data['last_generation']!,
          _lastGenerationMeta,
        ),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {itemType};
  @override
  SyncStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateRow(
      itemType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_type'],
      )!,
      lastSuccessfulSync: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_successful_sync'],
      ),
      lastGeneration: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_generation'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  $SyncStateRowsTable createAlias(String alias) {
    return $SyncStateRowsTable(attachedDatabase, alias);
  }
}

class SyncStateRow extends DataClass implements Insertable<SyncStateRow> {
  final String itemType;
  final DateTime? lastSuccessfulSync;
  final int lastGeneration;
  final String? lastError;
  const SyncStateRow({
    required this.itemType,
    this.lastSuccessfulSync,
    required this.lastGeneration,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['item_type'] = Variable<String>(itemType);
    if (!nullToAbsent || lastSuccessfulSync != null) {
      map['last_successful_sync'] = Variable<DateTime>(lastSuccessfulSync);
    }
    map['last_generation'] = Variable<int>(lastGeneration);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  SyncStateRowsCompanion toCompanion(bool nullToAbsent) {
    return SyncStateRowsCompanion(
      itemType: Value(itemType),
      lastSuccessfulSync: lastSuccessfulSync == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSuccessfulSync),
      lastGeneration: Value(lastGeneration),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory SyncStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateRow(
      itemType: serializer.fromJson<String>(json['itemType']),
      lastSuccessfulSync: serializer.fromJson<DateTime?>(
        json['lastSuccessfulSync'],
      ),
      lastGeneration: serializer.fromJson<int>(json['lastGeneration']),
      lastError: serializer.fromJson<String?>(json['lastError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'itemType': serializer.toJson<String>(itemType),
      'lastSuccessfulSync': serializer.toJson<DateTime?>(lastSuccessfulSync),
      'lastGeneration': serializer.toJson<int>(lastGeneration),
      'lastError': serializer.toJson<String?>(lastError),
    };
  }

  SyncStateRow copyWith({
    String? itemType,
    Value<DateTime?> lastSuccessfulSync = const Value.absent(),
    int? lastGeneration,
    Value<String?> lastError = const Value.absent(),
  }) => SyncStateRow(
    itemType: itemType ?? this.itemType,
    lastSuccessfulSync: lastSuccessfulSync.present
        ? lastSuccessfulSync.value
        : this.lastSuccessfulSync,
    lastGeneration: lastGeneration ?? this.lastGeneration,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  SyncStateRow copyWithCompanion(SyncStateRowsCompanion data) {
    return SyncStateRow(
      itemType: data.itemType.present ? data.itemType.value : this.itemType,
      lastSuccessfulSync: data.lastSuccessfulSync.present
          ? data.lastSuccessfulSync.value
          : this.lastSuccessfulSync,
      lastGeneration: data.lastGeneration.present
          ? data.lastGeneration.value
          : this.lastGeneration,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateRow(')
          ..write('itemType: $itemType, ')
          ..write('lastSuccessfulSync: $lastSuccessfulSync, ')
          ..write('lastGeneration: $lastGeneration, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(itemType, lastSuccessfulSync, lastGeneration, lastError);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncStateRow &&
          other.itemType == this.itemType &&
          other.lastSuccessfulSync == this.lastSuccessfulSync &&
          other.lastGeneration == this.lastGeneration &&
          other.lastError == this.lastError);
}

class SyncStateRowsCompanion extends UpdateCompanion<SyncStateRow> {
  final Value<String> itemType;
  final Value<DateTime?> lastSuccessfulSync;
  final Value<int> lastGeneration;
  final Value<String?> lastError;
  final Value<int> rowid;
  const SyncStateRowsCompanion({
    this.itemType = const Value.absent(),
    this.lastSuccessfulSync = const Value.absent(),
    this.lastGeneration = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncStateRowsCompanion.insert({
    required String itemType,
    this.lastSuccessfulSync = const Value.absent(),
    this.lastGeneration = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : itemType = Value(itemType);
  static Insertable<SyncStateRow> custom({
    Expression<String>? itemType,
    Expression<DateTime>? lastSuccessfulSync,
    Expression<int>? lastGeneration,
    Expression<String>? lastError,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (itemType != null) 'item_type': itemType,
      if (lastSuccessfulSync != null)
        'last_successful_sync': lastSuccessfulSync,
      if (lastGeneration != null) 'last_generation': lastGeneration,
      if (lastError != null) 'last_error': lastError,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncStateRowsCompanion copyWith({
    Value<String>? itemType,
    Value<DateTime?>? lastSuccessfulSync,
    Value<int>? lastGeneration,
    Value<String?>? lastError,
    Value<int>? rowid,
  }) {
    return SyncStateRowsCompanion(
      itemType: itemType ?? this.itemType,
      lastSuccessfulSync: lastSuccessfulSync ?? this.lastSuccessfulSync,
      lastGeneration: lastGeneration ?? this.lastGeneration,
      lastError: lastError ?? this.lastError,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (itemType.present) {
      map['item_type'] = Variable<String>(itemType.value);
    }
    if (lastSuccessfulSync.present) {
      map['last_successful_sync'] = Variable<DateTime>(
        lastSuccessfulSync.value,
      );
    }
    if (lastGeneration.present) {
      map['last_generation'] = Variable<int>(lastGeneration.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateRowsCompanion(')
          ..write('itemType: $itemType, ')
          ..write('lastSuccessfulSync: $lastSuccessfulSync, ')
          ..write('lastGeneration: $lastGeneration, ')
          ..write('lastError: $lastError, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LookupCacheRowsTable extends LookupCacheRows
    with TableInfo<$LookupCacheRowsTable, LookupCacheRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LookupCacheRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _lookupTypeMeta = const VerificationMeta(
    'lookupType',
  );
  @override
  late final GeneratedColumn<String> lookupType = GeneratedColumn<String>(
    'lookup_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _glpiIdMeta = const VerificationMeta('glpiId');
  @override
  late final GeneratedColumn<int> glpiId = GeneratedColumn<int>(
    'glpi_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rawJsonMeta = const VerificationMeta(
    'rawJson',
  );
  @override
  late final GeneratedColumn<String> rawJson = GeneratedColumn<String>(
    'raw_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    lookupType,
    glpiId,
    name,
    rawJson,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lookup_cache_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<LookupCacheRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('lookup_type')) {
      context.handle(
        _lookupTypeMeta,
        lookupType.isAcceptableOrUnknown(data['lookup_type']!, _lookupTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_lookupTypeMeta);
    }
    if (data.containsKey('glpi_id')) {
      context.handle(
        _glpiIdMeta,
        glpiId.isAcceptableOrUnknown(data['glpi_id']!, _glpiIdMeta),
      );
    } else if (isInserting) {
      context.missing(_glpiIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('raw_json')) {
      context.handle(
        _rawJsonMeta,
        rawJson.isAcceptableOrUnknown(data['raw_json']!, _rawJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_rawJsonMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {lookupType, glpiId};
  @override
  LookupCacheRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LookupCacheRow(
      lookupType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lookup_type'],
      )!,
      glpiId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}glpi_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      rawJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LookupCacheRowsTable createAlias(String alias) {
    return $LookupCacheRowsTable(attachedDatabase, alias);
  }
}

class LookupCacheRow extends DataClass implements Insertable<LookupCacheRow> {
  final String lookupType;
  final int glpiId;
  final String name;
  final String rawJson;
  final DateTime updatedAt;
  const LookupCacheRow({
    required this.lookupType,
    required this.glpiId,
    required this.name,
    required this.rawJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['lookup_type'] = Variable<String>(lookupType);
    map['glpi_id'] = Variable<int>(glpiId);
    map['name'] = Variable<String>(name);
    map['raw_json'] = Variable<String>(rawJson);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LookupCacheRowsCompanion toCompanion(bool nullToAbsent) {
    return LookupCacheRowsCompanion(
      lookupType: Value(lookupType),
      glpiId: Value(glpiId),
      name: Value(name),
      rawJson: Value(rawJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory LookupCacheRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LookupCacheRow(
      lookupType: serializer.fromJson<String>(json['lookupType']),
      glpiId: serializer.fromJson<int>(json['glpiId']),
      name: serializer.fromJson<String>(json['name']),
      rawJson: serializer.fromJson<String>(json['rawJson']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'lookupType': serializer.toJson<String>(lookupType),
      'glpiId': serializer.toJson<int>(glpiId),
      'name': serializer.toJson<String>(name),
      'rawJson': serializer.toJson<String>(rawJson),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LookupCacheRow copyWith({
    String? lookupType,
    int? glpiId,
    String? name,
    String? rawJson,
    DateTime? updatedAt,
  }) => LookupCacheRow(
    lookupType: lookupType ?? this.lookupType,
    glpiId: glpiId ?? this.glpiId,
    name: name ?? this.name,
    rawJson: rawJson ?? this.rawJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LookupCacheRow copyWithCompanion(LookupCacheRowsCompanion data) {
    return LookupCacheRow(
      lookupType: data.lookupType.present
          ? data.lookupType.value
          : this.lookupType,
      glpiId: data.glpiId.present ? data.glpiId.value : this.glpiId,
      name: data.name.present ? data.name.value : this.name,
      rawJson: data.rawJson.present ? data.rawJson.value : this.rawJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LookupCacheRow(')
          ..write('lookupType: $lookupType, ')
          ..write('glpiId: $glpiId, ')
          ..write('name: $name, ')
          ..write('rawJson: $rawJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(lookupType, glpiId, name, rawJson, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LookupCacheRow &&
          other.lookupType == this.lookupType &&
          other.glpiId == this.glpiId &&
          other.name == this.name &&
          other.rawJson == this.rawJson &&
          other.updatedAt == this.updatedAt);
}

class LookupCacheRowsCompanion extends UpdateCompanion<LookupCacheRow> {
  final Value<String> lookupType;
  final Value<int> glpiId;
  final Value<String> name;
  final Value<String> rawJson;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LookupCacheRowsCompanion({
    this.lookupType = const Value.absent(),
    this.glpiId = const Value.absent(),
    this.name = const Value.absent(),
    this.rawJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LookupCacheRowsCompanion.insert({
    required String lookupType,
    required int glpiId,
    required String name,
    required String rawJson,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : lookupType = Value(lookupType),
       glpiId = Value(glpiId),
       name = Value(name),
       rawJson = Value(rawJson),
       updatedAt = Value(updatedAt);
  static Insertable<LookupCacheRow> custom({
    Expression<String>? lookupType,
    Expression<int>? glpiId,
    Expression<String>? name,
    Expression<String>? rawJson,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (lookupType != null) 'lookup_type': lookupType,
      if (glpiId != null) 'glpi_id': glpiId,
      if (name != null) 'name': name,
      if (rawJson != null) 'raw_json': rawJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LookupCacheRowsCompanion copyWith({
    Value<String>? lookupType,
    Value<int>? glpiId,
    Value<String>? name,
    Value<String>? rawJson,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return LookupCacheRowsCompanion(
      lookupType: lookupType ?? this.lookupType,
      glpiId: glpiId ?? this.glpiId,
      name: name ?? this.name,
      rawJson: rawJson ?? this.rawJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (lookupType.present) {
      map['lookup_type'] = Variable<String>(lookupType.value);
    }
    if (glpiId.present) {
      map['glpi_id'] = Variable<int>(glpiId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rawJson.present) {
      map['raw_json'] = Variable<String>(rawJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LookupCacheRowsCompanion(')
          ..write('lookupType: $lookupType, ')
          ..write('glpiId: $glpiId, ')
          ..write('name: $name, ')
          ..write('rawJson: $rawJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReceiptCacheRowsTable extends ReceiptCacheRows
    with TableInfo<$ReceiptCacheRowsTable, ReceiptCacheRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReceiptCacheRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ticketIdMeta = const VerificationMeta(
    'ticketId',
  );
  @override
  late final GeneratedColumn<int> ticketId = GeneratedColumn<int>(
    'ticket_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _requesterMeta = const VerificationMeta(
    'requester',
  );
  @override
  late final GeneratedColumn<String> requester = GeneratedColumn<String>(
    'requester',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _requesterIdMeta = const VerificationMeta(
    'requesterId',
  );
  @override
  late final GeneratedColumn<int> requesterId = GeneratedColumn<int>(
    'requester_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _assetLinksJsonMeta = const VerificationMeta(
    'assetLinksJson',
  );
  @override
  late final GeneratedColumn<String> assetLinksJson = GeneratedColumn<String>(
    'asset_links_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ticketStatusMeta = const VerificationMeta(
    'ticketStatus',
  );
  @override
  late final GeneratedColumn<int> ticketStatus = GeneratedColumn<int>(
    'ticket_status',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ticketId,
    code,
    requester,
    requesterId,
    description,
    assetLinksJson,
    ticketStatus,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'receipt_cache_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReceiptCacheRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('ticket_id')) {
      context.handle(
        _ticketIdMeta,
        ticketId.isAcceptableOrUnknown(data['ticket_id']!, _ticketIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ticketIdMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('requester')) {
      context.handle(
        _requesterMeta,
        requester.isAcceptableOrUnknown(data['requester']!, _requesterMeta),
      );
    } else if (isInserting) {
      context.missing(_requesterMeta);
    }
    if (data.containsKey('requester_id')) {
      context.handle(
        _requesterIdMeta,
        requesterId.isAcceptableOrUnknown(
          data['requester_id']!,
          _requesterIdMeta,
        ),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('asset_links_json')) {
      context.handle(
        _assetLinksJsonMeta,
        assetLinksJson.isAcceptableOrUnknown(
          data['asset_links_json']!,
          _assetLinksJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_assetLinksJsonMeta);
    }
    if (data.containsKey('ticket_status')) {
      context.handle(
        _ticketStatusMeta,
        ticketStatus.isAcceptableOrUnknown(
          data['ticket_status']!,
          _ticketStatusMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ticketStatusMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReceiptCacheRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReceiptCacheRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ticketId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ticket_id'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      requester: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}requester'],
      )!,
      requesterId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}requester_id'],
      ),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      assetLinksJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asset_links_json'],
      )!,
      ticketStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ticket_status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ReceiptCacheRowsTable createAlias(String alias) {
    return $ReceiptCacheRowsTable(attachedDatabase, alias);
  }
}

class ReceiptCacheRow extends DataClass implements Insertable<ReceiptCacheRow> {
  final String id;
  final int ticketId;
  final String code;
  final String requester;
  final int? requesterId;
  final String description;
  final String assetLinksJson;
  final int ticketStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ReceiptCacheRow({
    required this.id,
    required this.ticketId,
    required this.code,
    required this.requester,
    this.requesterId,
    required this.description,
    required this.assetLinksJson,
    required this.ticketStatus,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['ticket_id'] = Variable<int>(ticketId);
    map['code'] = Variable<String>(code);
    map['requester'] = Variable<String>(requester);
    if (!nullToAbsent || requesterId != null) {
      map['requester_id'] = Variable<int>(requesterId);
    }
    map['description'] = Variable<String>(description);
    map['asset_links_json'] = Variable<String>(assetLinksJson);
    map['ticket_status'] = Variable<int>(ticketStatus);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ReceiptCacheRowsCompanion toCompanion(bool nullToAbsent) {
    return ReceiptCacheRowsCompanion(
      id: Value(id),
      ticketId: Value(ticketId),
      code: Value(code),
      requester: Value(requester),
      requesterId: requesterId == null && nullToAbsent
          ? const Value.absent()
          : Value(requesterId),
      description: Value(description),
      assetLinksJson: Value(assetLinksJson),
      ticketStatus: Value(ticketStatus),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ReceiptCacheRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReceiptCacheRow(
      id: serializer.fromJson<String>(json['id']),
      ticketId: serializer.fromJson<int>(json['ticketId']),
      code: serializer.fromJson<String>(json['code']),
      requester: serializer.fromJson<String>(json['requester']),
      requesterId: serializer.fromJson<int?>(json['requesterId']),
      description: serializer.fromJson<String>(json['description']),
      assetLinksJson: serializer.fromJson<String>(json['assetLinksJson']),
      ticketStatus: serializer.fromJson<int>(json['ticketStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'ticketId': serializer.toJson<int>(ticketId),
      'code': serializer.toJson<String>(code),
      'requester': serializer.toJson<String>(requester),
      'requesterId': serializer.toJson<int?>(requesterId),
      'description': serializer.toJson<String>(description),
      'assetLinksJson': serializer.toJson<String>(assetLinksJson),
      'ticketStatus': serializer.toJson<int>(ticketStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ReceiptCacheRow copyWith({
    String? id,
    int? ticketId,
    String? code,
    String? requester,
    Value<int?> requesterId = const Value.absent(),
    String? description,
    String? assetLinksJson,
    int? ticketStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ReceiptCacheRow(
    id: id ?? this.id,
    ticketId: ticketId ?? this.ticketId,
    code: code ?? this.code,
    requester: requester ?? this.requester,
    requesterId: requesterId.present ? requesterId.value : this.requesterId,
    description: description ?? this.description,
    assetLinksJson: assetLinksJson ?? this.assetLinksJson,
    ticketStatus: ticketStatus ?? this.ticketStatus,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ReceiptCacheRow copyWithCompanion(ReceiptCacheRowsCompanion data) {
    return ReceiptCacheRow(
      id: data.id.present ? data.id.value : this.id,
      ticketId: data.ticketId.present ? data.ticketId.value : this.ticketId,
      code: data.code.present ? data.code.value : this.code,
      requester: data.requester.present ? data.requester.value : this.requester,
      requesterId: data.requesterId.present
          ? data.requesterId.value
          : this.requesterId,
      description: data.description.present
          ? data.description.value
          : this.description,
      assetLinksJson: data.assetLinksJson.present
          ? data.assetLinksJson.value
          : this.assetLinksJson,
      ticketStatus: data.ticketStatus.present
          ? data.ticketStatus.value
          : this.ticketStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReceiptCacheRow(')
          ..write('id: $id, ')
          ..write('ticketId: $ticketId, ')
          ..write('code: $code, ')
          ..write('requester: $requester, ')
          ..write('requesterId: $requesterId, ')
          ..write('description: $description, ')
          ..write('assetLinksJson: $assetLinksJson, ')
          ..write('ticketStatus: $ticketStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ticketId,
    code,
    requester,
    requesterId,
    description,
    assetLinksJson,
    ticketStatus,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReceiptCacheRow &&
          other.id == this.id &&
          other.ticketId == this.ticketId &&
          other.code == this.code &&
          other.requester == this.requester &&
          other.requesterId == this.requesterId &&
          other.description == this.description &&
          other.assetLinksJson == this.assetLinksJson &&
          other.ticketStatus == this.ticketStatus &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ReceiptCacheRowsCompanion extends UpdateCompanion<ReceiptCacheRow> {
  final Value<String> id;
  final Value<int> ticketId;
  final Value<String> code;
  final Value<String> requester;
  final Value<int?> requesterId;
  final Value<String> description;
  final Value<String> assetLinksJson;
  final Value<int> ticketStatus;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ReceiptCacheRowsCompanion({
    this.id = const Value.absent(),
    this.ticketId = const Value.absent(),
    this.code = const Value.absent(),
    this.requester = const Value.absent(),
    this.requesterId = const Value.absent(),
    this.description = const Value.absent(),
    this.assetLinksJson = const Value.absent(),
    this.ticketStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReceiptCacheRowsCompanion.insert({
    required String id,
    required int ticketId,
    required String code,
    required String requester,
    this.requesterId = const Value.absent(),
    required String description,
    required String assetLinksJson,
    required int ticketStatus,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ticketId = Value(ticketId),
       code = Value(code),
       requester = Value(requester),
       description = Value(description),
       assetLinksJson = Value(assetLinksJson),
       ticketStatus = Value(ticketStatus),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ReceiptCacheRow> custom({
    Expression<String>? id,
    Expression<int>? ticketId,
    Expression<String>? code,
    Expression<String>? requester,
    Expression<int>? requesterId,
    Expression<String>? description,
    Expression<String>? assetLinksJson,
    Expression<int>? ticketStatus,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ticketId != null) 'ticket_id': ticketId,
      if (code != null) 'code': code,
      if (requester != null) 'requester': requester,
      if (requesterId != null) 'requester_id': requesterId,
      if (description != null) 'description': description,
      if (assetLinksJson != null) 'asset_links_json': assetLinksJson,
      if (ticketStatus != null) 'ticket_status': ticketStatus,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReceiptCacheRowsCompanion copyWith({
    Value<String>? id,
    Value<int>? ticketId,
    Value<String>? code,
    Value<String>? requester,
    Value<int?>? requesterId,
    Value<String>? description,
    Value<String>? assetLinksJson,
    Value<int>? ticketStatus,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ReceiptCacheRowsCompanion(
      id: id ?? this.id,
      ticketId: ticketId ?? this.ticketId,
      code: code ?? this.code,
      requester: requester ?? this.requester,
      requesterId: requesterId ?? this.requesterId,
      description: description ?? this.description,
      assetLinksJson: assetLinksJson ?? this.assetLinksJson,
      ticketStatus: ticketStatus ?? this.ticketStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ticketId.present) {
      map['ticket_id'] = Variable<int>(ticketId.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (requester.present) {
      map['requester'] = Variable<String>(requester.value);
    }
    if (requesterId.present) {
      map['requester_id'] = Variable<int>(requesterId.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (assetLinksJson.present) {
      map['asset_links_json'] = Variable<String>(assetLinksJson.value);
    }
    if (ticketStatus.present) {
      map['ticket_status'] = Variable<int>(ticketStatus.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReceiptCacheRowsCompanion(')
          ..write('id: $id, ')
          ..write('ticketId: $ticketId, ')
          ..write('code: $code, ')
          ..write('requester: $requester, ')
          ..write('requesterId: $requesterId, ')
          ..write('description: $description, ')
          ..write('assetLinksJson: $assetLinksJson, ')
          ..write('ticketStatus: $ticketStatus, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $InventoryRowsTable inventoryRows = $InventoryRowsTable(this);
  late final $OfflineQueueRowsTable offlineQueueRows = $OfflineQueueRowsTable(
    this,
  );
  late final $SyncStateRowsTable syncStateRows = $SyncStateRowsTable(this);
  late final $LookupCacheRowsTable lookupCacheRows = $LookupCacheRowsTable(
    this,
  );
  late final $ReceiptCacheRowsTable receiptCacheRows = $ReceiptCacheRowsTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    inventoryRows,
    offlineQueueRows,
    syncStateRows,
    lookupCacheRows,
    receiptCacheRows,
  ];
}

typedef $$InventoryRowsTableCreateCompanionBuilder =
    InventoryRowsCompanion Function({
      required String assetKey,
      required String itemType,
      required int glpiId,
      Value<String> name,
      Value<String> serial,
      Value<String> inventoryNumber,
      Value<String> ownerName,
      required String searchText,
      required String rawJson,
      required int syncGeneration,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$InventoryRowsTableUpdateCompanionBuilder =
    InventoryRowsCompanion Function({
      Value<String> assetKey,
      Value<String> itemType,
      Value<int> glpiId,
      Value<String> name,
      Value<String> serial,
      Value<String> inventoryNumber,
      Value<String> ownerName,
      Value<String> searchText,
      Value<String> rawJson,
      Value<int> syncGeneration,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$InventoryRowsTableFilterComposer
    extends Composer<_$AppDatabase, $InventoryRowsTable> {
  $$InventoryRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get assetKey => $composableBuilder(
    column: $table.assetKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get glpiId => $composableBuilder(
    column: $table.glpiId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serial => $composableBuilder(
    column: $table.serial,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inventoryNumber => $composableBuilder(
    column: $table.inventoryNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerName => $composableBuilder(
    column: $table.ownerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncGeneration => $composableBuilder(
    column: $table.syncGeneration,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$InventoryRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $InventoryRowsTable> {
  $$InventoryRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get assetKey => $composableBuilder(
    column: $table.assetKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get glpiId => $composableBuilder(
    column: $table.glpiId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serial => $composableBuilder(
    column: $table.serial,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inventoryNumber => $composableBuilder(
    column: $table.inventoryNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerName => $composableBuilder(
    column: $table.ownerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncGeneration => $composableBuilder(
    column: $table.syncGeneration,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$InventoryRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $InventoryRowsTable> {
  $$InventoryRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get assetKey =>
      $composableBuilder(column: $table.assetKey, builder: (column) => column);

  GeneratedColumn<String> get itemType =>
      $composableBuilder(column: $table.itemType, builder: (column) => column);

  GeneratedColumn<int> get glpiId =>
      $composableBuilder(column: $table.glpiId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get serial =>
      $composableBuilder(column: $table.serial, builder: (column) => column);

  GeneratedColumn<String> get inventoryNumber => $composableBuilder(
    column: $table.inventoryNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerName =>
      $composableBuilder(column: $table.ownerName, builder: (column) => column);

  GeneratedColumn<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rawJson =>
      $composableBuilder(column: $table.rawJson, builder: (column) => column);

  GeneratedColumn<int> get syncGeneration => $composableBuilder(
    column: $table.syncGeneration,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$InventoryRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InventoryRowsTable,
          InventoryRow,
          $$InventoryRowsTableFilterComposer,
          $$InventoryRowsTableOrderingComposer,
          $$InventoryRowsTableAnnotationComposer,
          $$InventoryRowsTableCreateCompanionBuilder,
          $$InventoryRowsTableUpdateCompanionBuilder,
          (
            InventoryRow,
            BaseReferences<_$AppDatabase, $InventoryRowsTable, InventoryRow>,
          ),
          InventoryRow,
          PrefetchHooks Function()
        > {
  $$InventoryRowsTableTableManager(_$AppDatabase db, $InventoryRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InventoryRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InventoryRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InventoryRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> assetKey = const Value.absent(),
                Value<String> itemType = const Value.absent(),
                Value<int> glpiId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> serial = const Value.absent(),
                Value<String> inventoryNumber = const Value.absent(),
                Value<String> ownerName = const Value.absent(),
                Value<String> searchText = const Value.absent(),
                Value<String> rawJson = const Value.absent(),
                Value<int> syncGeneration = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InventoryRowsCompanion(
                assetKey: assetKey,
                itemType: itemType,
                glpiId: glpiId,
                name: name,
                serial: serial,
                inventoryNumber: inventoryNumber,
                ownerName: ownerName,
                searchText: searchText,
                rawJson: rawJson,
                syncGeneration: syncGeneration,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String assetKey,
                required String itemType,
                required int glpiId,
                Value<String> name = const Value.absent(),
                Value<String> serial = const Value.absent(),
                Value<String> inventoryNumber = const Value.absent(),
                Value<String> ownerName = const Value.absent(),
                required String searchText,
                required String rawJson,
                required int syncGeneration,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => InventoryRowsCompanion.insert(
                assetKey: assetKey,
                itemType: itemType,
                glpiId: glpiId,
                name: name,
                serial: serial,
                inventoryNumber: inventoryNumber,
                ownerName: ownerName,
                searchText: searchText,
                rawJson: rawJson,
                syncGeneration: syncGeneration,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$InventoryRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InventoryRowsTable,
      InventoryRow,
      $$InventoryRowsTableFilterComposer,
      $$InventoryRowsTableOrderingComposer,
      $$InventoryRowsTableAnnotationComposer,
      $$InventoryRowsTableCreateCompanionBuilder,
      $$InventoryRowsTableUpdateCompanionBuilder,
      (
        InventoryRow,
        BaseReferences<_$AppDatabase, $InventoryRowsTable, InventoryRow>,
      ),
      InventoryRow,
      PrefetchHooks Function()
    >;
typedef $$OfflineQueueRowsTableCreateCompanionBuilder =
    OfflineQueueRowsCompanion Function({
      required String id,
      required String idempotencyKey,
      required int actionType,
      required String payloadJson,
      Value<String> status,
      Value<int> attempts,
      Value<String?> lastError,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$OfflineQueueRowsTableUpdateCompanionBuilder =
    OfflineQueueRowsCompanion Function({
      Value<String> id,
      Value<String> idempotencyKey,
      Value<int> actionType,
      Value<String> payloadJson,
      Value<String> status,
      Value<int> attempts,
      Value<String?> lastError,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$OfflineQueueRowsTableFilterComposer
    extends Composer<_$AppDatabase, $OfflineQueueRowsTable> {
  $$OfflineQueueRowsTableFilterComposer({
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

  ColumnFilters<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get actionType => $composableBuilder(
    column: $table.actionType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OfflineQueueRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $OfflineQueueRowsTable> {
  $$OfflineQueueRowsTableOrderingComposer({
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

  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get actionType => $composableBuilder(
    column: $table.actionType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OfflineQueueRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $OfflineQueueRowsTable> {
  $$OfflineQueueRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<int> get actionType => $composableBuilder(
    column: $table.actionType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$OfflineQueueRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OfflineQueueRowsTable,
          OfflineQueueRow,
          $$OfflineQueueRowsTableFilterComposer,
          $$OfflineQueueRowsTableOrderingComposer,
          $$OfflineQueueRowsTableAnnotationComposer,
          $$OfflineQueueRowsTableCreateCompanionBuilder,
          $$OfflineQueueRowsTableUpdateCompanionBuilder,
          (
            OfflineQueueRow,
            BaseReferences<
              _$AppDatabase,
              $OfflineQueueRowsTable,
              OfflineQueueRow
            >,
          ),
          OfflineQueueRow,
          PrefetchHooks Function()
        > {
  $$OfflineQueueRowsTableTableManager(
    _$AppDatabase db,
    $OfflineQueueRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OfflineQueueRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OfflineQueueRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OfflineQueueRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> idempotencyKey = const Value.absent(),
                Value<int> actionType = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OfflineQueueRowsCompanion(
                id: id,
                idempotencyKey: idempotencyKey,
                actionType: actionType,
                payloadJson: payloadJson,
                status: status,
                attempts: attempts,
                lastError: lastError,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String idempotencyKey,
                required int actionType,
                required String payloadJson,
                Value<String> status = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => OfflineQueueRowsCompanion.insert(
                id: id,
                idempotencyKey: idempotencyKey,
                actionType: actionType,
                payloadJson: payloadJson,
                status: status,
                attempts: attempts,
                lastError: lastError,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OfflineQueueRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OfflineQueueRowsTable,
      OfflineQueueRow,
      $$OfflineQueueRowsTableFilterComposer,
      $$OfflineQueueRowsTableOrderingComposer,
      $$OfflineQueueRowsTableAnnotationComposer,
      $$OfflineQueueRowsTableCreateCompanionBuilder,
      $$OfflineQueueRowsTableUpdateCompanionBuilder,
      (
        OfflineQueueRow,
        BaseReferences<_$AppDatabase, $OfflineQueueRowsTable, OfflineQueueRow>,
      ),
      OfflineQueueRow,
      PrefetchHooks Function()
    >;
typedef $$SyncStateRowsTableCreateCompanionBuilder =
    SyncStateRowsCompanion Function({
      required String itemType,
      Value<DateTime?> lastSuccessfulSync,
      Value<int> lastGeneration,
      Value<String?> lastError,
      Value<int> rowid,
    });
typedef $$SyncStateRowsTableUpdateCompanionBuilder =
    SyncStateRowsCompanion Function({
      Value<String> itemType,
      Value<DateTime?> lastSuccessfulSync,
      Value<int> lastGeneration,
      Value<String?> lastError,
      Value<int> rowid,
    });

class $$SyncStateRowsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncStateRowsTable> {
  $$SyncStateRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSuccessfulSync => $composableBuilder(
    column: $table.lastSuccessfulSync,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastGeneration => $composableBuilder(
    column: $table.lastGeneration,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncStateRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncStateRowsTable> {
  $$SyncStateRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get itemType => $composableBuilder(
    column: $table.itemType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSuccessfulSync => $composableBuilder(
    column: $table.lastSuccessfulSync,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastGeneration => $composableBuilder(
    column: $table.lastGeneration,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncStateRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncStateRowsTable> {
  $$SyncStateRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get itemType =>
      $composableBuilder(column: $table.itemType, builder: (column) => column);

  GeneratedColumn<DateTime> get lastSuccessfulSync => $composableBuilder(
    column: $table.lastSuccessfulSync,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastGeneration => $composableBuilder(
    column: $table.lastGeneration,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
}

class $$SyncStateRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncStateRowsTable,
          SyncStateRow,
          $$SyncStateRowsTableFilterComposer,
          $$SyncStateRowsTableOrderingComposer,
          $$SyncStateRowsTableAnnotationComposer,
          $$SyncStateRowsTableCreateCompanionBuilder,
          $$SyncStateRowsTableUpdateCompanionBuilder,
          (
            SyncStateRow,
            BaseReferences<_$AppDatabase, $SyncStateRowsTable, SyncStateRow>,
          ),
          SyncStateRow,
          PrefetchHooks Function()
        > {
  $$SyncStateRowsTableTableManager(_$AppDatabase db, $SyncStateRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncStateRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncStateRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncStateRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> itemType = const Value.absent(),
                Value<DateTime?> lastSuccessfulSync = const Value.absent(),
                Value<int> lastGeneration = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncStateRowsCompanion(
                itemType: itemType,
                lastSuccessfulSync: lastSuccessfulSync,
                lastGeneration: lastGeneration,
                lastError: lastError,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String itemType,
                Value<DateTime?> lastSuccessfulSync = const Value.absent(),
                Value<int> lastGeneration = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncStateRowsCompanion.insert(
                itemType: itemType,
                lastSuccessfulSync: lastSuccessfulSync,
                lastGeneration: lastGeneration,
                lastError: lastError,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncStateRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncStateRowsTable,
      SyncStateRow,
      $$SyncStateRowsTableFilterComposer,
      $$SyncStateRowsTableOrderingComposer,
      $$SyncStateRowsTableAnnotationComposer,
      $$SyncStateRowsTableCreateCompanionBuilder,
      $$SyncStateRowsTableUpdateCompanionBuilder,
      (
        SyncStateRow,
        BaseReferences<_$AppDatabase, $SyncStateRowsTable, SyncStateRow>,
      ),
      SyncStateRow,
      PrefetchHooks Function()
    >;
typedef $$LookupCacheRowsTableCreateCompanionBuilder =
    LookupCacheRowsCompanion Function({
      required String lookupType,
      required int glpiId,
      required String name,
      required String rawJson,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$LookupCacheRowsTableUpdateCompanionBuilder =
    LookupCacheRowsCompanion Function({
      Value<String> lookupType,
      Value<int> glpiId,
      Value<String> name,
      Value<String> rawJson,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$LookupCacheRowsTableFilterComposer
    extends Composer<_$AppDatabase, $LookupCacheRowsTable> {
  $$LookupCacheRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get lookupType => $composableBuilder(
    column: $table.lookupType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get glpiId => $composableBuilder(
    column: $table.glpiId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LookupCacheRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $LookupCacheRowsTable> {
  $$LookupCacheRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get lookupType => $composableBuilder(
    column: $table.lookupType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get glpiId => $composableBuilder(
    column: $table.glpiId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LookupCacheRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LookupCacheRowsTable> {
  $$LookupCacheRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get lookupType => $composableBuilder(
    column: $table.lookupType,
    builder: (column) => column,
  );

  GeneratedColumn<int> get glpiId =>
      $composableBuilder(column: $table.glpiId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get rawJson =>
      $composableBuilder(column: $table.rawJson, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LookupCacheRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LookupCacheRowsTable,
          LookupCacheRow,
          $$LookupCacheRowsTableFilterComposer,
          $$LookupCacheRowsTableOrderingComposer,
          $$LookupCacheRowsTableAnnotationComposer,
          $$LookupCacheRowsTableCreateCompanionBuilder,
          $$LookupCacheRowsTableUpdateCompanionBuilder,
          (
            LookupCacheRow,
            BaseReferences<
              _$AppDatabase,
              $LookupCacheRowsTable,
              LookupCacheRow
            >,
          ),
          LookupCacheRow,
          PrefetchHooks Function()
        > {
  $$LookupCacheRowsTableTableManager(
    _$AppDatabase db,
    $LookupCacheRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LookupCacheRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LookupCacheRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LookupCacheRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> lookupType = const Value.absent(),
                Value<int> glpiId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> rawJson = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LookupCacheRowsCompanion(
                lookupType: lookupType,
                glpiId: glpiId,
                name: name,
                rawJson: rawJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String lookupType,
                required int glpiId,
                required String name,
                required String rawJson,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LookupCacheRowsCompanion.insert(
                lookupType: lookupType,
                glpiId: glpiId,
                name: name,
                rawJson: rawJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LookupCacheRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LookupCacheRowsTable,
      LookupCacheRow,
      $$LookupCacheRowsTableFilterComposer,
      $$LookupCacheRowsTableOrderingComposer,
      $$LookupCacheRowsTableAnnotationComposer,
      $$LookupCacheRowsTableCreateCompanionBuilder,
      $$LookupCacheRowsTableUpdateCompanionBuilder,
      (
        LookupCacheRow,
        BaseReferences<_$AppDatabase, $LookupCacheRowsTable, LookupCacheRow>,
      ),
      LookupCacheRow,
      PrefetchHooks Function()
    >;
typedef $$ReceiptCacheRowsTableCreateCompanionBuilder =
    ReceiptCacheRowsCompanion Function({
      required String id,
      required int ticketId,
      required String code,
      required String requester,
      Value<int?> requesterId,
      required String description,
      required String assetLinksJson,
      required int ticketStatus,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$ReceiptCacheRowsTableUpdateCompanionBuilder =
    ReceiptCacheRowsCompanion Function({
      Value<String> id,
      Value<int> ticketId,
      Value<String> code,
      Value<String> requester,
      Value<int?> requesterId,
      Value<String> description,
      Value<String> assetLinksJson,
      Value<int> ticketStatus,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$ReceiptCacheRowsTableFilterComposer
    extends Composer<_$AppDatabase, $ReceiptCacheRowsTable> {
  $$ReceiptCacheRowsTableFilterComposer({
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

  ColumnFilters<int> get ticketId => $composableBuilder(
    column: $table.ticketId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get requester => $composableBuilder(
    column: $table.requester,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get requesterId => $composableBuilder(
    column: $table.requesterId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get assetLinksJson => $composableBuilder(
    column: $table.assetLinksJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ticketStatus => $composableBuilder(
    column: $table.ticketStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReceiptCacheRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReceiptCacheRowsTable> {
  $$ReceiptCacheRowsTableOrderingComposer({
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

  ColumnOrderings<int> get ticketId => $composableBuilder(
    column: $table.ticketId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get requester => $composableBuilder(
    column: $table.requester,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get requesterId => $composableBuilder(
    column: $table.requesterId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get assetLinksJson => $composableBuilder(
    column: $table.assetLinksJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ticketStatus => $composableBuilder(
    column: $table.ticketStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReceiptCacheRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReceiptCacheRowsTable> {
  $$ReceiptCacheRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get ticketId =>
      $composableBuilder(column: $table.ticketId, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get requester =>
      $composableBuilder(column: $table.requester, builder: (column) => column);

  GeneratedColumn<int> get requesterId => $composableBuilder(
    column: $table.requesterId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get assetLinksJson => $composableBuilder(
    column: $table.assetLinksJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ticketStatus => $composableBuilder(
    column: $table.ticketStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ReceiptCacheRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReceiptCacheRowsTable,
          ReceiptCacheRow,
          $$ReceiptCacheRowsTableFilterComposer,
          $$ReceiptCacheRowsTableOrderingComposer,
          $$ReceiptCacheRowsTableAnnotationComposer,
          $$ReceiptCacheRowsTableCreateCompanionBuilder,
          $$ReceiptCacheRowsTableUpdateCompanionBuilder,
          (
            ReceiptCacheRow,
            BaseReferences<
              _$AppDatabase,
              $ReceiptCacheRowsTable,
              ReceiptCacheRow
            >,
          ),
          ReceiptCacheRow,
          PrefetchHooks Function()
        > {
  $$ReceiptCacheRowsTableTableManager(
    _$AppDatabase db,
    $ReceiptCacheRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReceiptCacheRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReceiptCacheRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReceiptCacheRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> ticketId = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> requester = const Value.absent(),
                Value<int?> requesterId = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> assetLinksJson = const Value.absent(),
                Value<int> ticketStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReceiptCacheRowsCompanion(
                id: id,
                ticketId: ticketId,
                code: code,
                requester: requester,
                requesterId: requesterId,
                description: description,
                assetLinksJson: assetLinksJson,
                ticketStatus: ticketStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int ticketId,
                required String code,
                required String requester,
                Value<int?> requesterId = const Value.absent(),
                required String description,
                required String assetLinksJson,
                required int ticketStatus,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ReceiptCacheRowsCompanion.insert(
                id: id,
                ticketId: ticketId,
                code: code,
                requester: requester,
                requesterId: requesterId,
                description: description,
                assetLinksJson: assetLinksJson,
                ticketStatus: ticketStatus,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReceiptCacheRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReceiptCacheRowsTable,
      ReceiptCacheRow,
      $$ReceiptCacheRowsTableFilterComposer,
      $$ReceiptCacheRowsTableOrderingComposer,
      $$ReceiptCacheRowsTableAnnotationComposer,
      $$ReceiptCacheRowsTableCreateCompanionBuilder,
      $$ReceiptCacheRowsTableUpdateCompanionBuilder,
      (
        ReceiptCacheRow,
        BaseReferences<_$AppDatabase, $ReceiptCacheRowsTable, ReceiptCacheRow>,
      ),
      ReceiptCacheRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$InventoryRowsTableTableManager get inventoryRows =>
      $$InventoryRowsTableTableManager(_db, _db.inventoryRows);
  $$OfflineQueueRowsTableTableManager get offlineQueueRows =>
      $$OfflineQueueRowsTableTableManager(_db, _db.offlineQueueRows);
  $$SyncStateRowsTableTableManager get syncStateRows =>
      $$SyncStateRowsTableTableManager(_db, _db.syncStateRows);
  $$LookupCacheRowsTableTableManager get lookupCacheRows =>
      $$LookupCacheRowsTableTableManager(_db, _db.lookupCacheRows);
  $$ReceiptCacheRowsTableTableManager get receiptCacheRows =>
      $$ReceiptCacheRowsTableTableManager(_db, _db.receiptCacheRows);
}
