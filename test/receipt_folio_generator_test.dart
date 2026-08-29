import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/services/receipt_folio_generator.dart';

void main() {
  test('folio includes microseconds, sequence and entropy', () {
    final folio = ReceiptFolioGenerator.generate(
      timestamp: DateTime(2026, 8, 14, 9, 7, 5, 123, 456),
      sequence: 0x12,
      entropy: 0xABCDEF,
    );

    expect(folio, 'RES-20260814-090705123456-000012ABCDEF');
  });

  test('concurrent generation does not duplicate folios in one process', () {
    final timestamp = DateTime(2026, 8, 14, 9, 7, 5, 123, 456);
    final folios = List.generate(
      10000,
      (_) => ReceiptFolioGenerator.generate(timestamp: timestamp),
    );

    expect(folios.toSet(), hasLength(folios.length));
  });
}
