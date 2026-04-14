import '../models/glpi_models.dart';
import 'glpi_api_service.dart';

class GlpiLookupRepository {
  GlpiLookupRepository._();

  static final GlpiLookupRepository instance = GlpiLookupRepository._();

  Future<List<GlpiLookupValue>> fetchLocations() async {
    return _fetchLookupValues('Location');
  }

  Future<List<GlpiLookupValue>> fetchManufacturers() async {
    return _fetchLookupValues('Manufacturer');
  }

  Future<List<GlpiLookupValue>> fetchComputerModels() async {
    return _fetchLookupValues('ComputerModel');
  }

  Future<List<GlpiLookupValue>> fetchStates() async {
    return _fetchLookupValues('State');
  }

  Future<List<GlpiLookupValue>> fetchUserTitles() async {
    return _fetchLookupValues('UserTitle');
  }

  Future<List<GlpiLookupValue>> _fetchLookupValues(String itemType) async {
    final items = await GlpiApiService.instance.listItems(
      itemType,
      start: 0,
      end: 300,
    );
    return items.map(GlpiLookupValue.fromMap).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }
}
