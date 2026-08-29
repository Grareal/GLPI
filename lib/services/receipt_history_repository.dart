import '../database/app_database.dart';
import '../models/glpi_models.dart';
import 'glpi_api_service.dart';
import 'glpi_tickets_repository.dart';
import 'performance_metrics.dart';

class ReceiptHistoryPage {
  const ReceiptHistoryPage({required this.items, required this.hasMore});

  final List<ResguardoRecord> items;
  final bool hasMore;
}

abstract interface class ReceiptHistoryCache {
  Future<List<Map<String, dynamic>>> forUser({
    required int userId,
    required int limit,
    required int offset,
  });

  Future<List<Map<String, dynamic>>> forAsset({
    required String itemType,
    required int assetId,
    required int limit,
    required int offset,
  });
}

class DriftReceiptHistoryCache implements ReceiptHistoryCache {
  DriftReceiptHistoryCache({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  @override
  Future<List<Map<String, dynamic>>> forUser({
    required int userId,
    required int limit,
    required int offset,
  }) => _database.readReceiptCacheForUser(
    userId: userId,
    limit: limit,
    offset: offset,
  );

  @override
  Future<List<Map<String, dynamic>>> forAsset({
    required String itemType,
    required int assetId,
    required int limit,
    required int offset,
  }) => _database.readReceiptCacheForAsset(
    itemType: itemType,
    assetId: assetId,
    limit: limit,
    offset: offset,
  );
}

abstract interface class ReceiptHistoryRemoteDataSource {
  Future<List<TicketRecord>> ticketsForUser({
    required int userId,
    required int start,
    required int end,
  });

  Future<List<TicketRecord>> ticketsForAsset({
    required String itemType,
    required int assetId,
    required int start,
    required int end,
  });
}

class GlpiReceiptHistoryRemoteDataSource
    implements ReceiptHistoryRemoteDataSource {
  GlpiReceiptHistoryRemoteDataSource({GlpiApiService? api})
    : _api = api ?? GlpiApiService.instance;

  final GlpiApiService _api;

  @override
  Future<List<TicketRecord>> ticketsForUser({
    required int userId,
    required int start,
    required int end,
  }) async {
    // Ticket_User es la relacion GLPI; nunca se compara nombre/correo/texto.
    final links = await _api.getChildItems(
      itemType: 'User',
      id: userId,
      relation: 'Ticket_User',
      start: start,
      end: end,
      expandDropdowns: false,
    );
    return _ticketsFromLinks(links);
  }

  @override
  Future<List<TicketRecord>> ticketsForAsset({
    required String itemType,
    required int assetId,
    required int start,
    required int end,
  }) async {
    final links = await _api.getChildItems(
      itemType: itemType,
      id: assetId,
      relation: 'Item_Ticket',
      start: start,
      end: end,
      expandDropdowns: false,
    );
    return _ticketsFromLinks(links);
  }

  Future<List<TicketRecord>> _ticketsFromLinks(
    List<Map<String, dynamic>> links,
  ) async {
    final ticketIds = links
        .map(
          (link) => int.tryParse(
            (link['tickets_id'] ?? link['tickets_id_dropdown'] ?? '')
                .toString(),
          ),
        )
        .whereType<int>()
        .where((id) => id > 0)
        .toSet();
    final tickets = await _api.getMultipleItems('Ticket', ticketIds);
    return tickets
        .map(TicketRecord.fromMap)
        .where(_isReceipt)
        .toList(growable: false);
  }

  bool _isReceipt(TicketRecord ticket) {
    return ticket.description.contains('[RESGUARDO]') ||
        ticket.title.contains('RES-');
  }
}

class ReceiptHistoryRepository {
  ReceiptHistoryRepository({
    ReceiptHistoryCache? cache,
    ReceiptHistoryRemoteDataSource? remote,
  }) : _cache = cache ?? DriftReceiptHistoryCache(),
       _remote = remote ?? GlpiReceiptHistoryRemoteDataSource();

  static final ReceiptHistoryRepository instance = ReceiptHistoryRepository();

  final ReceiptHistoryCache _cache;
  final ReceiptHistoryRemoteDataSource _remote;

  Future<ReceiptHistoryPage> forUser({
    required int userId,
    int page = 0,
    int pageSize = 20,
  }) {
    return PerformanceMetrics.instance.measure(
      'history.user',
      () => _forUser(userId: userId, page: page, pageSize: pageSize),
      endpoint: 'User/Ticket_User',
    );
  }

  Future<ReceiptHistoryPage> _forUser({
    required int userId,
    required int page,
    required int pageSize,
  }) async {
    final offset = page * pageSize;
    final cached = await _cache.forUser(
      userId: userId,
      limit: pageSize + 1,
      offset: offset,
    );
    if (cached.isNotEmpty) return _fromCache(cached, pageSize);

    final remote = await _remote.ticketsForUser(
      userId: userId,
      start: offset,
      end: offset + pageSize,
    );
    return _fromTickets(remote, pageSize);
  }

  Future<ReceiptHistoryPage> forAsset({
    required String itemType,
    required int assetId,
    int page = 0,
    int pageSize = 20,
  }) {
    return PerformanceMetrics.instance.measure(
      'history.asset',
      () => _forAsset(
        itemType: itemType,
        assetId: assetId,
        page: page,
        pageSize: pageSize,
      ),
      endpoint: '$itemType/Item_Ticket',
    );
  }

  Future<ReceiptHistoryPage> _forAsset({
    required String itemType,
    required int assetId,
    required int page,
    required int pageSize,
  }) async {
    final offset = page * pageSize;
    final cached = await _cache.forAsset(
      itemType: itemType,
      assetId: assetId,
      limit: pageSize + 1,
      offset: offset,
    );
    if (cached.isNotEmpty) return _fromCache(cached, pageSize);

    final remote = await _remote.ticketsForAsset(
      itemType: itemType,
      assetId: assetId,
      start: offset,
      end: offset + pageSize,
    );
    return _fromTickets(remote, pageSize);
  }

  ReceiptHistoryPage _fromCache(List<Map<String, dynamic>> rows, int pageSize) {
    final hasMore = rows.length > pageSize;
    return ReceiptHistoryPage(
      items: rows
          .take(pageSize)
          .map(GlpiTicketsRepository.recordFromCacheMap)
          .toList(growable: false),
      hasMore: hasMore,
    );
  }

  ReceiptHistoryPage _fromTickets(List<TicketRecord> tickets, int pageSize) {
    final hasMore = tickets.length > pageSize;
    return ReceiptHistoryPage(
      items: tickets
          .take(pageSize)
          .map(_recordFromTicket)
          .toList(growable: false),
      hasMore: hasMore,
    );
  }

  ResguardoRecord _recordFromTicket(TicketRecord ticket) {
    final raw = <String, dynamic>{
      'id': ticket.id.toString(),
      'ticketId': ticket.id,
      'code': ticket.title.split('|').first.trim(),
      'requester': ticket.requester,
      'requesterId': ticket.requesterId,
      'description': ticket.description,
      'assetLinks': const <Map<String, dynamic>>[],
      'ticketStatus': ticket.raw['status'] ?? 1,
      'createdAt': ticket.date,
    };
    return GlpiTicketsRepository.recordFromCacheMap(raw);
  }
}
