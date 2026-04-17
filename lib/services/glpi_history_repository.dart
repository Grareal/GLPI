import '../models/glpi_models.dart';
import 'glpi_api_service.dart';
import 'glpi_users_repository.dart';

class GlpiHistoryRepository {
  GlpiHistoryRepository._();

  static final GlpiHistoryRepository instance = GlpiHistoryRepository._();

  Future<List<HistoryRecord>> fetchHistory() async {
    final items = await GlpiApiService.instance.listItems(
      'Log', 
      end: 99,
    );
    final users = await GlpiUsersRepository.instance.fetchUsers();
    final userMap = <String, String>{
      for (final user in users) user.id.toString(): user.displayName,
    };
    final session = GlpiApiService.instance.session.value;
    final activeEntityId = session?.activeEntityId;
    final relevantTypes = {'User', 'Computer', 'Ticket', 'Item_Ticket'};

    final history =
        items
            .map(HistoryRecord.fromMap)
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
                label: item.label,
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
}
