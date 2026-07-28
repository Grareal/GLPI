import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/app_database.dart';
import '../models/glpi_models.dart';
import 'glpi_api_service.dart';

class GlpiInventoryRepository {
  GlpiInventoryRepository._();

  static final GlpiInventoryRepository instance = GlpiInventoryRepository._();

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
    'Rack', 'PDU', 'Enclosure', 'Datacenter',
    'PassiveDCEquipment', 'Cable', 'Consumable', 'Cartridge',
  ];

  static const int _pageSize = 250;
  static const int _limitPerType = 6000;
  static const int _maxConcurrentTypes = 3;
  static const int _defaultQueryLimit = 50;
  static const String _legacyCacheKey = 'glpi_inventory_local_db';
  static const String _migrationKey = 'inventory_drift_migration_v1';

  final AppDatabase _database = AppDatabase.instance;
  bool _isSyncing = false;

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
    int limit = _defaultQueryLimit,
    int offset = 0,
  }) async {
    final rows = await _database.readInventory(
      query: query,
      itemType: itemType,
      limit: limit,
      offset: offset,
    );
    return _parseAssets(rows);
  }

  Future<int> countAssets({String? itemType}) async {
    return _database.inventoryCount(itemType: itemType);
  }

  Future<List<String>> getDistinctTypes() async {
    return _database.readDistinctTypes();
  }

  Future<void> syncSilently() async {
    if (_isSyncing) return;
    _isSyncing = true;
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
      _isSyncing = false;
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
    return GlpiApiService.instance.createItem('Computer', body);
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