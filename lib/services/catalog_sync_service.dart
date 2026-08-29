import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'glpi_lookup_repository.dart';

class CatalogSyncProgress {
  const CatalogSyncProgress({
    required this.completed,
    required this.total,
    required this.running,
    this.lastSuccessfulSync,
    this.errors = const {},
  });

  final int completed;
  final int total;
  final bool running;
  final DateTime? lastSuccessfulSync;
  final Map<String, String> errors;
}

class CatalogSyncService {
  CatalogSyncService({GlpiLookupRepository? repository})
    : _repository = repository ?? GlpiLookupRepository.instance;

  static final CatalogSyncService instance = CatalogSyncService();
  static const _lastSyncKey = 'catalogs.last_successful_sync';

  final GlpiLookupRepository _repository;
  final ValueNotifier<CatalogSyncProgress> progress = ValueNotifier(
    const CatalogSyncProgress(completed: 0, total: 10, running: false),
  );
  Future<CatalogSyncProgress>? _inFlight;

  Future<void> loadState() async {
    final prefs = await SharedPreferences.getInstance();
    progress.value = CatalogSyncProgress(
      completed: 0,
      total: 10,
      running: false,
      lastSuccessfulSync: DateTime.tryParse(
        prefs.getString(_lastSyncKey) ?? '',
      ),
    );
  }

  Future<CatalogSyncProgress> syncAll() {
    final running = _inFlight;
    if (running != null) return running;
    final future = _run();
    _inFlight = future;
    return future.whenComplete(() => _inFlight = null);
  }

  Future<CatalogSyncProgress> _run() async {
    final tasks = <String, Future<void> Function()>{
      'Ubicaciones': () async {
        await _repository.fetchLocations(forceRefresh: true);
      },
      'Entidades': () async {
        await _repository.fetchEntities(forceRefresh: true);
      },
      'Estados': () async {
        await _repository.fetchStates(forceRefresh: true);
      },
      'Fabricantes': () async {
        await _repository.fetchManufacturers(forceRefresh: true);
      },
      'Modelos de computadora': () async {
        await _repository.fetchComputerModels(forceRefresh: true);
      },
      'Modelos de monitor': () async {
        await _repository.fetchMonitorModels(forceRefresh: true);
      },
      'Modelos de impresora': () async {
        await _repository.fetchPrinterModels(forceRefresh: true);
      },
      'Modelos de periférico': () async {
        await _repository.fetchPeripheralModels(forceRefresh: true);
      },
      'Modelos de teléfono': () async {
        await _repository.fetchPhoneModels(forceRefresh: true);
      },
      'Modelos de red': () async {
        await _repository.fetchNetworkEquipmentModels(forceRefresh: true);
      },
    };
    var completed = 0;
    final errors = <String, String>{};
    progress.value = CatalogSyncProgress(
      completed: 0,
      total: tasks.length,
      running: true,
      lastSuccessfulSync: progress.value.lastSuccessfulSync,
    );

    final entries = tasks.entries.toList();
    for (var offset = 0; offset < entries.length; offset += 3) {
      await Future.wait(
        entries.skip(offset).take(3).map((entry) async {
          try {
            await entry.value();
          } catch (error) {
            errors[entry.key] = _safe(error);
          } finally {
            completed++;
            progress.value = CatalogSyncProgress(
              completed: completed,
              total: tasks.length,
              running: true,
              lastSuccessfulSync: progress.value.lastSuccessfulSync,
              errors: Map.unmodifiable(errors),
            );
          }
        }),
      );
    }

    DateTime? lastSync = progress.value.lastSuccessfulSync;
    if (errors.isEmpty) {
      lastSync = DateTime.now();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastSyncKey, lastSync.toIso8601String());
    }
    final result = CatalogSyncProgress(
      completed: completed,
      total: tasks.length,
      running: false,
      lastSuccessfulSync: lastSync,
      errors: Map.unmodifiable(errors),
    );
    progress.value = result;
    return result;
  }

  String _safe(Object error) {
    final text = error.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    return text.length <= 120 ? text : '${text.substring(0, 120)}…';
  }
}
