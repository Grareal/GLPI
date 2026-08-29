import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'receipt_document_integrity_service.dart';
import 'receipt_sync_models.dart';

class ReceiptLocalArtifactStore {
  const ReceiptLocalArtifactStore({this.rootDirectory});

  final Directory? rootDirectory;

  Future<ReceiptSyncDocument> persist({
    required String localUuid,
    required String filename,
    required Uint8List pdfBytes,
    required Map<String, Uint8List> signatures,
  }) async {
    if (localUuid.trim().isEmpty || pdfBytes.isEmpty) {
      throw ArgumentError('UUID y PDF no vacio son obligatorios.');
    }
    final pdfHash = ReceiptDocumentIntegrityService.sha256Hex(pdfBytes);
    final signatureHashes = signatures.map(
      (name, bytes) =>
          MapEntry(name, ReceiptDocumentIntegrityService.sha256Hex(bytes)),
    );

    if (kIsWeb) {
      return ReceiptSyncDocument(
        filename: filename,
        localPath: '',
        sha256: pdfHash,
        byteLength: pdfBytes.length,
        inlineBase64: base64Encode(pdfBytes),
        signatureSha256: signatureHashes,
        signatureInlineBase64: signatures.map(
          (name, bytes) => MapEntry(name, base64Encode(bytes)),
        ),
      );
    }

    final base = rootDirectory ?? await getApplicationSupportDirectory();
    final jobDirectory = Directory('${base.path}/receipt_jobs/$localUuid');
    await jobDirectory.create(recursive: true);
    final pdfFile = File('${jobDirectory.path}/$filename');
    await pdfFile.writeAsBytes(pdfBytes, flush: true);
    final signaturePaths = <String, String>{};
    for (final entry in signatures.entries) {
      final file = File('${jobDirectory.path}/firma_${entry.key}.png');
      await file.writeAsBytes(entry.value, flush: true);
      signaturePaths[entry.key] = file.path;
    }
    return ReceiptSyncDocument(
      filename: filename,
      localPath: pdfFile.path,
      sha256: pdfHash,
      byteLength: pdfBytes.length,
      signaturePaths: signaturePaths,
      signatureSha256: signatureHashes,
    );
  }

  Future<Uint8List> readPdf(ReceiptSyncDocument document) async {
    final inline = document.inlineBase64;
    final bytes = inline != null && inline.isNotEmpty
        ? Uint8List.fromList(base64Decode(inline))
        : await File(document.localPath).readAsBytes();
    final actual = ReceiptDocumentIntegrityService.sha256Hex(bytes);
    if (actual != document.sha256 || bytes.length != document.byteLength) {
      throw const ReceiptDocumentIntegrityException(
        'El PDF local no supera la verificacion SHA-256.',
      );
    }
    return bytes;
  }

  Future<void> verifySignatures(ReceiptSyncDocument document) async {
    for (final expected in document.signatureSha256.entries) {
      final inline = document.signatureInlineBase64[expected.key];
      final path = document.signaturePaths[expected.key];
      final bytes = inline != null && inline.isNotEmpty
          ? base64Decode(inline)
          : await File(path ?? '').readAsBytes();
      final actual = ReceiptDocumentIntegrityService.sha256Hex(bytes);
      if (actual != expected.value) {
        throw ReceiptDocumentIntegrityException(
          'La firma ${expected.key} no supera la verificacion SHA-256.',
        );
      }
    }
  }
}
