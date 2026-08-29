import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/glpi_models.dart';

class AssetQrReference {
  const AssetQrReference({required this.itemType, required this.id});

  final String itemType;
  final int id;
}

class AssetQrService {
  const AssetQrService();

  String encode({required String itemType, required int id}) {
    if (!RegExp(r'^[A-Za-z][A-Za-z0-9_]*$').hasMatch(itemType) || id <= 0) {
      throw ArgumentError('Referencia de activo inválida.');
    }
    return 'glpi://asset/$itemType/$id';
  }

  AssetQrReference? decode(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null || uri.scheme != 'glpi' || uri.host != 'asset') return null;
    if (uri.pathSegments.length != 2) return null;
    final itemType = uri.pathSegments.first;
    final id = int.tryParse(uri.pathSegments.last);
    if (!RegExp(r'^[A-Za-z][A-Za-z0-9_]*$').hasMatch(itemType) ||
        id == null ||
        id <= 0) {
      return null;
    }
    return AssetQrReference(itemType: itemType, id: id);
  }

  Future<Uint8List> buildLabelPdf(InventoryAsset asset) async {
    final regular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Roboto-Regular.ttf'),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Roboto-Bold.ttf'),
    );
    final payload = encode(itemType: asset.itemType, id: asset.id);
    final document = pw.Document();
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(
          100 * PdfPageFormat.mm,
          65 * PdfPageFormat.mm,
        ),
        margin: const pw.EdgeInsets.all(12),
        build: (_) => pw.Row(
          children: [
            pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: payload,
              width: 120,
              height: 120,
            ),
            pw.SizedBox(width: 14),
            pw.Expanded(
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    asset.name,
                    style: pw.TextStyle(font: bold, fontSize: 13),
                  ),
                  pw.SizedBox(height: 5),
                  pw.Text(
                    'Inventario: ${asset.inventoryNumber}',
                    style: pw.TextStyle(font: regular),
                  ),
                  pw.Text(
                    'Tipo: ${asset.typeLabel}',
                    style: pw.TextStyle(font: regular),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return document.save();
  }
}
