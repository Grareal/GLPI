import '../models/glpi_models.dart';
import 'glpi_api_service.dart';

class GlpiInventoryRepository {
  GlpiInventoryRepository._();

  static final GlpiInventoryRepository instance =
      GlpiInventoryRepository._();

  Future<List<InventoryAsset>> fetchAssets() async {
    final items = await GlpiApiService.instance.listItems(
      'Computer',
      start: 0,
      end: 400,
    );
    return items.map(InventoryAsset.fromMap).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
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
}
