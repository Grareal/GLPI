import 'dart:typed_data';

import 'package:crypto/crypto.dart';

typedef ReceiptDocumentDownloader = Future<Uint8List> Function(int documentId);

class ReceiptDocumentIntegrityException implements Exception {
  const ReceiptDocumentIntegrityException(this.message);

  final String message;

  @override
  String toString() => message;
}

class VerifiedReceiptDocument {
  const VerifiedReceiptDocument({
    required this.bytes,
    required this.sha256,
    required this.integrityWasVerified,
  });

  final Uint8List bytes;
  final String sha256;
  final bool integrityWasVerified;
}

class ReceiptDocumentIntegrityService {
  const ReceiptDocumentIntegrityService({required this.download});

  final ReceiptDocumentDownloader download;

  Future<VerifiedReceiptDocument> downloadVerified({
    required int documentId,
    String? expectedSha256,
  }) async {
    final bytes = await download(documentId);
    final actual = sha256Hex(bytes);
    final expected = normalizeSha256(expectedSha256);
    if (expected != null && actual != expected) {
      throw ReceiptDocumentIntegrityException(
        'El PDF almacenado no coincide con su SHA-256. '
        'Se bloqueo el reenvio para evitar distribuir un documento alterado.',
      );
    }
    return VerifiedReceiptDocument(
      bytes: bytes,
      sha256: actual,
      integrityWasVerified: expected != null,
    );
  }

  static String sha256Hex(List<int> bytes) => sha256.convert(bytes).toString();

  static String? normalizeSha256(String? value) {
    final normalized = value?.trim().toLowerCase();
    if (normalized == null || !RegExp(r'^[a-f0-9]{64}$').hasMatch(normalized)) {
      return null;
    }
    return normalized;
  }

  static String? findSha256(Iterable<Object?> values) {
    final expression = RegExp(r'\b[a-fA-F0-9]{64}\b');
    for (final value in values) {
      final match = expression.firstMatch(value?.toString() ?? '');
      if (match != null) return match.group(0)!.toLowerCase();
    }
    return null;
  }
}
