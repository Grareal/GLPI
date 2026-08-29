import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/app_database.dart';
import '../models/glpi_models.dart';
import 'glpi_api_service.dart';
import 'performance_metrics.dart';

typedef GlpiInventoryItemCreator =
    Future<int> Function(String itemType, Map<String, dynamic> input);

class InventoryPage {
  const InventoryPage({
    required this.items,
    required this.types,
    required this.page,
    required this.pageSize,
    required this.total,
    required this.hasMore,
  });

  final List<InventoryAsset> items;
  final List<String> types;
  final int page;
  final int pageSize;
  final int total;
  final bool hasMore;
}

class GlpiInventoryRepository {
  GlpiInventoryRepository._({
    AppDatabase? database,
    GlpiInventoryItemCreator? itemCreator,
  }) : _database = database ?? AppDatabase.instance,
       _itemCreator = itemCreator ?? GlpiApiService.instance.createItem;

  static final GlpiInventoryRepository instance = GlpiInventoryRepository._();

  factory GlpiInventoryRepository.forTesting({
    required AppDatabase database,
    required GlpiInventoryItemCreator itemCreator,
  }) => GlpiInventoryRepository._(database: database, itemCreator: itemCreator);

  static const List<String> _inventoryTypes = [
    'Computer',
    'Monitor',
    'Printer',
    'NetworkEquipment',
    'Peripheral',
    'Phone',
    'Software',
    'SoftwareLicense',
    'Rack',
    'PDU',
    'Enclosure',
    'Datacenter',
    'PassiveDCEquipment',
    'Cable',
    'Consumable',
    'Cartridge',
  ];

  static const List<String> _optionalTypes = [
    'Rack',
    'PDU',
    'Enclosure',
    'Datacenter',
    'PassiveDCEquipment',
    'Cable',
    'Consumable',
    'Cartridge',
  ];

  static const int _pageSize = 250;
  static const int _limitPerType = 6000;
  static const int _maxConcurrentTypes = 3;
  static const int _defaultQueryLimit = 50;
  static const String _legacyCacheKey = 'glpi_inventory_local_db';
  static const String _migrationKey = 'inventory_drift_migration_v1';

  final AppDatabase _database;
  final GlpiInventoryItemCreator _itemCreator;
  Future<void>? _syncInFlight;

  final ValueNotifier<int> totalAssets = ValueNotifier<int>(0);
  final ValueNotifier<int> cacheRevision = ValueNotifier<int>(0);
  final ValueNotifier<bool> isSyncing = ValueNotifier<bool>(false);

  Future<void> init() async {
    await _migrateLegacyCacheOnce();
    await _loadCount();
  }

  Future<void> _loadCount() async {
    try {
      totalAssets.value = await _database.inventoryCount();
      cacheRevision.value++;
    } catch (error, stackTrace) {
      debugPrint('No fue posible leer el conteo local: $error\n$stackTrace');
    }
  }

  Future<List<InventoryAsset>> queryAssets({
    String query = '',
    String? itemType,
    String statusFilter = '',
    String locationFilter = '',
    int limit = _defaultQueryLimit,
    int offset = 0,
  }) async {
    return PerformanceMetrics.instance.measure(
      query.trim().isEmpty ? 'inventory.page' : 'inventory.search',
      () async {
        final rows = await _database.readInventory(
          query: query,
          itemType: itemType,
          statusFilter: statusFilter,
          locationFilter: locationFilter,
          limit: limit,
          offset: offset,
        );
        return _parseAssets(rows);
      },
      endpoint: 'sqlite/inventory',
    );
  }

