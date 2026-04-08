import 'dart:io';

import 'package:mailer/mailer.dart';
import 'package:inventoryfront/services/receipt_email_service.dart';
import 'package:inventoryfront/services/receipt_notification_config.dart';

Future<void> main(List<String> args) async {
  final notificationConfig = const ReceiptNotificationConfig();
  final emailService = ReceiptEmailService();

  final employeeEmail = args.isNotEmpty ? args.first.trim() : '';
  final toRecipients = notificationConfig.buildToRecipients(
    employeeEmail: employeeEmail,
  );
  final ccRecipients = notificationConfig.buildCcRecipients();

  final tempDirectory = Directory.systemTemp;
  final pdfFile = File('${tempDirectory.path}\\resguardo_prueba_terminal.pdf');

  // Minimal PDF for SMTP validation from terminal.
  await pdfFile.writeAsBytes(_samplePdfBytes(), flush: true);

  stdout.writeln('Iniciando prueba SMTP con Gmail...');
  stdout.writeln('Archivo adjunto: ${pdfFile.path}');
  stdout.writeln('Destinatarios TO: ${toRecipients.join(', ')}');
  stdout.writeln('Destinatarios CC: ${ccRecipients.join(', ')}');

  try {
    await emailService.sendReceiptEmail(
      pdfFile: pdfFile,
      to: toRecipients,
      cc: ccRecipients,
      subject: 'Prueba SMTP Gmail',
      body: [
        'Este es un correo de prueba enviado desde la terminal.',
        '',
        if (employeeEmail.isNotEmpty) 'Correo del empleado incluido: $employeeEmail',
        'Si recibiste este mensaje, la configuracion SMTP esta funcionando.',
      ].join('\n'),
    );

    stdout.writeln('Correo enviado correctamente.');
  } on StateError catch (error) {
    stderr.writeln('Configuracion incompleta: ${error.message}');
    exitCode = 2;
  } on MailerException catch (error) {
    stderr.writeln('Fallo SMTP: ${error.message}');
    for (final problem in error.problems) {
      stderr.writeln('- ${problem.code}: ${problem.msg}');
    }
    exitCode = 3;
  } catch (error) {
    stderr.writeln('Error inesperado: $error');
    exitCode = 1;
  }
}

List<int> _samplePdfBytes() {
  const pdf = '''
%PDF-1.4
1 0 obj
<< /Type /Catalog /Pages 2 0 R >>
endobj
2 0 obj
<< /Type /Pages /Count 1 /Kids [3 0 R] >>
endobj
3 0 obj
<< /Type /Page /Parent 2 0 R /MediaBox [0 0 300 144] /Contents 4 0 R >>
endobj
4 0 obj
<< /Length 55 >>
stream
BT
/F1 12 Tf
40 90 Td
(Prueba SMTP desde terminal) Tj
ET
endstream
endobj
xref
0 5
0000000000 65535 f 
0000000010 00000 n 
0000000063 00000 n 
0000000122 00000 n 
0000000208 00000 n 
trailer
<< /Root 1 0 R /Size 5 >>
startxref
312
%%EOF
''';

  return pdf.codeUnits;
}
