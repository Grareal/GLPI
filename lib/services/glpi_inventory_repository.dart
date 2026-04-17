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

  // Descarga optimizada en paralelo para mayor velocidad
  Future<void> syncSilently() async {
    if (_isSyncing) return;
    _isSyncing = true;

    try {
      if (_cachedAssets.isEmpty) {
        await loadCache();
      }

      final List<Future<List<InventoryAsset>>> futures = _inventoryTypes.map((type) async {
        final typeAssets = <InventoryAsset>[];
        int start = 0;
        const int pageSize = 500;

        try {
          while (start < _limitPerType) {
            final page = await GlpiApiService.instance
                .listItems(type, start: start, end: start + pageSize - 1)
                .timeout(const Duration(seconds: 25));

            if (page.isEmpty) break;

            final parsed = page
                .map((item) => InventoryAsset.fromMap(item, itemType: type))
                .toList();
            
            typeAssets.addAll(parsed);

            // Si la página no está llena, es que no hay más
            if (page.length < pageSize) break;
            start += pageSize;
          }
          return typeAssets;
        } catch (e) {
          debugPrint('Error crítico cargando tipo $type: $e');
          return typeAssets; // Devolvemos lo que hayamos alcanzado a bajar
        }
      }).toList();

      final results = await Future.wait(futures);
      final newAssets = results.expand((x) => x).toList();

      _cachedAssets = newAssets;
      _cachedAssets.sort((a, b) {
        final tc = a.typeLabel.compareTo(b.typeLabel);
        if (tc != 0) return tc;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
      
      totalAssets.value = _cachedAssets.length;
      await saveCache();
    } finally {
      _isSyncing = false;
    }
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

  Future<void> updateAssetOwner(String itemType, int id, int ownerId, String ownerName) async {
    final index = _cachedAssets.indexWhere((a) => a.id == id && a.itemType == itemType);
    if (index != -1) {
      final old = _cachedAssets[index];
      _cachedAssets[index] = InventoryAsset(
        id: old.id,
        itemType: old.itemType,
        typeLabel: old.typeLabel,
        name: old.name,
        serial: old.serial,
        inventoryNumber: old.inventoryNumber,
        status: old.status,
        statusId: old.statusId,
        entity: old.entity,
        location: old.location,
        locationId: old.locationId,
        manufacturer: old.manufacturer,
        manufacturerId: old.manufacturerId,
        model: old.model,
        modelId: old.modelId,
        ownerName: ownerName.isEmpty ? 'Sin asignar' : ownerName,
        ownerId: ownerId == 0 ? null : ownerId,
        comment: old.comment,
        raw: Map<String, dynamic>.from(old.raw)
          ..['users_id'] = ownerId
          ..['users_id_dropdown'] = ownerName,
      );
      totalAssets.value = _cachedAssets.length; // Notifica cambios si hay listeners
      await saveCache();
    }
  }
}