  Future<InventoryPage> fetchAssetsPage({
    int page = 1,
    int pageSize = 50,
    String query = '',
    String? itemType,
    int stateId = 0,
    int locationId = 0,
  }) async {
    final safePage = page < 1 ? 1 : page;
    final safePageSize = pageSize.clamp(10, 100);
    final queryString = Uri(
      queryParameters: {
        'page': '$safePage',
        'pageSize': '$safePageSize',
        if (query.trim().isNotEmpty) 'search': query.trim(),
        if (itemType?.trim().isNotEmpty == true) 'itemType': itemType!.trim(),
        if (stateId > 0) 'stateId': '$stateId',
        if (locationId > 0) 'locationId': '$locationId',
      },
    ).query;
    try {
      final response = await GlpiApiService.instance.getPluginJson(
        '/plugins/colaboradores/api/activos?$queryString',
      );
      if (response is! Map || response['items'] is! List) {
        throw const GlpiApiException(
          'GLPI devolvio una pagina de activos invalida.',
        );
      }
      final rawItems = (response['items'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(growable: false);
      final byType = <String, List<Map<String, dynamic>>>{};
      for (final raw in rawItems) {
        final type = raw['_appItemType']?.toString() ?? 'Computer';
        byType.putIfAbsent(type, () => []).add(raw);
      }
      final generation = DateTime.now().microsecondsSinceEpoch;
      await Future.wait(
        byType.entries.map(
          (entry) => _database.upsertInventoryBatch(
            itemType: entry.key,
            generation: generation,
            items: entry.value,
          ),
        ),
      );
      final total = int.tryParse('${response['total']}') ?? rawItems.length;
      if (query.trim().isEmpty &&
          itemType == null &&
          stateId == 0 &&
          locationId == 0) {
        totalAssets.value = total;
      }
      cacheRevision.value++;
      return InventoryPage(
        items: _parseAssets(rawItems),
        types: (response['types'] as List? ?? const [])
            .map((value) => value.toString())
            .where((value) => value.isNotEmpty)
            .toList(growable: false),
        page: int.tryParse('${response['page']}') ?? safePage,
        pageSize: int.tryParse('${response['pageSize']}') ?? safePageSize,
        total: total,
        hasMore: response['hasMore'] == true,
      );
    } on GlpiApiException catch (error) {
      if (error.statusCode != 404) rethrow;
      final offset = (safePage - 1) * safePageSize;
      final local = await queryAssets(
        query: query,
        itemType: itemType,
        limit: safePageSize,
        offset: offset,
      );
      final total = await countAssets(itemType: itemType);
      return InventoryPage(
        items: local,
        types: await getDistinctTypes(),
        page: safePage,
        pageSize: safePageSize,
        total: total,
        hasMore: offset + local.length < total,
      );
    }
  }

  Future<int> countAssets({String? itemType}) async {
    return _database.inventoryCount(itemType: itemType);
  }

  Future<List<String>> getDistinctTypes() async {
    return _database.readDistinctTypes();
  }

  Future<void> syncSilently() {
    final running = _syncInFlight;
    if (running != null) return running;
    final future = PerformanceMetrics.instance.measure(
      'inventory.sync',
      _syncSilentlyNow,
      endpoint: 'search/inventory',
    );
    _syncInFlight = future;
    return future.whenComplete(() => _syncInFlight = null);
  }

  Future<void> _syncSilentlyNow() async {
    isSyncing.value = true;
    try {
      for (
        var start = 0;
        start < _inventoryTypes.length;
        start += _maxConcurrentTypes
      ) {
        final end = (start + _maxConcurrentTypes).clamp(
          0,
          _inventoryTypes.length,
        );
        final group = _inventoryTypes.sublist(start, end);
        await Future.wait(group.map(_syncType));
      }
      await _loadCount();
    } finally {
      isSyncing.value = false;
    }
  }

  Future<void> _syncType(String itemType) async {
    final generation = DateTime.now().microsecondsSinceEpoch;
    final isOptional = _optionalTypes.contains(itemType);
    var start = 0;
    try {
      while (start < _limitPerType) {
        // Intentar search endpoint primero (3-10x más rápido), fallback a listItems
        List<Map<String, dynamic>> page;
        try {
          page = await GlpiApiService.instance
              .listItemsViaSearch(
                itemType,
                start: start,
                end: start + _pageSize - 1,
              )
              .timeout(
                isOptional
                    ? const Duration(seconds: 10)
                    : const Duration(seconds: 20),
              );
        } catch (_) {
          page = await GlpiApiService.instance
              .listItems(
                itemType,
                start: start,
                end: start + _pageSize - 1,
                expandDropdowns: false,
              )
              .timeout(
                isOptional
                    ? const Duration(seconds: 15)
                    : const Duration(seconds: 30),
              );
        }
        if (page.isEmpty) break;
        await _database.upsertInventoryBatch(
          itemType: itemType,
          generation: generation,
          items: page,
        );
        if (page.length < _pageSize) break;
        start += _pageSize;
      }
      await _database.finishTypeSync(
        itemType: itemType,
        generation: generation,
      );
    } catch (error, stackTrace) {
      if (isOptional) {
        debugPrint('$itemType no disponible (opcional): $error');
        return;
      }
      await _database.recordSyncError(itemType, error);
      debugPrint(
        'Se conservó la caché anterior de $itemType: $error\n$stackTrace',
      );
    }
  }

  Future<int> createAsset({
    required String name,
    required String serial,
    required String inventoryNumber,
    required String comment,
    int? manufacturerId,
    String manufacturerName = '',
    int? modelId,
    String modelName = '',
    int? locationId,
    String locationName = '',
    int? statusId,
    String statusName = '',
  }) async {
    final body = <String, dynamic>{
      'name': name.trim(),
      'serial': serial.trim(),
      'otherserial': inventoryNumber.trim(),
      'comment': comment.trim(),
    };
    if (manufacturerId != null) body['manufacturers_id'] = manufacturerId;
    if (modelId != null) body['computermodels_id'] = modelId;
    if (locationId != null) body['locations_id'] = locationId;
    if (statusId != null) body['states_id'] = statusId;
    final id = await _itemCreator('Computer', body);

    // The inventory and receipt picker read from Drift. Cache the confirmed
    // GLPI id immediately so the newly-created asset is visible without a full
    // multi-itemtype synchronization. A later sync will enrich/canonicalize it.
    final currentSession = GlpiApiService.instance.session.value;
    final cached = <String, dynamic>{
      'id': id,
      ...body,
      '_appItemType': 'Computer',
      if (manufacturerName.trim().isNotEmpty)
        'manufacturers_id_dropdown': manufacturerName.trim(),
      if (modelName.trim().isNotEmpty)
        'computermodels_id_dropdown': modelName.trim(),
      if (locationName.trim().isNotEmpty)
        'locations_id_dropdown': locationName.trim(),
      if (statusName.trim().isNotEmpty) 'states_id_dropdown': statusName.trim(),
      'entities_id': ?currentSession?.activeEntityId,
      if (currentSession?.activeEntityName.trim().isNotEmpty == true)
        'entities_id_dropdown': currentSession!.activeEntityName.trim(),
    };
    try {
      await _database.upsertInventoryBatch(
        itemType: 'Computer',
        generation: DateTime.now().microsecondsSinceEpoch,
        items: <Map<String, dynamic>>[cached],
      );
      await _loadCount();
    } catch (error, stackTrace) {
      // GLPI already confirmed creation. Do not report a false creation failure
      // that could make the user retry and create a duplicate remotely.
      debugPrint(
        'Activo Computer#$id creado en GLPI, pero no pudo guardarse en cache: '
        '$error\n$stackTrace',
      );
    }
    return id;
  }

  Future<void> updateAsset(
    int id, {
    required String name,
    required String serial,
    required String inventoryNumber,
    required String comment,
    int? manufacturerId,
    int? modelId,
    int? locationId,
    int? statusId,
  }) {
    final body = <String, dynamic>{
      'name': name.trim(),
      'serial': serial.trim(),
      'otherserial': inventoryNumber.trim(),
      'comment': comment.trim(),
    };
    if (manufacturerId != null) body['manufacturers_id'] = manufacturerId;
    if (modelId != null) body['computermodels_id'] = modelId;
    if (locationId != null) body['locations_id'] = locationId;
    if (statusId != null) body['states_id'] = statusId;
    return GlpiApiService.instance.updateItem('Computer', id, body);
  }

  Future<void> deleteAsset(int id) {
    return GlpiApiService.instance.deleteItem('Computer', id);
  }

  Future<void> updateAssetOwner(
    String itemType,
    int id,
    int ownerId,
    String ownerName,
  ) async {
    await _database.updateOwner(
      assetKey: '$itemType#$id',
      ownerId: ownerId,
      ownerName: ownerName,
    );
  }

  Future<InventoryAsset> fetchAssetDetail(
    String itemType,
    int id, {
    InventoryAsset? fallback,
  }) async {
    final remote = await PerformanceMetrics.instance.measure(
      'inventory.detail',
      () => GlpiApiService.instance.getItem(itemType, id),
      endpoint: '$itemType/:id',
    );
    final merged = <String, dynamic>{
      if (fallback != null) ...fallback.raw,
      ...remote,
      'id': id,
      '_appItemType': itemType,
    };
    return InventoryAsset.fromMap(merged, itemType: itemType);
  }

  Future<void> updateAssetClassification({
    required String itemType,
    required int id,
    int? locationId,
    int? statusId,
  }) async {
    if (!InventoryAsset.classificationItemTypes.contains(itemType)) {
      throw StateError(
        'GLPI no expone estado/ubicacion comun para $itemType en esta app.',
      );
    }
    if (locationId == null && statusId == null) return;
    await GlpiApiService.instance.updateItem(itemType, id, <String, dynamic>{
      'locations_id': ?locationId,
      'states_id': ?statusId,
    });
  }

  List<InventoryAsset> _parseAssets(List<Map<String, dynamic>> rows) {
    return rows.map((raw) {
      final itemType =
          raw['_appItemType']?.toString() ??
          raw['itemtype']?.toString() ??
          _guessItemType(raw);
      return InventoryAsset.fromMap(raw, itemType: itemType);
    }).toList();
  }

  String _guessItemType(Map<String, dynamic> raw) {
    return raw['_appItemType']?.toString() ?? 'Computer';
  }

  Future<void> _migrateLegacyCacheOnce() async {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool(_migrationKey) == true) return;
    final legacyJson = preferences.getString(_legacyCacheKey);
    if (legacyJson != null && legacyJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(legacyJson);
        if (decoded is List) {
          final byType = <String, List<Map<String, dynamic>>>{};
          for (final entry in decoded.whereType<Map>()) {
            final map = Map<String, dynamic>.from(entry);
            final type = map['_appItemType']?.toString() ?? 'Computer';
            final rawValue = map['raw'];
            if (rawValue is Map) {
              final raw = Map<String, dynamic>.from(rawValue);
              raw['_appItemType'] = type;
              byType.putIfAbsent(type, () => []).add(raw);
            }
          }
          final generation = DateTime.now().microsecondsSinceEpoch;
          for (final entry in byType.entries) {
            await _database.upsertInventoryBatch(
              itemType: entry.key,
              generation: generation,
              items: entry.value,
            );
            await _database.finishTypeSync(
              itemType: entry.key,
              generation: generation,
            );
          }
        }
      } catch (error) {
        debugPrint('No se pudo migrar la caché antigua: $error');
      }
    }
    await preferences.setBool(_migrationKey, true);
    await preferences.remove(_legacyCacheKey);
  }
}
