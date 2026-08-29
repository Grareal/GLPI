class ReceiptNotificationConfig {
  const ReceiptNotificationConfig({
    this.requiredRecipients = const [],
    this.ccRecipients = const [],
    this.includeEmployeeCompanyEmail = true,
  });

  final List<String> requiredRecipients;
  final List<String> ccRecipients;
  final bool includeEmployeeCompanyEmail;

  List<String> buildToRecipients({String? employeeEmail}) {
    final recipients = <String>[
      ...requiredRecipients,
      if (includeEmployeeCompanyEmail && _isValidEmail(employeeEmail))
        employeeEmail!.trim(),
    ];
    return _uniqueRecipients(recipients);
  }

  List<String> buildCcRecipients() => _uniqueRecipients(ccRecipients);

  bool _isValidEmail(String? value) {
    if (value == null) return false;
    final normalized = value.trim();
    return normalized.contains('@') && normalized.contains('.');
  }

  List<String> _uniqueRecipients(List<String> values) {
    final normalized = <String>{};
    for (final value in values) {
      final email = value.trim().toLowerCase();
      if (email.isNotEmpty) {
        normalized.add(email);
      }
    }
    return normalized.toList();
  }
}
