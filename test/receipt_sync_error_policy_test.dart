import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/services/glpi_api_service.dart';
import 'package:inventoryfront/services/glpi_receipt_sync_gateway.dart';

void main() {
  test('classifies timeout, 401, 429 and 5xx as retryable', () {
    for (final status in <int?>[null, 401, 408, 429, 500, 503]) {
      final result = ReceiptSyncErrorPolicy.classify(
        GlpiApiException('failure', statusCode: status),
      );
      expect(result.retryable, isTrue, reason: 'HTTP $status');
      expect(result.statusCode, status);
    }
  });

  test('classifies 400 and 403 as permanent', () {
    for (final status in <int>[400, 403, 404, 409, 422]) {
      final result = ReceiptSyncErrorPolicy.classify(
        GlpiApiException('failure', statusCode: status),
      );
      expect(result.retryable, isFalse, reason: 'HTTP $status');
      expect(result.statusCode, status);
    }
  });
}
