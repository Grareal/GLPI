import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  static const int _limitPerType = 6000;

  List<InventoryAsset> _cachedAssets = [];
  bool _isSyncing = false;
  final ValueNotifier<int> totalAssets = ValueNotifier<int>(0);

  List<InventoryAsset> get cachedAssets => _cachedAssets;

  Future<void> loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('glpi_inventory_local_db');
      if (jsonString != null) {
        final List<dynamic> decoded = jsonDecode(jsonString);
        _cachedAssets = decoded.map((raw) {
          return InventoryAsset.fromMap(raw['raw'], itemType: raw['_appItemType'] ?? '');
        }).toList();

        _cachedAssets.sort((a, b) {
          final typeCompare = a.typeLabel.compareTo(b.typeLabel);
          if (typeCompare != 0) return typeCompare;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
        totalAssets.value = _cachedAssets.length;
      }
    } catch (e) {
      _cachedAssets = [];
    }
  }

  Future<void> saveCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = _cachedAssets.map((asset) {
        return {
          '_appItemType': asset.itemType,
          'raw': asset.raw,
        };
      }).toList();
      await prefs.setString('glpi_inventory_local_db', jsonEncode(jsonList));
    } catch (e) {
      // Ignorar errores de escritura para no quebrar app
    }
  }

  // Descarga en bloque en el background, sin detener las pantallas
  Future<void> syncSilently() async {
    if (_isSyncing) return;
    _isSyncing = true;

    if (_cachedAssets.isEmpty) {
      await loadCache();
    }

    final newAssets = <InventoryAsset>[];
    const int pageSize = 500; 

    for (final type in _inventoryTypes) {
      int start = 0;
      while (start < _limitPerType) {
        try {
          final page = await GlpiApiService.instance
              .listItems(type, start: start, end: start + pageSize - 1)
              .timeout(const Duration(seconds: 40)); 

          if (page.isEmpty) break;

          final parsed = page
              .map((item) => InventoryAsset.fromMap(item, itemType: type))
              .toList();

          newAssets.addAll(parsed);

          if (page.length < pageSize) {
            break;
          }
          start += pageSize;
        } catch (e) {
          break; // Timeout o error, pasar al siguiente modulo de GLPI
        }
      }
    }

    _cachedAssets = newAssets;
    _cachedAssets.sort((a, b) {
      final tc = a.typeLabel.compareTo(b.typeLabel);
      if (tc != 0) return tc;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    totalAssets.value = _cachedAssets.length;

    await saveCache();
    _isSyncing = false;
  }

  // Wrapper robusto para pantallas que esperaban la lectura antigua
  Future<List<InventoryAsset>> fetchAssets() async {
    if (_cachedAssets.isEmpty) {
      await loadCache();
    }
    // Si la cache interna y la cache leida esta vacia, esperar un resync obligado (primer login)
    if (_cachedAssets.isEmpty) {
      await syncSilently();
    }
    return _cachedAssets;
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
    return GlpiApiService.instance.createItem('Computer', {
      'name': name.trim(),
      'serial': serial.trim(),
      'otherserial': inventoryNumber.trim(),
      'comment': comment.trim(),
      'manufacturers_id': ?manufacturerId,
      'computermodels_id': ?modelId,
      'locations_id': ?locationId,
      'states_id': ?statusId,
    });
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
    return GlpiApiService.instance.updateItem('Computer', id, {
      'name': name.trim(),
      'serial': serial.trim(),
      'otherserial': inventoryNumber.trim(),
      'comment': comment.trim(),
      'manufacturers_id': ?manufacturerId,
      'computermodels_id': ?modelId,
      'locations_id': ?locationId,
      'states_id': ?statusId,
    });
  }

  Future<void> deleteAsset(int id) {
    return GlpiApiService.instance.deleteItem('Computer', id);
  }

  // _fetchTypeBatch is no longer used but kept for backwards compatibility internally if needed
  Future<List<InventoryAsset>> _fetchTypeBatch(String itemType) async {
    try {
      final page = await GlpiApiService.instance
          .listItems(itemType, start: 0, end: 200)
          .timeout(const Duration(seconds: 25));
      return page
          .map((item) => InventoryAsset.fromMap(item, itemType: itemType))
          .toList();
    } catch (e) {
      return const [];
    }
  }
}
