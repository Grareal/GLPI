import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'glpi_api_service.dart';

enum OfflineActionType {
  createResguardo,
  updateAssetOwner,
  syncInventory
}

class OfflineAction {
  final String id;
  final OfflineActionType type;
  final Map<String, dynamic> data;
  final DateTime timestamp;

  OfflineAction({
    required this.id,
    required this.type,
    required this.data,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.index,
      'data': data,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory OfflineAction.fromMap(Map<String, dynamic> map) {
    return OfflineAction(
      id: map['id'],
      type: OfflineActionType.values[map['type']],
      data: map['data'],
      timestamp: DateTime.parse(map['timestamp']),
    );
  }
}

class GlpiOfflineRepository {
  GlpiOfflineRepository._();
  static final GlpiOfflineRepository instance = GlpiOfflineRepository._();

  static const String _storageKey = 'glpi_offline_actions';
  static const String _modeKey = 'glpi_is_offline_mode';

  final ValueNotifier<List<OfflineAction>> pendingActions = ValueNotifier([]);
  final ValueNotifier<bool> isOfflineMode = ValueNotifier(false);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    isOfflineMode.value = prefs.getBool(_modeKey) ?? false;
    await loadActions();
  }

  Future<void> toggleOfflineMode(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_modeKey, enabled);
    isOfflineMode.value = enabled;
  }

  Future<void> loadActions() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_storageKey);
    if (jsonString != null) {
      final List<dynamic> decoded = jsonDecode(jsonString);
      pendingActions.value = decoded.map((m) => OfflineAction.fromMap(m)).toList();
    }
  }

  Future<void> queueAction(OfflineActionType type, Map<String, dynamic> data) async {
    final action = OfflineAction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: type,
      data: data,
      timestamp: DateTime.now(),
    );

    pendingActions.value = [...pendingActions.value, action];
    await _saveActions();
  }

  Future<void> _saveActions() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(pendingActions.value.map((a) => a.toMap()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  Future<void> clearActions() async {
    pendingActions.value = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }

  Future<void> removeAction(String id) async {
    pendingActions.value = pendingActions.value.where((a) => a.id != id).toList();
    await _saveActions();
  }

  Future<void> syncPendingActions(BuildContext context) async {
    if (pendingActions.value.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay acciones pendientes por sincronizar.')),
      );
      return;
    }

    final total = pendingActions.value.length;
    int successCount = 0;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Sincronizando $total acciones con GLPI...')),
    );

    // Copia de la lista para iterar de forma segura
    final actions = List<OfflineAction>.from(pendingActions.value);

    for (var action in actions) {
      try {
        if (action.type == OfflineActionType.createResguardo) {
          final data = action.data;
          final assets = (data['assets'] as List);
          
          // 1. Crear el Ticket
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

          // 2. Vincular activos y actualizar dueño en GLPI
          for (var asset in assets) {
            await GlpiApiService.instance.createItem('Item_Ticket', {
              'tickets_id': ticketId,
              'itemtype': asset['itemtype'],
              'items_id': asset['id'],
            });
            
            await GlpiApiService.instance.updateItem(asset['itemtype'], asset['id'], {
              'users_id': data['users_id_recipient'],
            });
          }
        }
        
        // Si todo salio bien para esta accion, la quitamos de la cola
        await removeAction(action.id);
        successCount++;
      } catch (e) {
        debugPrint('Error sincronizando accion ${action.id}: $e');
        // Si una falla, paramos o seguimos? Seguimos con las demas.
      }
    }

    if (mountedContext(context)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sincronizacion completada: $successCount de $total exitosas.'),
          backgroundColor: successCount == total ? Colors.green : Colors.orange,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  bool mountedContext(BuildContext context) {
    try {
      return (context as Element).debugIsActive;
    } catch (_) {
      return true; 
    }
  }
}
