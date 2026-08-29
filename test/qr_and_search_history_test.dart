import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/services/asset_qr_service.dart';
import 'package:inventoryfront/services/search_history_service.dart';
import 'package:inventoryfront/services/search_debouncer.dart';
import 'package:inventoryfront/widgets/qr_scanner_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('QR generado se lee como el mismo activo', () {
    const service = AssetQrService();
    final payload = service.encode(itemType: 'Computer', id: 42);
    final decoded = service.decode(payload)!;
    expect(decoded.itemType, 'Computer');
    expect(decoded.id, 42);
    expect(service.decode('texto-desconocido'), isNull);
  });

  test('escaneo consecutivo evita repetido y admite múltiples', () {
    final accumulator = MultiScanAccumulator();
    final now = DateTime.utc(2026, 8, 14);
    expect(accumulator.add('A', now), isTrue);
    expect(
      accumulator.add('A', now.add(const Duration(milliseconds: 50))),
      isFalse,
    );
    expect(
      accumulator.add('B', now.add(const Duration(milliseconds: 60))),
      isTrue,
    );
    expect(accumulator.values, ['A', 'B']);
  });

  test('historial conserva máximo 20, reutiliza y permite borrar', () async {
    SharedPreferences.setMockInitialValues({});
    const service = SearchHistoryService();
    for (var index = 0; index < 25; index++) {
      await service.add('consulta $index', {'scope': 'all'});
    }
    var items = await service.read();
    expect(items, hasLength(20));
    expect(items.first.text, 'consulta 24');
    await service.remove(items.first);
    items = await service.read();
    expect(items, hasLength(19));
    await service.clear();
    expect(await service.read(), isEmpty);
  });

  testWidgets('debounce ejecuta solo la última búsqueda a los 300 ms', (
    tester,
  ) async {
    final debouncer = SearchDebouncer();
    var calls = 0;
    debouncer.run(() => calls++);
    debouncer.run(() => calls++);
    await tester.pump(const Duration(milliseconds: 299));
    expect(calls, 0);
    await tester.pump(const Duration(milliseconds: 1));
    expect(calls, 1);
    debouncer.dispose();
  });
}
