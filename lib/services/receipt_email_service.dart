import 'dart:io';

import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

import 'office_smtp_config.dart';

class ReceiptEmailService {
  ReceiptEmailService({OfficeSmtpConfig? smtpConfig})
    : _smtpConfig = smtpConfig;

  final OfficeSmtpConfig? _smtpConfig;

  Future<void> sendReceiptEmail({
    required File pdfFile,
    required List<String> to,
    required List<String> cc,
    required String subject,
    required String body,
  }) async {
    final smtpConfig = _smtpConfig ?? await OfficeSmtpConfig.load();
    if (!smtpConfig.isConfigured) {
      throw StateError(
        'Configura una cuenta SMTP y su contrasena antes de enviar correos.',
      );
    }

    if (to.isEmpty) {
      throw StateError('No hay destinatarios configurados para el resguardo.');
    }

    final smtpServer = SmtpServer(
      smtpConfig.host,
      port: smtpConfig.port,
      username: smtpConfig.username,
      password: smtpConfig.password,
      ssl: false,
      allowInsecure: smtpConfig.ignoreBadCertificate,
      ignoreBadCertificate: smtpConfig.ignoreBadCertificate,
    );

    final message = Message()
      ..from = Address(smtpConfig.username, smtpConfig.senderName)
      ..recipients.addAll(to)
      ..ccRecipients.addAll(cc)
      ..subject = subject
      ..text = body
      ..attachments = [FileAttachment(pdfFile)];

    if (smtpConfig.useStartTls) {
      await send(message, smtpServer).timeout(const Duration(seconds: 30));
      return;
    }

    final smtpWithoutTls = SmtpServer(
      smtpConfig.host,
      port: smtpConfig.port,
      username: smtpConfig.username,
      password: smtpConfig.password,
      ssl: true,
      allowInsecure: smtpConfig.ignoreBadCertificate,
      ignoreBadCertificate: smtpConfig.ignoreBadCertificate,
    );

    await send(message, smtpWithoutTls).timeout(const Duration(seconds: 30));
  }

  Future<void> sendTestEmail(String recipient) async {
    final smtpConfig = _smtpConfig ?? await OfficeSmtpConfig.load();
    if (!smtpConfig.isConfigured) {
      throw StateError('Configura SMTP antes de enviar una prueba.');
    }
    if (!recipient.contains('@') || !recipient.contains('.')) {
      throw StateError('Captura un correo de prueba valido.');
    }

    final smtpServer = SmtpServer(
      smtpConfig.host,
      port: smtpConfig.port,
      username: smtpConfig.username,
      password: smtpConfig.password,
      ssl: !smtpConfig.useStartTls,
      allowInsecure: smtpConfig.ignoreBadCertificate,
      ignoreBadCertificate: smtpConfig.ignoreBadCertificate,
    );

    final message = Message()
      ..from = Address(smtpConfig.username, smtpConfig.senderName)
      ..recipients.add(recipient.trim())
      ..subject = 'Prueba SMTP - Resguardos TI'
      ..text = 'La configuracion SMTP de la app funciona correctamente.';

    await send(message, smtpServer).timeout(const Duration(seconds: 30));
  }
}
