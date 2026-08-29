import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import 'drift_receipt_sync_store.dart';
import 'glpi_api_service.dart';
import 'glpi_receipt_sync_gateway.dart';
import 'performance_metrics.dart';
import 'receipt_sync_engine.dart';
import 'receipt_sync_models.dart';

enum OfflineActionType { createResguardo, updateAssetOwner, syncInventory }

class OfflineAction {
  const OfflineAction({
    required this.id,
    required this.idempotencyKey,
    required this.type,
    required this.data,
    required this.timestamp,
    this.attempts = 0,
    this.lastError,
  });

  final String id;
  final String idempotencyKey;
  final OfflineActionType type;
  final Map<String, dynamic> data;
  final DateTime timestamp;
  final int attempts;
  final String? lastError;
}

class SyncBatchResult {
  const SyncBatchResult({required this.total, required this.succeeded});

  final int total;
  final int succeeded;
}

class GlpiOfflineRepository {
  GlpiOfflineRepository._() {
    _receiptStore = DriftReceiptSyncStore(database: _database);
    _receiptSyncEngine = ReceiptSyncEngine(
      store: _receiptStore,
      gateway: GlpiReceiptSyncGateway(),
    );
  }

  static final GlpiOfflineRepository instance = GlpiOfflineRepository._();

  static const String _legacyStorageKey = 'glpi_offline_actions';
  static const String _migrationKey = 'offline_drift_migration_v1';
  static const String _modeKey = 'glpi_is_offline_mode';

  final AppDatabase _database = AppDatabase.instance;
  late final DriftReceiptSyncStore _receiptStore;
  late final ReceiptSyncEngine _receiptSyncEngine;
  final ValueNotifier<List<OfflineAction>> pendingActions = ValueNotifier([]);
  final ValueNotifier<bool> isOfflineMode = ValueNotifier(false);
  Future<SyncBatchResult>? _syncInFlight;

  Future<void> init() async {
    final preferences = await SharedPreferences.getInstance();
    isOfflineMode.value = preferences.getBool(_modeKey) ?? false;
    await _migrateLegacyQueueOnce(preferences);
    await _database.recoverInterruptedActions();
    await loadActions();
  }

