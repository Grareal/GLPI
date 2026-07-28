import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ReceiptPdfService {
  Future<Uint8List> generateReceiptPdf({
    required Map<String, String> receiptData,
    required List<Map<String, String>> detailRows,
    Uint8List? responsibleSignature,
    Uint8List? elaboratedSignature,
    Uint8List? approvedSignature,
    String? qrPayload,
  }) async {
    final document = pw.Document();
    final responsibleImage = _buildMemoryImage(responsibleSignature);
    final elaboratedImage = _buildMemoryImage(elaboratedSignature);
    final approvedImage = _buildMemoryImage(approvedSignature);

    final fontRegular = await PdfGoogleFonts.robotoRegular();
    final fontBold = await PdfGoogleFonts.robotoBold();

    document.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          margin: const pw.EdgeInsets.all(24),
          theme: pw.ThemeData.withFont(
            base: fontRegular,
            bold: fontBold,
          ),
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
                  image: responsibleImage,
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Expanded(
                child: _buildSignatureBox(
                  title: 'Elaboro',
                  name: receiptData['preparedBy'] ?? '',
                  image: elaboratedImage,
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Expanded(
                child: _buildSignatureBox(
                  title: 'Vo.Bo. Departamento T.I.',
                  name: receiptData['approvedBy'] ?? '',
                  image: approvedImage,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Recibi de conformidad el equipo listado en este documento. El resguardo puede incluir firmas digitales capturadas dentro de la aplicacion.',
            style: const pw.TextStyle(fontSize: 9, lineSpacing: 2),
          ),
        ],
      ),
    );

    return document.save();
  }

  pw.Widget _buildInfoTable(Map<String, String> data) {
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
                      padding: const pw.EdgeInsets.all(8),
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
            children: [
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
    pw.MemoryImage? image,
  }) {
    return pw.Column(
      children: [
        pw.Container(
          height: 90,
          width: double.infinity,
          padding: const pw.EdgeInsets.all(8),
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
        pw.SizedBox(height: 6),
        pw.Text(
          title.toUpperCase(),
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
        if (name.isNotEmpty)
          pw.Text(
            name,
            textAlign: pw.TextAlign.center,
            style: const pw.TextStyle(fontSize: 9),
          ),
      ],
    );
  }

  pw.MemoryImage? _buildMemoryImage(Uint8List? bytes) {
    if (bytes == null || bytes.isEmpty) return null;
    return pw.MemoryImage(bytes);
  }
}
