import 'dart:io';

import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

import 'office_smtp_config.dart';

class ReceiptEmailService {
  ReceiptEmailService({
    OfficeSmtpConfig smtpConfig = const OfficeSmtpConfig(),
  }) : _smtpConfig = smtpConfig;

  final OfficeSmtpConfig _smtpConfig;

  Future<void> sendReceiptEmail({
    required File pdfFile,
    required List<String> to,
    required List<String> cc,
    required String subject,
    required String body,
  }) async {
    if (!_smtpConfig.isConfigured) {
      throw StateError(
        'Configura tu cuenta Gmail y tu App Password en office_smtp_config.dart antes de enviar correos.',
      );
    }

    if (to.isEmpty) {
      throw StateError('No hay destinatarios configurados para el resguardo.');
    }

    final smtpServer = SmtpServer(
      _smtpConfig.host,
      port: _smtpConfig.port,
      username: _smtpConfig.username,
      password: _smtpConfig.password,
      ssl: false,
      allowInsecure: _smtpConfig.ignoreBadCertificate,
      ignoreBadCertificate: _smtpConfig.ignoreBadCertificate,
    );

    final message = Message()
      ..from = Address(_smtpConfig.username, _smtpConfig.senderName)
      ..recipients.addAll(to)
      ..ccRecipients.addAll(cc)
      ..subject = subject
      ..text = body
      ..attachments = [FileAttachment(pdfFile)];

    if (_smtpConfig.useStartTls) {
      await send(message, smtpServer);
      return;
    }

    final smtpWithoutTls = SmtpServer(
      _smtpConfig.host,
      port: _smtpConfig.port,
      username: _smtpConfig.username,
      password: _smtpConfig.password,
      ssl: true,
      allowInsecure: _smtpConfig.ignoreBadCertificate,
      ignoreBadCertificate: _smtpConfig.ignoreBadCertificate,
    );

    await send(message, smtpWithoutTls);
  }
}
