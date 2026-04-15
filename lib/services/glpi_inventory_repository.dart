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
    'Rack',
    'PDU',
  ];

  static const int _limitPerType = 120;

  Future<List<InventoryAsset>> fetchAssets() async {
    final responses = await Future.wait(
      _inventoryTypes.map(_fetchTypeBatch),
      eagerError: false,
    );
    final assets = responses.expand((items) => items).toList();

    assets.sort((a, b) {
      final typeCompare = a.typeLabel.compareTo(b.typeLabel);
      if (typeCompare != 0) return typeCompare;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return assets;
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

  Future<List<InventoryAsset>> _fetchTypeBatch(String itemType) async {
    try {
      final page = await GlpiApiService.instance
          .listItems(itemType, start: 0, end: _limitPerType - 1)
          .timeout(const Duration(seconds: 8));
      return page
          .map((item) => InventoryAsset.fromMap(item, itemType: itemType))
          .toList();
    } on GlpiApiException catch (error) {
      final status = error.statusCode ?? 0;
      if (status == 401 || status == 403 || status == 404) {
        return const [];
      }
      rethrow;
    } on Exception {
      return const [];
    }
  }
}
