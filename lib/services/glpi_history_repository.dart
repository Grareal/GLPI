import '../models/glpi_models.dart';
import 'glpi_api_service.dart';
import 'performance_metrics.dart';

class GlpiHistoryRepository {
  GlpiHistoryRepository._();

  static final GlpiHistoryRepository instance = GlpiHistoryRepository._();

  Future<List<HistoryRecord>> fetchHistory() {
    return PerformanceMetrics.instance.measure(
      'history.list',
      _fetchHistoryNow,
      endpoint: 'Log',
    );
  }

  Future<List<HistoryRecord>> _fetchHistoryNow() async {
    final items = await GlpiApiService.instance.listItems(
      'Log',
      end: 199,
      expandDropdowns: false,
      params: const {'sort': 'id', 'order': 'DESC'},
    );
    final parsedItems = items
        .map(HistoryRecord.fromMap)
        .toList(growable: false);
    final userIds = parsedItems
        .map((item) => int.tryParse(item.userName))
        .whereType<int>()
        .where((id) => id > 0)
        .toSet();
    final users = await GlpiApiService.instance.getMultipleItems(
      'User',
      userIds,
    );
    final userMap = <String, String>{
      for (final raw in users)
        if (raw['id'] != null)
          raw['id'].toString(): GlpiUserRecord.fromMap(raw).displayName,
    };
    final relevantTypes = {
      'User',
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
      'Ticket',
      'Item_Ticket',
      'Document',
      'Document_Item',
    };

    final history =
        parsedItems
            .where(
              (item) =>
                  (relevantTypes.contains(item.itemType) ||
                  item.label.toLowerCase().contains('ticket') ||
                  item.description.toLowerCase().contains('resguardo') ||
                  item.description.toLowerCase().contains('computer')),
              // Quitamos el filtro estricto de item.entitiesId == activeEntityId
              // para permitir ver hijos cuando la sesión es recursiva.
            )
            .map((item) {
              final resolvedUserName = userMap[item.userName] ?? item.userName;
              return HistoryRecord(
                id: item.id,
                label: _historyLabel(item),
                description: item.description,
                itemType: item.itemType,
                itemId: item.itemId,
                userName: resolvedUserName,
                date: item.date,
                entitiesId: item.entitiesId,
                raw: item.raw,
              );
            })
            .toList()
          ..sort((a, b) => b.id.compareTo(a.id));
    return history;
  }

  String _historyLabel(HistoryRecord item) {
    final type = item.itemType.isEmpty ? 'elemento' : item.itemType;
    final oldValue = item.raw['old_value']?.toString().trim() ?? '';
    final newValue = item.raw['new_value']?.toString().trim() ?? '';
    if (oldValue.isEmpty && newValue.isNotEmpty) {
      return 'Alta o vinculacion en $type';
    }
    if (oldValue.isNotEmpty && newValue.isEmpty) {
      return 'Baja o desvinculacion en $type';
    }
    return 'Actualizacion de $type';
  }
}