  Future<void> toggleOfflineMode(bool enabled) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_modeKey, enabled);
    isOfflineMode.value = enabled;
  }

  Future<void> loadActions() async {
    final rows = await _database.readPendingActions();
    pendingActions.value = rows.map((row) {
      final decoded = jsonDecode(row.payloadJson);
      return OfflineAction(
        id: row.id,
        idempotencyKey: row.idempotencyKey,
        type: OfflineActionType.values[row.actionType],
        data: decoded is Map<String, dynamic>
            ? decoded
            : Map<String, dynamic>.from(decoded as Map),
        timestamp: row.createdAt,
        attempts: row.attempts,
        lastError: row.lastError,
      );
    }).toList();
  }

  Future<String> queueAction(
    OfflineActionType type,
    Map<String, dynamic> data, {
    String? idempotencyKey,
  }) async {
    final now = DateTime.now();
    final id = const Uuid().v4();
    await _database.enqueueAction(
      id: id,
      idempotencyKey: idempotencyKey ?? '${type.name}:$id',
      actionType: type.index,
      payload: data,
      createdAt: now,
    );
    await loadActions();
    return id;
  }

  Future<String> queueReceiptJob(ReceiptSyncJob job) async {
    if (job.localUuid.isEmpty) {
      throw ArgumentError.value(job.localUuid, 'localUuid', 'UUID requerido');
    }
    await _database.enqueueAction(
      id: job.localUuid,
      idempotencyKey: 'receipt:${job.localUuid}',
      actionType: OfflineActionType.createResguardo.index,
      payload: job.toJson(),
      createdAt: job.createdAt,
    );
    await _receiptStore.save(job);
    await loadActions();
    return job.localUuid;
  }

  Future<ReceiptSyncJob> syncReceiptJob(
    String localUuid, {
    bool manualRetry = false,
  }) async {
    final result = await PerformanceMetrics.instance.withCorrelation(
      localUuid,
      () => PerformanceMetrics.instance.measure(
        'offline.sync.receipt',
        () => _receiptSyncEngine.run(localUuid, ignoreBackoff: manualRetry),
        endpoint: 'sqlite/offline_queue',
      ),
    );
    if (result.stage == ReceiptSyncStage.completed &&
        result.remoteTicketId != null) {
      await _cacheCompletedReceipt(result);
    }
    await loadActions();
    return result;
  }

  Future<ReceiptSyncJob?> loadReceiptJob(String localUuid) {
    return _receiptStore.load(localUuid);
  }

  Future<ReceiptSyncJob> resolveReceiptReferences({
    required String localUuid,
    required int requesterUserId,
    required Map<String, ({String itemType, int id})> assetMatches,
  }) async {
    final current = await _receiptStore.load(localUuid);
    if (current == null) {
      throw StateError('No existe el resguardo local solicitado.');
    }
    if (requesterUserId <= 0) {
      throw ArgumentError.value(
        requesterUserId,
        'requesterUserId',
        'Se requiere un usuario GLPI confirmado.',
      );
    }
    final resolvedAssets = current.assets
        .map((asset) {
          if (!asset.pendingValidation && asset.id > 0) return asset;
          final match = assetMatches[asset.key];
          if (match == null || match.id <= 0) {
            throw StateError('Falta resolver el activo ${asset.name}.');
          }
          return asset.reconciled(itemType: match.itemType, id: match.id);
        })
        .toList(growable: false);
    final ticketInput = Map<String, dynamic>.from(current.ticketInput)
      ..['users_id_recipient'] = requesterUserId;
    final resolved = current.copyWith(
      requesterUserId: requesterUserId,
      assets: resolvedAssets,
      ticketInput: ticketInput,
      clearManualUser: true,
      stage: ReceiptSyncStage.pending,
      clearLastError: true,
      clearNextRetryAt: true,
      updatedAt: DateTime.now(),
    );
    await _receiptStore.save(resolved);
    await loadActions();
    return resolved;
  }

  Future<void> _cacheCompletedReceipt(ReceiptSyncJob job) {
    return _database.upsertReceiptCache({
      'id': job.localUuid,
      'ticketId': job.remoteTicketId,
      'code': job.code,
      'requester': job.requesterName,
      'requesterId': job.requesterUserId,
      'description': job.ticketInput['content']?.toString() ?? '',
      'assetLinks': job.assets
          .map(
            (asset) => {
              'linkId': 0,
              'assetId': asset.id,
              'itemType': asset.itemType,
              'typeLabel': asset.itemType,
              'name': asset.name,
              'serial': '',
              'inventoryNumber': '',
            },
          )
          .toList(growable: false),
      'ticketStatus': job.ticketInput['status'] ?? 1,
      'createdAt': job.fieldTimestamp.toIso8601String(),
    });
  }

  Future<void> markReceiptEmailSent(String localUuid) async {
    final job = await _receiptStore.load(localUuid);
    if (job == null) return;
    await _receiptStore.save(
      job.copyWith(emailSent: true, updatedAt: DateTime.now()),
    );
    await loadActions();
  }

  Future<void> clearActions() async {
    await _database.clearActions();
    await loadActions();
  }

  Future<void> removeAction(String id) async {
    await _database.deleteAction(id);
    await loadActions();
  }

  Future<void> syncPendingActions(BuildContext context) async {
    final result = await syncPendingActionsSilently();
    if (!context.mounted) return;
    if (result.total == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay acciones pendientes por sincronizar.'),
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Sincronización completada: ${result.succeeded} de ${result.total} exitosas.',
        ),
        backgroundColor: result.succeeded == result.total
            ? Colors.green
            : Colors.orange,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<SyncBatchResult> syncPendingActionsSilently() {
    final running = _syncInFlight;
    if (running != null) return running;
    final future = _syncPendingActionsInternal();
    _syncInFlight = future;
    return future.whenComplete(() => _syncInFlight = null);
  }

  Future<SyncBatchResult> _syncPendingActionsInternal() async {
    return PerformanceMetrics.instance.measure(
      'offline.sync.batch',
      _syncPendingActionsMeasured,
      endpoint: 'sqlite/offline_queue',
    );
  }

  Future<SyncBatchResult> _syncPendingActionsMeasured() async {
    await loadActions();
    final actions = List<OfflineAction>.from(pendingActions.value);
    if (actions.isEmpty) {
      return const SyncBatchResult(total: 0, succeeded: 0);
    }

    final total = actions.length;
    var successCount = 0;

    // Process independent actions in parallel, dependent ones serially
    final batches = <List<OfflineAction>>[];
    for (final action in actions) {
      if (action.type == OfflineActionType.createResguardo) {
        // createResguardo is complex, process alone
        batches.add([action]);
      } else {
        // updateAssetOwner actions can be batched
        if (batches.isEmpty ||
            batches.last.first.type == OfflineActionType.createResguardo) {
          batches.add([action]);
        } else {
          batches.last.add(action);
        }
      }
    }

    for (final batch in batches) {
      await Future.wait(
        batch.map((action) async {
          try {
            if (action.type == OfflineActionType.createResguardo &&
                action.data['localUuid'] != null) {
              final result = await syncReceiptJob(action.id);
              if (result.stage == ReceiptSyncStage.completed) {
                successCount++;
              }
              return;
            }
            await _database.markActionRunning(action.id);
            await _execute(action);
            await _database.deleteAction(action.id);
            successCount++;
          } catch (error, stackTrace) {
            await _database.markActionFailed(action.id, error);
            debugPrint('Error sincronizando ${action.id}: $error\n$stackTrace');
          }
        }),
      );
    }
    await loadActions();
    return SyncBatchResult(total: total, succeeded: successCount);
  }

  Future<void> _execute(OfflineAction action) async {
    switch (action.type) {
      case OfflineActionType.createResguardo:
        final data = action.data;
        final assets = (data['assets'] as List).whereType<Map>().toList();
        final ticketId = await GlpiApiService.instance.createItem('Ticket', {
          'name': data['name'],
          'content': data['content'],
          'status': data['status'],
          'urgency': data['urgency'],
          'impact': data['impact'],
          'priority': data['priority'],
          'type': data['type'],
          'users_id_recipient': data['users_id_recipient'],
        });
        for (final asset in assets) {
          await GlpiApiService.instance.createItem('Item_Ticket', {
            'tickets_id': ticketId,
            'itemtype': asset['itemtype'],
            'items_id': asset['id'],
          });
          await GlpiApiService.instance.updateItem(
            asset['itemtype'].toString(),
            int.parse(asset['id'].toString()),
            {'users_id': data['users_id_recipient']},
          );
        }
        return;
      case OfflineActionType.updateAssetOwner:
        await GlpiApiService.instance.updateItem(
          action.data['itemtype'].toString(),
          int.parse(action.data['id'].toString()),
          {'users_id': action.data['users_id']},
        );
        return;
      case OfflineActionType.syncInventory:
        // Se reserva para una política de sincronización disparada por el BFF.
        return;
    }
  }

  Future<void> _migrateLegacyQueueOnce(SharedPreferences preferences) async {
    if (preferences.getBool(_migrationKey) == true) return;
    final legacyJson = preferences.getString(_legacyStorageKey);
    if (legacyJson != null && legacyJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(legacyJson);
        if (decoded is List) {
          for (final raw in decoded.whereType<Map>()) {
            final map = Map<String, dynamic>.from(raw);
            final id =
                map['id']?.toString() ??
                DateTime.now().microsecondsSinceEpoch.toString();
            final timestamp =
                DateTime.tryParse(map['timestamp']?.toString() ?? '') ??
                DateTime.now();
            await _database.enqueueAction(
              id: id,
              idempotencyKey: 'legacy:$id',
              actionType: int.tryParse(map['type']?.toString() ?? '') ?? 0,
              payload: Map<String, dynamic>.from(
                map['data'] as Map? ?? const {},
              ),
              createdAt: timestamp,
            );
          }
        }
      } catch (error) {
        debugPrint('No se pudo migrar la cola offline anterior: $error');
      }
    }
    await preferences.setBool(_migrationKey, true);
    await preferences.remove(_legacyStorageKey);
  }
}
