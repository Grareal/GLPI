import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/app_database.dart';
import 'glpi_api_service.dart';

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

class GlpiOfflineRepository {
  GlpiOfflineRepository._();

  static final GlpiOfflineRepository instance = GlpiOfflineRepository._();

  static const String _legacyStorageKey = 'glpi_offline_actions';
  static const String _migrationKey = 'offline_drift_migration_v1';
  static const String _modeKey = 'glpi_is_offline_mode';

  final AppDatabase _database = AppDatabase.instance;
  final ValueNotifier<List<OfflineAction>> pendingActions = ValueNotifier([]);
  final ValueNotifier<bool> isOfflineMode = ValueNotifier(false);

  Future<void> init() async {
    final preferences = await SharedPreferences.getInstance();
    isOfflineMode.value = preferences.getBool(_modeKey) ?? false;
    await _migrateLegacyQueueOnce(preferences);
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

  Future<void> queueAction(
    OfflineActionType type,
    Map<String, dynamic> data, {
    String? idempotencyKey,
  }) async {
    final now = DateTime.now();
    final id = now.microsecondsSinceEpoch.toString();
    await _database.enqueueAction(
      id: id,
      idempotencyKey: idempotencyKey ?? '${type.name}:$id',
      actionType: type.index,
      payload: data,
      createdAt: now,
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
    await loadActions();
    final actions = List<OfflineAction>.from(pendingActions.value);
    if (actions.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No hay acciones pendientes por sincronizar.'),
          ),
        );
      }
      return;
    }

    final total = actions.length;
    var successCount = 0;
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sincronizando $total acciones con GLPI...')),
      );
    }

    // Process independent actions in parallel, dependent ones serially
    final batches = <List<OfflineAction>>[];
    for (final action in actions) {
      if (action.type == OfflineActionType.createResguardo) {
        // createResguardo is complex, process alone
        batches.add([action]);
      } else {
        // updateAssetOwner actions can be batched
        if (batches.isEmpty || batches.last.first.type == OfflineActionType.createResguardo) {
          batches.add([action]);
        } else {
          batches.last.add(action);
        }
      }
    }

    for (final batch in batches) {
      await Future.wait(batch.map((action) async {
        try {
          await _database.markActionRunning(action.id);
          await _execute(action);
          await _database.deleteAction(action.id);
          successCount++;
        } catch (error, stackTrace) {
          await _database.markActionFailed(action.id, error);
          debugPrint('Error sincronizando ${action.id}: $error\n$stackTrace');
        }
      }));
    }
    await loadActions();

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sincronización completada: $successCount de $total exitosas.',
          ),
          backgroundColor: successCount == total ? Colors.green : Colors.orange,
          duration: const Duration(seconds: 4),
        ),
      );
    }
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
