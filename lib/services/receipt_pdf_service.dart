import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'performance_metrics.dart';

class ReceiptPdfService {
  static Future<pw.Font>? _regularFont;
  static Future<pw.Font>? _boldFont;

  Future<Uint8List> generateReceiptPdf({
    required Map<String, String> receiptData,
    required List<Map<String, String>> detailRows,
    Uint8List? responsibleSignature,
    Uint8List? elaboratedSignature,
    Uint8List? approvedSignature,
    String? qrPayload,
  }) async {
    return PerformanceMetrics.instance.measure('pdf.generate', () async {
      final document = pw.Document();
      final responsibleImage = _buildMemoryImage(responsibleSignature);
      final elaboratedImage = _buildMemoryImage(elaboratedSignature);
      final approvedImage = _buildMemoryImage(approvedSignature);

      final fonts = await Future.wait([
        _regularFont ??= _loadFont('assets/fonts/Roboto-Regular.ttf'),
        _boldFont ??= _loadFont('assets/fonts/Roboto-Bold.ttf'),
      ]);
      final fontRegular = fonts[0];
      final fontBold = fonts[1];

      document.addPage(
        pw.MultiPage(
          pageTheme: pw.PageTheme(
            margin: const pw.EdgeInsets.all(24),
            theme: pw.ThemeData.withFont(base: fontRegular, bold: fontBold),
          ),
          build: (context) => [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'RESGUARDO DE EQUIPO',
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'Asignacion de herramientas de trabajo, activos y otros',
                      style: const pw.TextStyle(fontSize: 11),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      receiptData['folio'] ?? 'SIN FOLIO',
                      style: const pw.TextStyle(fontSize: 12),
                    ),
                    if (qrPayload != null && qrPayload.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 6),
                      pw.BarcodeWidget(
                        barcode: pw.Barcode.qrCode(),
                        data: qrPayload,
                        drawText: false,
                        width: 58,
                        height: 58,
                      ),
                    ],
                  ],
                ),
              ],
            ),
            if (qrPayload != null && qrPayload.trim().isNotEmpty) ...[
              pw.SizedBox(height: 6),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Text(
                  'Escanea para buscar el resguardo en la app',
                  style: const pw.TextStyle(
                    fontSize: 8,
                    color: PdfColors.grey600,
                  ),
                ),
              ),
            ],
            pw.SizedBox(height: 16),
            _buildInfoTable(receiptData),
            pw.SizedBox(height: 18),
            _buildDetailsTable(detailRows),
            pw.SizedBox(height: 24),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: _buildSignatureBox(
                    title: 'Nombre y firma del responsable',
                    name: receiptData['employeeName'] ?? '',
                    date: receiptData['receiptDate'] ?? '',
                    image: responsibleImage,
                  ),
                ),
                pw.SizedBox(width: 16),
                pw.Expanded(
                  child: _buildSignatureBox(
                    title: 'Elaboro',
                    name: receiptData['preparedBy'] ?? '',
                    date: receiptData['receiptDate'] ?? '',
                    image: elaboratedImage,
                  ),
                ),
                pw.SizedBox(width: 16),
                pw.Expanded(
                  child: _buildSignatureBox(
                    title: 'Vo.Bo. Departamento T.I.',
                    name: receiptData['approvedBy'] ?? '',
                    date: receiptData['receiptDate'] ?? '',
                    image: approvedImage,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 18),
            pw.RichText(
              text: pw.TextSpan(
                children: [
                  pw.TextSpan(
                    text: 'NOTA: ',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  const pw.TextSpan(
                    text:
                        'Recibi de conformidad el equipo listado en este documento. El resguardo puede incluir firmas digitales capturadas dentro de la aplicacion.',
                  ),
                ],
                style: const pw.TextStyle(fontSize: 9, lineSpacing: 2),
              ),
            ),
          ],
        ),
      );

      return document.save();
    });
  }

  static Future<pw.Font> _loadFont(String assetPath) async {
    final data = await rootBundle.load(assetPath);
    return pw.Font.ttf(data.buffer.asByteData());
  }

  pw.Widget _buildInfoTable(Map<String, String> data) {
    final technician = <String>[
      data['preparedBy'] ?? '',
      data['technicianLogin'] ?? '',
      data['technicianProfile'] ?? '',
      data['technicianEntity'] ?? '',
    ].where((value) => value.trim().isNotEmpty).toSet().join(' · ');
    final rows = <List<String>>[
      ['Resguardante', data['employeeName'] ?? ''],
      ['No. colaborador', data['employeeNumber'] ?? ''],
      ['Puesto', data['position'] ?? ''],
      ['Tipo de movimiento', data['movementType'] ?? ''],
      ['Departamento', data['department'] ?? ''],
      ['Fecha resguardo', data['receiptDate'] ?? ''],
      ['Division', data['division'] ?? ''],
      ['Fecha devolucion', data['returnDate'] ?? ''],
      ['Empresa', data['company'] ?? ''],
      ['Tipo de prestamo', data['loanType'] ?? ''],
      if (technician.isNotEmpty) ['Tecnico GLPI', technician],
      ['Lugar y fecha', '${data['site'] ?? ''}, ${data['receiptDate'] ?? ''}'],
      ['Observaciones', data['observations'] ?? ''],
    ];

    return pw.Table(
      columnWidths: const {
        0: pw.FlexColumnWidth(1.1),
        1: pw.FlexColumnWidth(1.9),
      },
      border: pw.TableBorder.all(color: PdfColors.grey300),
      children: rows
          .map(
            (row) => pw.TableRow(
              children: row
                  .map(
                    (value) => pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text(
                        value,
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    ),
                  )
                  .toList(),
            ),
          )
          .toList(),
    );
  }

  pw.Widget _buildDetailsTable(List<Map<String, String>> detailRows) {
    final headers = [
      'Cant.',
      'Descripcion',
      'Serie',
      'Interno',
      'Estatus',
      'Devolucion',
      'Observaciones',
    ];

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      columnWidths: const {
        0: pw.FlexColumnWidth(.7),
        1: pw.FlexColumnWidth(2.2),
        2: pw.FlexColumnWidth(1.4),
        3: pw.FlexColumnWidth(1.2),
        4: pw.FlexColumnWidth(1.2),
        5: pw.FlexColumnWidth(1.4),
        6: pw.FlexColumnWidth(2),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: headers
              .map(
                (header) => pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Text(
                    header,
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        ...detailRows.map(
          (item) => pw.TableRow(
            children:
                [
                      item['cantidad'] ?? '',
                      item['descripcion'] ?? '',
                      item['serie'] ?? '',
                      item['interno'] ?? '',
                      item['estatus'] ?? '',
                      item['devolucion'] ?? '',
                      item['observaciones'] ?? '',
                    ]
                    .map(
                      (value) => pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(
                          value,
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),
                    )
                    .toList(),
          ),
        ),
      ],
    );
  }

  pw.Widget _buildSignatureBox({
    required String title,
    required String name,
    required String date,
    pw.MemoryImage? image,
  }) {
    return pw.Column(
      children: [
        pw.Container(
          height: 118,
          width: double.infinity,
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey500),
          ),
          child: image == null
              ? pw.Center(
                  child: pw.Text(
                    'Firma pendiente',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey600,
                    ),
                  ),
                )
              : pw.Image(image, fit: pw.BoxFit.contain),
        ),
        pw.SizedBox(height: 10),
        pw.Container(height: 1, color: PdfColors.grey700),
        pw.SizedBox(height: 7),
        pw.Text(
          title.toUpperCase(),
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
        if (name.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 5),
            child: pw.Text(
              name,
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 9),
            ),
          ),
        if (date.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 5),
            child: pw.Text(
              'Fecha: $date',
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
      ],
    );
  }

  pw.MemoryImage? _buildMemoryImage(Uint8List? bytes) {
    if (bytes == null || bytes.isEmpty) return null;
    return pw.MemoryImage(bytes);
  }
}
