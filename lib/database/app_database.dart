import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

part 'app_database.g.dart';

class InventoryRows extends Table {
  TextColumn get assetKey => text()();
  TextColumn get itemType => text()();
  IntColumn get glpiId => integer()();
  TextColumn get name => text().withDefault(const Constant(''))();
  TextColumn get serial => text().withDefault(const Constant(''))();
  TextColumn get inventoryNumber => text().withDefault(const Constant(''))();
  TextColumn get ownerName => text().withDefault(const Constant(''))();
  TextColumn get searchText => text()();
  TextColumn get rawJson => text()();
  IntColumn get syncGeneration => integer()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {assetKey};

  @override
  List<String> get customConstraints => ['UNIQUE(item_type, glpi_id)'];
}

class OfflineQueueRows extends Table {
  TextColumn get id => text()();
  TextColumn get idempotencyKey => text().unique()();
  IntColumn get actionType => integer()();
  TextColumn get payloadJson => text()();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class SyncStateRows extends Table {
  TextColumn get itemType => text()();
  DateTimeColumn get lastSuccessfulSync => dateTime().nullable()();
  IntColumn get lastGeneration => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {itemType};
}

class LookupCacheRows extends Table {
  TextColumn get lookupType => text()();
  IntColumn get glpiId => integer()();
  TextColumn get name => text()();
  TextColumn get rawJson => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {lookupType, glpiId};
}

class ReceiptCacheRows extends Table {
  TextColumn get id => text()();
  IntColumn get ticketId => integer()();
  TextColumn get code => text()();
  TextColumn get requester => text()();
  IntColumn get requesterId => integer().nullable()();
  TextColumn get description => text()();
  TextColumn get assetLinksJson => text()();
  IntColumn get ticketStatus => integer()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    InventoryRows,
    OfflineQueueRows,
    SyncStateRows,
    LookupCacheRows,
    ReceiptCacheRows,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase._()
    : super(
        driftDatabase(
          name: 'inventoryfront',
          web: kIsWeb
              ? DriftWebOptions(
                  sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                  driftWorker: Uri.parse('drift_worker.dart.js'),
                )
              : null,
        ),
      );

  AppDatabase.forTesting(super.executor);

