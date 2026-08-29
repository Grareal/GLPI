import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/models/glpi_models.dart';
import 'package:inventoryfront/services/receipt_history_repository.dart';

void main() {
  test('usuario sin resguardos devuelve empty state paginable', () async {
    final repository = ReceiptHistoryRepository(
      cache: _Cache(),
      remote: _Remote(),
    );
    final page = await repository.forUser(userId: 7);
    expect(page.items, isEmpty);
    expect(page.hasMore, isFalse);
  });

  test('historial de usuario conserva múltiples y cancelados', () async {
    final repository = ReceiptHistoryRepository(
      cache: _Cache(userRows: [_row(1), _row(2, cancelled: true)]),
      remote: _Remote(),
    );
    final page = await repository.forUser(userId: 7, pageSize: 10);
    expect(page.items, hasLength(2));
    expect(page.items.last.receiptStatus, ReceiptStatus.cancelled);
  });

  test('paginación pide una fila adicional sin exponerla', () async {
    final repository = ReceiptHistoryRepository(
      cache: _Cache(userRows: [_row(1), _row(2), _row(3)]),
      remote: _Remote(),
    );
    final page = await repository.forUser(userId: 7, pageSize: 2);
    expect(page.items, hasLength(2));
    expect(page.hasMore, isTrue);
  });

  test('historial por activo usa relación itemtype e ID', () async {
    final repository = ReceiptHistoryRepository(
      cache: _Cache(assetRows: [_row(3)]),
      remote: _Remote(),
    );
    final page = await repository.forAsset(itemType: 'Computer', assetId: 42);
    expect(page.items.single.assetLinks.single.assetId, 42);
  });
}

Map<String, dynamic> _row(int id, {bool cancelled = false}) => {
  'id': 'local-$id',
  'ticketId': id,
  'code': 'RES-$id',
  'requester': 'Luis',
  'requesterId': 7,
  'description': [
    '[RESGUARDO]',
    'Codigo: RES-$id',
    'Ubicacion: Oficina',
    'Aprobado por: Técnico',
    'Estatus de firma: Firmado',
    'Estatus de resguardo: ${cancelled ? 'Cancelado' : 'Activo'}',
  ].join('\n'),
  'assetLinks': [
    {
      'linkId': 1,
      'assetId': 42,
      'itemType': 'Computer',
      'typeLabel': 'Computadora',
      'name': 'Laptop',
      'serial': 'SER',
      'inventoryNumber': 'INV',
    },
  ],
  'ticketStatus': 1,
  'createdAt': '2026-08-14T10:00:00Z',
};

class _Cache implements ReceiptHistoryCache {
  _Cache({this.userRows = const [], this.assetRows = const []});
  final List<Map<String, dynamic>> userRows;
  final List<Map<String, dynamic>> assetRows;

  @override
  Future<List<Map<String, dynamic>>> forUser({
    required int userId,
    required int limit,
    required int offset,
  }) async => userRows.skip(offset).take(limit).toList();

  @override
  Future<List<Map<String, dynamic>>> forAsset({
    required String itemType,
    required int assetId,
    required int limit,
    required int offset,
  }) async => assetRows.skip(offset).take(limit).toList();
}

class _Remote implements ReceiptHistoryRemoteDataSource {
  @override
  Future<List<TicketRecord>> ticketsForAsset({
    required String itemType,
    required int assetId,
    required int start,
    required int end,
  }) async => const [];

  @override
  Future<List<TicketRecord>> ticketsForUser({
    required int userId,
    required int start,
    required int end,
  }) async => const [];
}
