import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/services/receipt_cancellation_service.dart';

void main() {
  const service = ReceiptCancellationService();

  test('cancellation preserves the receipt and records business evidence', () {
    final content = service.buildContent(
      originalContent: '[RESGUARDO]\nCodigo: R-1',
      folio: 'R-1',
      reason: 'Asignacion incorrecta',
      actor: 'Tecnico TI',
      cancelledAt: DateTime.utc(2026, 8, 14, 18, 30),
      assetOwnerSnapshots: const ['Computer#10=7'],
    );

    expect(content, contains('[RESGUARDO]'));
    expect(content, contains('[ANULACION]'));
    expect(content, contains('Estatus de resguardo: Cancelado'));
    expect(content, contains('Asignaciones: NO MODIFICADAS automaticamente'));
    expect(content, contains('Computer#10=7'));
  });

  test('cancellation requires a non-empty reason', () {
    expect(
      () => service.buildContent(
        originalContent: '[RESGUARDO]',
        folio: 'R-1',
        reason: '  ',
        actor: 'Tecnico',
        cancelledAt: DateTime.utc(2026),
        assetOwnerSnapshots: const [],
      ),
      throwsArgumentError,
    );
  });
}