  static final AppDatabase instance = AppDatabase._();

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      await _createIndices();
    },
    onUpgrade: (migrator, from, to) async {
      if (from < 2) await _createInventorySearch();
      if (from < 3) {
        await _createIndices();
      }
      if (from < 4) {
        await migrator.createTable(lookupCacheRows);
        await migrator.createTable(receiptCacheRows);
      }
      if (from < 5) await _createOperationalIndices();
      if (from < 6) {
        if (from >= 4) {
          await migrator.addColumn(
            receiptCacheRows,
            receiptCacheRows.requesterId,
          );
        }
        await _createReceiptRelationIndices();
      }
    },
  );

  Future<void> _createIndices() async {
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_inventory_type_name
      ON inventory_rows(item_type, name)
    ''');
    await _createOperationalIndices();
    await _createInventorySearch();
  }

  Future<void> _createOperationalIndices() async {
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_offline_status_created
      ON offline_queue_rows(status, created_at)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_lookup_type_name
      ON lookup_cache_rows(lookup_type, name)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_receipt_code
      ON receipt_cache_rows(code)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_receipt_ticket
      ON receipt_cache_rows(ticket_id)
    ''');
    await _createReceiptRelationIndices();
  }

  Future<void> _createReceiptRelationIndices() async {
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_receipt_requester_created
      ON receipt_cache_rows(requester_id, created_at DESC)
    ''');
  }

  Future<void> _createInventorySearch() async {
    await customStatement('''
      CREATE VIRTUAL TABLE IF NOT EXISTS inventory_search
      USING fts5(asset_key UNINDEXED, search_text)
    ''');
    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS inventory_search_insert
      AFTER INSERT ON inventory_rows BEGIN
        INSERT INTO inventory_search(asset_key, search_text)
        VALUES (new.asset_key, new.search_text);
      END
    ''');
    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS inventory_search_update
      AFTER UPDATE OF search_text ON inventory_rows BEGIN
        DELETE FROM inventory_search WHERE asset_key = old.asset_key;
        INSERT INTO inventory_search(asset_key, search_text)
        VALUES (new.asset_key, new.search_text);
      END
    ''');
    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS inventory_search_delete
      AFTER DELETE ON inventory_rows BEGIN
        DELETE FROM inventory_search WHERE asset_key = old.asset_key;
      END
    ''');
    await customStatement('DELETE FROM inventory_search');
    await customStatement('''
      INSERT INTO inventory_search(asset_key, search_text)
      SELECT asset_key, search_text FROM inventory_rows
    ''');
  }

  Future<void> upsertInventoryBatch({
    required String itemType,
    required int generation,
    required List<Map<String, dynamic>> items,
  }) async {
    if (items.isEmpty) return;
    final now = DateTime.now();
    await batch((batch) {
      batch.insertAllOnConflictUpdate(
        inventoryRows,
        items
            .map((raw) {
              final id = int.tryParse(raw['id']?.toString() ?? '') ?? 0;
              final name = raw['name']?.toString() ?? '';
              final serial = raw['serial']?.toString() ?? '';
              final inventoryNumber = raw['otherserial']?.toString() ?? '';
              final owner = raw['users_id_dropdown']?.toString() ?? '';
              final searchText = [
                itemType,
                name,
                serial,
                inventoryNumber,
                owner,
                raw['states_id_dropdown'],
                raw['states_id'],
                raw['locations_id_dropdown'],
                raw['locations_id'],
                raw['entities_id_dropdown'],
                raw['entities_id'],
                raw['manufacturers_id_dropdown'],
                raw['computermodels_id_dropdown'],
                raw['monitormodels_id_dropdown'],
                raw['printermodels_id_dropdown'],
                raw['networkequipmentmodels_id_dropdown'],
                raw['peripheralmodels_id_dropdown'],
                raw['phonemodels_id_dropdown'],
                raw['models_id_dropdown'],
              ].whereType<Object>().join(' ').toLowerCase();
              return InventoryRowsCompanion.insert(
                assetKey: '$itemType#$id',
                itemType: itemType,
                glpiId: id,
                name: Value(name),
                serial: Value(serial),
                inventoryNumber: Value(inventoryNumber),
                ownerName: Value(owner),
                searchText: searchText,
                rawJson: jsonEncode(raw),
                syncGeneration: generation,
                updatedAt: now,
              );
            })
            .where((row) => row.glpiId.value > 0)
            .toList(),
      );
    });
  }

  Future<List<Map<String, dynamic>>> readInventory({
    String query = '',
    String? itemType,
    String statusFilter = '',
    String locationFilter = '',
    int limit = 500,
    int offset = 0,
  }) async {
    final normalized = query.trim().toLowerCase();
    final normalizedStatus = statusFilter.trim().toLowerCase();
    final normalizedLocation = locationFilter.trim().toLowerCase();
    if (normalizedStatus.isNotEmpty || normalizedLocation.isNotEmpty) {
      final where = <String>[];
      final variables = <Variable<Object>>[];
      if (itemType != null) {
        where.add('i.item_type = ?');
        variables.add(Variable.withString(itemType));
      }
      for (final token
          in normalized
              .split(RegExp(r'\s+'))
              .where((value) => value.isNotEmpty)) {
        where.add('lower(i.search_text) LIKE ?');
        variables.add(Variable.withString('%$token%'));
      }
      if (normalizedStatus.isNotEmpty) {
        where.add('''
          lower(coalesce(
            json_extract(i.raw_json, '\$.states_id_dropdown'),
            json_extract(i.raw_json, '\$.states_id'),
            json_extract(i.raw_json, '\$.status'),
            ''
          )) LIKE ?
        ''');
        variables.add(Variable.withString('%$normalizedStatus%'));
      }
      if (normalizedLocation.isNotEmpty) {
        where.add('''
          lower(coalesce(
            json_extract(i.raw_json, '\$.locations_id_dropdown'),
            json_extract(i.raw_json, '\$.locations_id'),
            ''
          )) LIKE ?
        ''');
        variables.add(Variable.withString('%$normalizedLocation%'));
      }
      variables
        ..add(Variable.withInt(limit))
        ..add(Variable.withInt(offset));
      final results = await customSelect(
        '''
        SELECT i.* FROM inventory_rows i
        WHERE ${where.join(' AND ')}
        ORDER BY i.item_type, i.name
        LIMIT ? OFFSET ?
        ''',
        variables: variables,
        readsFrom: {inventoryRows},
      ).get();
      return results.map((result) {
        final raw = Map<String, dynamic>.from(
          jsonDecode(result.read<String>('raw_json')) as Map,
        );
        raw['_appItemType'] = result.read<String>('item_type');
        return raw;
      }).toList();
    }
    if (normalized.isNotEmpty) {
      final tokens = RegExp(
        r'[a-z0-9áéíóúüñ_-]+',
      ).allMatches(normalized).map((match) => '"${match.group(0)}"*').join(' ');
      if (tokens.isEmpty) return const [];
      final results = await customSelect(
        '''
        SELECT i.* FROM inventory_rows i
        JOIN inventory_search s ON s.asset_key = i.asset_key
        WHERE inventory_search MATCH ?
        ${itemType != null ? 'AND i.item_type = ?' : ''}
        ORDER BY i.item_type, i.name
        LIMIT ? OFFSET ?
        ''',
        variables: [
          Variable.withString(tokens),
          if (itemType != null) Variable.withString(itemType),
          Variable.withInt(limit),
          Variable.withInt(offset),
        ],
        readsFrom: {inventoryRows},
      ).get();
      return results.map((result) {
        final raw = Map<String, dynamic>.from(
          jsonDecode(result.read<String>('raw_json')) as Map,
        );
        raw['_appItemType'] = result.read<String>('item_type');
        return raw;
      }).toList();
    }
    final statement = select(inventoryRows)
      ..orderBy([
        (row) => OrderingTerm(expression: row.itemType),
        (row) => OrderingTerm(expression: row.name),
      ])
      ..limit(limit, offset: offset);
    if (itemType != null) {
      statement.where((row) => row.itemType.equals(itemType));
    }
    final rows = await statement.get();
    return rows.map((row) {
      final decoded = jsonDecode(row.rawJson);
      final raw = decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded as Map);
      raw['_appItemType'] = row.itemType;
      return raw;
    }).toList();
  }

  Future<List<String>> readDistinctTypes() async {
    final rows = await customSelect(
      'SELECT DISTINCT item_type FROM inventory_rows ORDER BY item_type',
      readsFrom: {inventoryRows},
    ).get();
    return rows
        .map((row) => row.data['item_type']?.toString() ?? '')
        .where((t) => t.isNotEmpty)
        .toList();
  }

  Future<int> inventoryCount({String? itemType}) async {
    final count = inventoryRows.assetKey.count();
    final query = selectOnly(inventoryRows)..addColumns([count]);
    if (itemType != null) {
      query.where(inventoryRows.itemType.equals(itemType));
    }
    final result = await query.getSingle();
    return result.read(count) ?? 0;
  }

  Future<void> finishTypeSync({
    required String itemType,
    required int generation,
  }) async {
    await transaction(() async {
      await (delete(inventoryRows)..where(
            (row) =>
                row.itemType.equals(itemType) &
                row.syncGeneration.isSmallerThanValue(generation),
          ))
          .go();
      await into(syncStateRows).insertOnConflictUpdate(
        SyncStateRowsCompanion.insert(
          itemType: itemType,
          lastSuccessfulSync: Value(DateTime.now()),
          lastGeneration: Value(generation),
          lastError: const Value(null),
        ),
      );
    });
  }

  Future<void> recordSyncError(String itemType, Object error) {
    return into(syncStateRows).insertOnConflictUpdate(
      SyncStateRowsCompanion.insert(
        itemType: itemType,
        lastError: Value(error.toString()),
      ),
    );
  }

  Future<void> updateOwner({
    required String assetKey,
    required int ownerId,
    required String ownerName,
  }) async {
    final row = await (select(
      inventoryRows,
    )..where((item) => item.assetKey.equals(assetKey))).getSingleOrNull();
    if (row == null) return;
    final raw = Map<String, dynamic>.from(jsonDecode(row.rawJson) as Map);
    raw['users_id'] = ownerId;
    raw['users_id_dropdown'] = ownerName;
    await (update(
      inventoryRows,
    )..where((item) => item.assetKey.equals(assetKey))).write(
      InventoryRowsCompanion(
        ownerName: Value(ownerName),
        searchText: Value('${row.searchText} $ownerName'.toLowerCase()),
        rawJson: Value(jsonEncode(raw)),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<List<OfflineQueueRow>> readPendingActions() {
    return (select(offlineQueueRows)
          ..where((row) => row.status.isNotIn(['COMPLETED', 'CANCELLED']))
          ..orderBy([(row) => OrderingTerm(expression: row.createdAt)]))
        .get();
  }

  Future<OfflineQueueRow?> readAction(String id) {
    return (select(
      offlineQueueRows,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
  }

  Future<void> recoverInterruptedActions() {
    return (update(
      offlineQueueRows,
    )..where((row) => row.status.equals('running'))).write(
      OfflineQueueRowsCompanion(
        status: const Value('failed'),
        lastError: const Value(
          'La aplicacion se cerro durante la sincronizacion. Verifica GLPI antes de reintentar.',
        ),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> enqueueAction({
    required String id,
    required String idempotencyKey,
    required int actionType,
    required Map<String, dynamic> payload,
    required DateTime createdAt,
  }) {
    return into(offlineQueueRows).insert(
      OfflineQueueRowsCompanion.insert(
        id: id,
        idempotencyKey: idempotencyKey,
        actionType: actionType,
        payloadJson: jsonEncode(payload),
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }

  Future<void> saveActionSnapshot({
    required String id,
    required Map<String, dynamic> payload,
    required String status,
    required int attempts,
    String? lastError,
  }) async {
    final changed =
        await (update(
          offlineQueueRows,
        )..where((row) => row.id.equals(id))).write(
          OfflineQueueRowsCompanion(
            payloadJson: Value(jsonEncode(payload)),
            status: Value(status),
            attempts: Value(attempts),
            lastError: Value(lastError),
            updatedAt: Value(DateTime.now()),
          ),
        );
    if (changed != 1) {
      throw StateError('No existe la accion offline $id.');
    }
  }

  Future<void> markActionRunning(String id) async {
    final row = await (select(
      offlineQueueRows,
    )..where((item) => item.id.equals(id))).getSingleOrNull();
    await (update(offlineQueueRows)..where((item) => item.id.equals(id))).write(
      OfflineQueueRowsCompanion(
        status: const Value('running'),
        attempts: Value((row?.attempts ?? 0) + 1),
        lastError: const Value(null),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> markActionFailed(String id, Object error) {
    return (update(
      offlineQueueRows,
    )..where((item) => item.id.equals(id))).write(
      OfflineQueueRowsCompanion(
        status: const Value('failed'),
        lastError: Value(error.toString()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deleteAction(String id) {
    return (delete(offlineQueueRows)..where((item) => item.id.equals(id))).go();
  }

  Future<void> clearActions() => delete(offlineQueueRows).go();

  Future<void> upsertLookupCache({
    required String lookupType,
    required List<Map<String, dynamic>> items,
  }) async {
    if (items.isEmpty) return;
    final now = DateTime.now();
    await batch((batch) {
      batch.insertAllOnConflictUpdate(
        lookupCacheRows,
        items.map((raw) {
          final id = int.tryParse(raw['id']?.toString() ?? '') ?? 0;
          final name =
              raw['name']?.toString() ?? raw['completename']?.toString() ?? '';
          return LookupCacheRowsCompanion.insert(
            lookupType: lookupType,
            glpiId: id,
            name: name,
            rawJson: jsonEncode(raw),
            updatedAt: now,
          );
        }).toList(),
      );
    });
  }

  Future<List<Map<String, dynamic>>> readLookupCache(String lookupType) async {
    final rows =
        await (select(lookupCacheRows)
              ..where((row) => row.lookupType.equals(lookupType))
              ..orderBy([(row) => OrderingTerm(expression: row.name)]))
            .get();
    return rows.map((row) {
      final decoded = jsonDecode(row.rawJson);
      final raw = decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded as Map);
      return raw;
    }).toList();
  }

  Future<DateTime?> getLookupCacheAge(String lookupType) async {
    final row =
        await (select(lookupCacheRows)
              ..where((row) => row.lookupType.equals(lookupType))
              ..limit(1))
            .getSingleOrNull();
    return row?.updatedAt;
  }

  Future<void> clearLookupCache(String lookupType) async {
    await (delete(
      lookupCacheRows,
    )..where((row) => row.lookupType.equals(lookupType))).go();
  }

  Future<void> upsertReceiptCache(Map<String, dynamic> receipt) async {
    final id = receipt['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final ticketId = int.tryParse(receipt['ticketId']?.toString() ?? '0') ?? 0;
    await into(receiptCacheRows).insertOnConflictUpdate(
      ReceiptCacheRowsCompanion.insert(
        id: id,
        ticketId: ticketId,
        code: receipt['code']?.toString() ?? '',
        requester: receipt['requester']?.toString() ?? '',
        requesterId: Value(
          int.tryParse(receipt['requesterId']?.toString() ?? ''),
        ),
        description: receipt['description']?.toString() ?? '',
        assetLinksJson: jsonEncode(receipt['assetLinks'] ?? []),
        ticketStatus:
            int.tryParse(receipt['ticketStatus']?.toString() ?? '1') ?? 1,
        createdAt:
            DateTime.tryParse(receipt['createdAt']?.toString() ?? '') ??
            DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> upsertReceiptCaches(List<Map<String, dynamic>> receipts) async {
    if (receipts.isEmpty) return;
    final now = DateTime.now();
    await batch((batch) {
      batch.insertAllOnConflictUpdate(
        receiptCacheRows,
        receipts
            .where((receipt) {
              return (receipt['id']?.toString() ?? '').isNotEmpty;
            })
            .map((receipt) {
              return ReceiptCacheRowsCompanion.insert(
                id: receipt['id']!.toString(),
                ticketId:
                    int.tryParse(receipt['ticketId']?.toString() ?? '0') ?? 0,
                code: receipt['code']?.toString() ?? '',
                requester: receipt['requester']?.toString() ?? '',
                requesterId: Value(
                  int.tryParse(receipt['requesterId']?.toString() ?? ''),
                ),
                description: receipt['description']?.toString() ?? '',
                assetLinksJson: jsonEncode(receipt['assetLinks'] ?? []),
                ticketStatus:
                    int.tryParse(receipt['ticketStatus']?.toString() ?? '1') ??
                    1,
                createdAt:
                    DateTime.tryParse(receipt['createdAt']?.toString() ?? '') ??
                    now,
                updatedAt: now,
              );
            })
            .toList(growable: false),
      );
    });
  }

  Future<void> replaceReceiptCache(List<Map<String, dynamic>> receipts) async {
    final now = DateTime.now();
    await transaction(() async {
      await delete(receiptCacheRows).go();
      if (receipts.isEmpty) return;
      await batch((batch) {
        batch.insertAllOnConflictUpdate(
          receiptCacheRows,
          receipts.map((receipt) {
            return ReceiptCacheRowsCompanion.insert(
              id: receipt['id']?.toString() ?? '',
              ticketId:
                  int.tryParse(receipt['ticketId']?.toString() ?? '0') ?? 0,
              code: receipt['code']?.toString() ?? '',
              requester: receipt['requester']?.toString() ?? '',
              requesterId: Value(
                int.tryParse(receipt['requesterId']?.toString() ?? ''),
              ),
              description: receipt['description']?.toString() ?? '',
              assetLinksJson: jsonEncode(receipt['assetLinks'] ?? []),
              ticketStatus:
                  int.tryParse(receipt['ticketStatus']?.toString() ?? '1') ?? 1,
              createdAt:
                  DateTime.tryParse(receipt['createdAt']?.toString() ?? '') ??
                  now,
              updatedAt: now,
            );
          }).toList(),
        );
      });
    });
  }

  Future<List<Map<String, dynamic>>> readReceiptCache() async {
    final rows =
        await (select(receiptCacheRows)..orderBy([
              (row) => OrderingTerm(
                expression: row.createdAt,
                mode: OrderingMode.desc,
              ),
            ]))
            .get();
    return rows.map((row) {
      final decoded = jsonDecode(row.assetLinksJson);
      final links = decoded is List ? decoded : [];
      return {
        'id': row.id,
        'ticketId': row.ticketId,
        'code': row.code,
        'requester': row.requester,
        'requesterId': row.requesterId,
        'description': row.description,
        'assetLinks': links,
        'ticketStatus': row.ticketStatus,
        'createdAt': row.createdAt.toIso8601String(),
      };
    }).toList();
  }

  Future<void> clearReceiptCache() async {
    await delete(receiptCacheRows).go();
  }

  Future<List<Map<String, dynamic>>> readReceiptCacheForUser({
    required int userId,
    required int limit,
    required int offset,
  }) async {
    final rows =
        await (select(receiptCacheRows)
              ..where((row) => row.requesterId.equals(userId))
              ..orderBy([
                (row) => OrderingTerm(
                  expression: row.createdAt,
                  mode: OrderingMode.desc,
                ),
              ])
              ..limit(limit, offset: offset))
            .get();
    return rows.map(_receiptCacheRowToMap).toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> readReceiptCacheForAsset({
    required String itemType,
    required int assetId,
    required int limit,
    required int offset,
  }) async {
    // La relacion esta persistida como JSON para conservar compatibilidad con
    // instalaciones existentes. json_extract evita cargar todos los resguardos
    // en Dart; el volumen se mantiene acotado por pagina.
    final rows = await customSelect(
      '''
      SELECT * FROM receipt_cache_rows
      WHERE EXISTS (
        SELECT 1 FROM json_each(asset_links_json)
        WHERE json_extract(json_each.value, '\$.itemType') = ?
          AND CAST(json_extract(json_each.value, '\$.assetId') AS INTEGER) = ?
      )
      ORDER BY created_at DESC
      LIMIT ? OFFSET ?
      ''',
      variables: [
        Variable<String>(itemType),
        Variable<int>(assetId),
        Variable<int>(limit),
        Variable<int>(offset),
      ],
      readsFrom: {receiptCacheRows},
    ).get();
    return rows
        .map((row) {
          final links = jsonDecode(row.read<String>('asset_links_json'));
          return <String, dynamic>{
            'id': row.read<String>('id'),
            'ticketId': row.read<int>('ticket_id'),
            'code': row.read<String>('code'),
            'requester': row.read<String>('requester'),
            'requesterId': row.readNullable<int>('requester_id'),
            'description': row.read<String>('description'),
            'assetLinks': links is List ? links : const [],
            'ticketStatus': row.read<int>('ticket_status'),
            'createdAt': row.read<DateTime>('created_at').toIso8601String(),
          };
        })
        .toList(growable: false);
  }

  Map<String, dynamic> _receiptCacheRowToMap(ReceiptCacheRow row) {
    final decoded = jsonDecode(row.assetLinksJson);
    return {
      'id': row.id,
      'ticketId': row.ticketId,
      'code': row.code,
      'requester': row.requester,
      'requesterId': row.requesterId,
      'description': row.description,
      'assetLinks': decoded is List ? decoded : const [],
      'ticketStatus': row.ticketStatus,
      'createdAt': row.createdAt.toIso8601String(),
    };
  }
}
