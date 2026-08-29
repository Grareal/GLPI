import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/services/receipt_pdf_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'audit benchmark: PDF remains valid with accents and many assets',
    () async {
      final service = ReceiptPdfService();
      final receiptData = <String, String>{
        'folio': 'RES-AUDIT-001',
        'employeeName': 'José Núñez Álvarez',
        'employeeNumber': '12345',
        'position': 'Técnico de operación',
        'movementType': 'Asignación',
        'department': 'Tecnologías de Información',
        'receiptDate': '2026-08-14',
        'division': 'División México',
        'returnDate': '',
        'company': 'Compañía de auditoría',
        'loanType': 'Permanente',
        'site': 'Ciudad de México',
        'observations': List.filled(
          12,
          'Línea con á é í ó ú, ñ, Ñ, ¿pregunta? y ¡aviso!',
        ).join(' '),
        'preparedBy': 'Técnico responsable',
        'approvedBy': 'Aprobador de T.I.',
      };

      Future<Duration> generate(int assetCount) async {
        final stopwatch = Stopwatch()..start();
        final bytes = await service.generateReceiptPdf(
          receiptData: receiptData,
          detailRows: List.generate(
            assetCount,
            (index) => <String, String>{
              'cantidad': '1',
              'descripcion': 'Computadora portátil número $index',
              'serie': 'SERIE-$index',
              'interno': 'INV-$index',
              'estatus': 'En uso',
              'devolucion': '',
              'observaciones': 'Equipo con cargador y batería',
            },
          ),
          qrPayload: 'RES-AUDIT-001',
        );
        stopwatch.stop();
        expect(bytes.length, greaterThan(1000));
        expect(String.fromCharCodes(bytes.take(4)), '%PDF');
        // ignore: avoid_print
        print(
          'AUDIT_METRIC pdf_assets=$assetCount milliseconds=${stopwatch.elapsedMilliseconds} bytes=${bytes.length}',
        );
        return stopwatch.elapsed;
      }

      await generate(1);
      await generate(100);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
