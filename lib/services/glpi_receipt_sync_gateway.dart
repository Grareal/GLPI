import 'dart:io';

import 'glpi_api_service.dart';
import 'receipt_document_integrity_service.dart';
import 'receipt_local_artifact_store.dart';
import 'receipt_sync_engine.dart';
import 'receipt_sync_models.dart';

class GlpiReceiptSyncGateway implements ReceiptSyncGateway {
  GlpiReceiptSyncGateway({GlpiApiService? api})
    : _api = api ?? GlpiApiService.instance;

  final GlpiApiService _api;

  @override
  Future<void> validateAsset(
    ReceiptSyncAsset asset, {
    required int requesterUserId,
  }) async {
    await _guard(() async {
      final remote = await _api.getItem(
        asset.itemType,
        asset.id,
        expandDropdowns: false,
      );
      final ownerId = _intValue(remote['users_id']);
      if (ownerId != null && ownerId != 0 && ownerId != requesterUserId) {
        throw ReceiptSyncException.permanent(
          'El activo ${asset.key} ya esta asignado al usuario GLPI $ownerId.',
          statusCode: 409,
        );
      }
    });
  }

  @override
  Future<int?> findTicketByLocalUuid(String localUuid) {
    return _guard(() async {
      final results = await _api.searchItemsByCriteria(
        'Ticket',
        fieldId: 1,
        value: localUuid,
      );
      for (final item in results) {
        if (!item.values.any((value) => value.toString().contains(localUuid))) {
          continue;
        }
        final id = _intValue(item['id'] ?? item['2']);
        if (id != null && id > 0) return id;
      }
      return null;
    });
  }

  @override
  Future<int> createTicket(ReceiptSyncJob job) {
    return _guard(() {
      final input = Map<String, dynamic>.from(job.ticketInput);
      // `users_id_recipient` is the GLPI author/recipient field and does not
      // create the Ticket_User requester relation used by user histories.
      // The special requester input is handled by Ticket::post_addItem and
      // preserves the native GLPI relation and audit trail.
      input.remove('users_id_recipient');
      input['_users_id_requester'] = job.requesterUserId;
      final originalName = input['name']?.toString() ?? job.code;
      final originalContent = input['content']?.toString() ?? '';
      input['name'] = '$originalName | APP_UUID ${job.localUuid}';
      input['content'] = [
        originalContent,
        'UUID local: ${job.localUuid}',
        'Fecha real de captura: ${job.fieldTimestamp.toUtc().toIso8601String()}',
        if (job.document != null) 'PDF SHA-256: ${job.document!.sha256}',
      ].where((line) => line.isNotEmpty).join('\n');
      return _api.createItem('Ticket', input);
    });
  }

  @override
  Future<void> ensureAssetLinked({
    required int ticketId,
    required ReceiptSyncAsset asset,
    bool verifyExisting = true,
  }) async {
    await _guard(() async {
      if (verifyExisting) {
        final links = await _api.getChildItems(
          itemType: 'Ticket',
          id: ticketId,
          relation: 'Item_Ticket',
          expandDropdowns: false,
        );
        final exists = links.any(
          (link) =>
              link['itemtype']?.toString() == asset.itemType &&
              _intValue(link['items_id']) == asset.id,
        );
        if (exists) return;
      }
      await _api.createItem('Item_Ticket', {
        'tickets_id': ticketId,
        'itemtype': asset.itemType,
        'items_id': asset.id,
      });
    });
  }

  @override
  Future<void> ensureAssetAssigned({
    required ReceiptSyncAsset asset,
    required int requesterUserId,
  }) async {
    await _guard(() async {
      final current = await _api.getItem(
        asset.itemType,
        asset.id,
        expandDropdowns: false,
      );
      final ownerId = _intValue(current['users_id']) ?? 0;
      if (ownerId == requesterUserId) return;
      if (ownerId != 0) {
        throw ReceiptSyncException.permanent(
          'No se asigno ${asset.key}: ahora pertenece al usuario GLPI $ownerId.',
          statusCode: 409,
        );
      }
      await _api.updateItem(asset.itemType, asset.id, {
        'users_id': requesterUserId,
      });
    });
  }

