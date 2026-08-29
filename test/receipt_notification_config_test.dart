import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/services/receipt_notification_config.dart';

void main() {
  test('adds valid employee email and removes duplicates', () {
    const config = ReceiptNotificationConfig(
      requiredRecipients: ['ti@example.test', 'TI@example.test'],
      ccRecipients: ['auditoria@example.test', 'AUDITORIA@example.test'],
    );

    expect(config.buildToRecipients(employeeEmail: 'user@example.test'), [
      'ti@example.test',
      'user@example.test',
    ]);
    expect(config.buildCcRecipients(), ['auditoria@example.test']);
  });

  test('does not add malformed employee email', () {
    const config = ReceiptNotificationConfig();
    expect(config.buildToRecipients(employeeEmail: 'invalid'), isEmpty);
  });
}
