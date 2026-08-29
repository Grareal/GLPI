import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/services/receipt_document_integrity_service.dart';
import 'package:inventoryfront/services/receipt_local_artifact_store.dart';
import 'package:inventoryfront/services/receipt_sync_models.dart';

void main() {
  test('PDF and signatures survive a store restart with SHA-256', () async {
    final root = await Directory.systemTemp.createTemp('receipt-artifacts-');
    addTearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });
    final pdf = Uint8List.fromList(<int>[37, 80, 68, 70, 1, 2, 3]);
    final signatures = <String, Uint8List>{
      'responsable': Uint8List.fromList(<int>[1, 3, 5]),
      'elabora': Uint8List.fromList(<int>[2, 4, 6]),
      'aprueba': Uint8List.fromList(<int>[7, 8, 9]),
    };

    final stored = await ReceiptLocalArtifactStore(rootDirectory: root).persist(
      localUuid: 'stable-uuid',
      filename: 'firmado.pdf',
      pdfBytes: pdf,
      signatures: signatures,
    );
    final restored = ReceiptSyncDocument.fromJson(stored.toJson());
    final restartedStore = ReceiptLocalArtifactStore(rootDirectory: root);

    expect(await restartedStore.readPdf(restored), orderedEquals(pdf));
    await restartedStore.verifySignatures(restored);
    expect(restored.sha256, ReceiptDocumentIntegrityService.sha256Hex(pdf));
    expect(restored.signatureSha256, hasLength(3));
  });

  test('detects a modified local signature before upload', () async {
    final root = await Directory.systemTemp.createTemp('receipt-tamper-');
    addTearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });
    final store = ReceiptLocalArtifactStore(rootDirectory: root);
    final document = await store.persist(
      localUuid: 'stable-uuid',
      filename: 'firmado.pdf',
      pdfBytes: Uint8List.fromList(<int>[1, 2, 3]),
      signatures: {
        'responsable': Uint8List.fromList(<int>[4, 5, 6]),
      },
    );
    await File(
      document.signaturePaths['responsable']!,
    ).writeAsBytes(<int>[9, 9, 9], flush: true);

    expect(
      () => store.verifySignatures(document),
      throwsA(isA<ReceiptDocumentIntegrityException>()),
    );
  });
}
