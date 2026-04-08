import 'dart:io';

import 'package:flutter_email_sender/flutter_email_sender.dart';

class ReceiptEmailService {
  Future<void> composeReceiptEmail({
    required File pdfFile,
    required List<String> to,
    required List<String> cc,
    required String subject,
    required String body,
  }) async {
    final email = Email(
      subject: subject,
      body: body,
      recipients: to,
      cc: cc,
      attachmentPaths: [pdfFile.path],
      isHTML: false,
    );

    await FlutterEmailSender.send(email);
  }
}
