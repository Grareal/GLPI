import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/services/receipt_pdf_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'PDF conserva tres firmas PNG de distinta proporcion sin overflow',
    () async {
      final signatures = <Uint8List>[
        await _signaturePng(80, 40, phase: 0),
        await _signaturePng(900, 450, phase: 1),
        await _signaturePng(700, 180, phase: 2),
        await _signaturePng(220, 760, phase: 3),
      ];
      final service = ReceiptPdfService();

      for (final assetCount in const [1, 2, 7, 100]) {
        final first = assetCount % signatures.length;
        final stopwatch = Stopwatch()..start();
        final bytes = await service.generateReceiptPdf(
          receiptData: _receiptData,
          detailRows: _rows(assetCount),
          responsibleSignature: signatures[first],
          elaboratedSignature: signatures[(first + 1) % signatures.length],
          approvedSignature: signatures[(first + 2) % signatures.length],
          qrPayload: 'RES-F6-$assetCount',
        );
        stopwatch.stop();

        expect(String.fromCharCodes(bytes.take(4)), '%PDF');
        expect(bytes.length, greaterThan(5000));
        expect(stopwatch.elapsed, lessThan(const Duration(seconds: 5)));

        final structure = String.fromCharCodes(bytes);
        final imageObjects = RegExp(
          r'/Subtype\s*/Image',
        ).allMatches(structure).length;
        final pages = RegExp(
          r'/Type\s*/Page(?!s)',
        ).allMatches(structure).length;
        expect(
          imageObjects,
          greaterThanOrEqualTo(3),
          reason: 'Las tres firmas deben quedar embebidas como imagenes.',
        );
        expect(pages, greaterThanOrEqualTo(1));
        expect(pages, lessThanOrEqualTo(assetCount == 100 ? 12 : 3));
        // ignore: avoid_print
        print(
          'PHASE6_PDF assets=$assetCount milliseconds='
          '${stopwatch.elapsedMilliseconds} bytes=${bytes.length} '
          'pages=$pages images=$imageObjects',
        );
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}

const _receiptData = <String, String>{
  'folio': 'RES-F6-UNICODE',
  'employeeName': 'Jose Nunez Alvarez',
  'employeeNumber': '12345',
  'position': 'Tecnico de operacion',
  'movementType': 'Asignacion',
  'department': 'Tecnologias de Informacion',
  'receiptDate': '2026-08-16',
  'division': 'Division Mexico',
  'returnDate': '',
  'company': 'Compania de auditoria',
  'loanType': 'Permanente',
  'site': 'Ciudad de Mexico',
  'observations': 'Acentos: á é í ó ú, ñ, Ñ, ¿pregunta? y ¡aviso!',
  'preparedBy': 'Tecnico responsable',
  'approvedBy': 'Aprobador de T.I.',
  'technicianLogin': 'tecnico.uat',
  'technicianProfile': 'Tecnico',
  'technicianEntity': 'Entidad UAT',
};

List<Map<String, String>> _rows(int count) => List.generate(
  count,
  (index) => <String, String>{
    'cantidad': '1',
    'descripcion': 'Computadora portatil numero $index',
    'serie': 'SERIE-$index',
    'interno': 'INV-$index',
    'estatus': 'En uso',
    'devolucion': '',
    'observaciones': 'Equipo con cargador y bateria',
  },
);

Future<Uint8List> _signaturePng(
  int width,
  int height, {
  required int phase,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final paint = ui.Paint()
    ..color = ui.Color(0xff153a66 + 0x000a0a0a * phase)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = (width < height ? width : height) / 18
    ..strokeCap = ui.StrokeCap.round;
  final path = ui.Path()..moveTo(width * 0.08, height * 0.62);
  for (var index = 1; index <= 6; index++) {
    final x = width * (0.08 + index * 0.135);
    final y = height * (index.isEven ? 0.28 : 0.72);
    path.quadraticBezierTo(x - width * 0.05, height * 0.5, x, y);
  }
  canvas.drawPath(path, paint);
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  if (data == null) throw StateError('No fue posible codificar la firma PNG.');
  return data.buffer.asUint8List();
}
