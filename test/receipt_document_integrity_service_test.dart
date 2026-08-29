import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/services/receipt_document_integrity_service.dart';

void main() {
  test('resend returns exactly the original signed PDF bytes', () async {
    final original = Uint8List.fromList(<int>[37, 80, 68, 70, 45, 49, 46, 55]);
    final hash = ReceiptDocumentIntegrityService.sha256Hex(original);
    final service = ReceiptDocumentIntegrityService(
      download: (documentId) async => Uint8List.fromList(original),
    );

    final verified = await service.downloadVerified(
      documentId: 42,
      expectedSha256: hash,
    );

    expect(verified.bytes, orderedEquals(original));
    expect(verified.sha256, hash);
    expect(verified.integrityWasVerified, isTrue);
  });

  test('blocks resend when the downloaded PDF was altered', () async {
    final original = Uint8List.fromList(<int>[1, 2, 3]);
    final altered = Uint8List.fromList(<int>[1, 2, 4]);
    final service = ReceiptDocumentIntegrityService(
      download: (documentId) async => altered,
    );

    expect(
      () => service.downloadVerified(
        documentId: 42,
        expectedSha256: ReceiptDocumentIntegrityService.sha256Hex(original),
      ),
      throwsA(isA<ReceiptDocumentIntegrityException>()),
    );
  });
}