  @override
  Future<void> compensateAssetAssignment({
    required ReceiptSyncAsset asset,
    required int requesterUserId,
  }) async {
    await _guard(() async {
      final current = await _api.getItem(
        asset.itemType,
        asset.id,
        expandDropdowns: false,
      );
      final currentOwnerId = _intValue(current['users_id']) ?? 0;
      final originalOwnerId = asset.originalOwnerId ?? 0;
      if (currentOwnerId == originalOwnerId) return;
      if (currentOwnerId != requesterUserId) {
        throw ReceiptSyncException.permanent(
          'No se revierte ${asset.key}: su propietario cambio a $currentOwnerId.',
          statusCode: 409,
        );
      }
      await _api.updateItem(asset.itemType, asset.id, {
        'users_id': originalOwnerId,
      });
    });
  }

  @override
  Future<void> markTicketSyncFailed({
    required int ticketId,
    required String reason,
  }) async {
    await _guard(() async {
      final ticket = await _api.getItem('Ticket', ticketId);
      final content = ticket['content']?.toString() ?? '';
      if (content.contains('[SYNC_FAILED]')) return;
      await _api.updateItem('Ticket', ticketId, {
        'content': [
          content,
          '[SYNC_FAILED]',
          'Motivo tecnico: $reason',
          'Requiere revision manual; no eliminar este Ticket.',
        ].join('\n'),
      });
    });
  }

  @override
  Future<int?> findDocument({
    required String localUuid,
    required String sha256,
  }) {
    return _guard(() async {
      final results = await _api.searchItemsByCriteria(
        'Document',
        fieldId: 1,
        value: localUuid,
      );
      for (final item in results) {
        final matches = item.values.any((value) {
          final text = value.toString();
          return text.contains(localUuid) || text.contains(sha256);
        });
        if (!matches) continue;
        final id = _intValue(item['id'] ?? item['2']);
        if (id != null && id > 0) return id;
      }
      return null;
    });
  }

  @override
  Future<int> uploadDocument({
    required ReceiptSyncJob job,
    required ReceiptSyncDocument document,
  }) {
    return _guard(() async {
      final artifacts = const ReceiptLocalArtifactStore();
      final bytes = await artifacts.readPdf(document);
      await artifacts.verifySignatures(document);
      return _api.createDocument(
        filename: document.filename,
        bytes: bytes,
        name: '${job.code} | APP_UUID ${job.localUuid}',
        comment:
            'APP_UUID=${job.localUuid}; SHA256=${document.sha256}; FIELD_TIME=${job.fieldTimestamp.toUtc().toIso8601String()}',
      );
    });
  }

  @override
  Future<void> ensureDocumentLinked({
    required int documentId,
    required String itemType,
    required int itemId,
    bool verifyExisting = true,
  }) async {
    await _guard(() async {
      if (verifyExisting) {
        final links = await _api.getChildItems(
          // In GLPI 11, User/{id}/Document_Item can return an empty collection
          // even when the relation exists. The Document side is canonical.
          itemType: 'Document',
          id: documentId,
          relation: 'Document_Item',
          expandDropdowns: false,
        );
        final exists = links.any(
          (link) =>
              _intValue(link['documents_id']) == documentId &&
              link['itemtype']?.toString() == itemType &&
              _intValue(link['items_id']) == itemId,
        );
        if (exists) return;
      }
      await _api.createItem('Document_Item', {
        'documents_id': documentId,
        'items_id': itemId,
        'itemtype': itemType,
      });
    });
  }

  @override
  Future<void> sendEmail(ReceiptSyncJob job) {
    throw const ReceiptSyncException.permanent(
      'El envio idempotente requiere un outbox BFF. El resguardo queda listo para correo.',
    );
  }

  Future<T> _guard<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on ReceiptSyncException {
      rethrow;
    } on GlpiApiException catch (error) {
      throw ReceiptSyncErrorPolicy.classify(error);
    } on FileSystemException catch (error) {
      throw ReceiptSyncException.permanent(error.message);
    } on ReceiptDocumentIntegrityException catch (error) {
      throw ReceiptSyncException.permanent(error.message);
    }
  }

  int? _intValue(Object? value) => int.tryParse(value?.toString() ?? '');
}

class ReceiptSyncErrorPolicy {
  const ReceiptSyncErrorPolicy._();

  static ReceiptSyncException classify(GlpiApiException error) {
    final status = error.statusCode;
    final retryable =
        status == null ||
        status == 401 ||
        status == 408 ||
        status == 429 ||
        status >= 500;
    return retryable
        ? ReceiptSyncException.retryable(error.message, statusCode: status)
        : ReceiptSyncException.permanent(error.message, statusCode: status);
  }
}
