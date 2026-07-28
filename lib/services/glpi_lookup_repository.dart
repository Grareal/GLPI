import 'dart:async';

import '../database/app_database.dart';
import '../models/glpi_models.dart';
import 'glpi_api_service.dart';

class GlpiLookupRepository {
  GlpiLookupRepository._();

  static final GlpiLookupRepository instance = GlpiLookupRepository._();

  final AppDatabase _database = AppDatabase.instance;

  final Map<String, List<GlpiLookupValue>?> _memoryCache = {};
  final Map<String, Completer<void>> _pendingRefreshes = {};

  Future<List<GlpiLookupValue>> fetchLocations({bool forceRefresh = false}) async {
    return _getCachedOrFetch('Location', _fetchLocations, forceRefresh: forceRefresh);
  }

  Future<List<GlpiLookupValue>> fetchManufacturers({bool forceRefresh = false}) async {
    return _getCachedOrFetch('Manufacturer', _fetchManufacturers, forceRefresh: forceRefresh);
  }

  Future<List<GlpiLookupValue>> fetchComputerModels({bool forceRefresh = false}) async {
    return _getCachedOrFetch('ComputerModel', _fetchComputerModels, forceRefresh: forceRefresh);
  }

  Future<List<GlpiLookupValue>> fetchStates({bool forceRefresh = false}) async {
    return _getCachedOrFetch('State', _fetchStates, forceRefresh: forceRefresh);
  }

  Future<List<GlpiLookupValue>> fetchUserTitles({bool forceRefresh = false}) async {
    return _getCachedOrFetch('UserTitle', _fetchUserTitles, forceRefresh: forceRefresh);
  }

  Future<List<GlpiLookupValue>> _getCachedOrFetch(
    String cacheKey,
    Future<List<GlpiLookupValue>> Function() fetchFn, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _memoryCache.containsKey(cacheKey)) {
      final cached = _memoryCache[cacheKey];
      if (cached != null) return cached;
    }

    if (!forceRefresh) {
      final dbRows = await _database.readLookupCache(cacheKey);
      if (dbRows.isNotEmpty) {
        final values = dbRows.map(GlpiLookupValue.fromMap).toList()
          ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        _memoryCache[cacheKey] = values;
        unawaited(_refreshInBackground(cacheKey, fetchFn));
        return values;
      }
    }

    if (_pendingRefreshes.containsKey(cacheKey)) {
      return _pendingRefreshes[cacheKey]!.future.then((_) {
        return _memoryCache[cacheKey] ?? [];
      });
    }

    return _refreshNow(cacheKey, fetchFn);
  }

  Future<List<GlpiLookupValue>> _refreshNow(
    String cacheKey,
    Future<List<GlpiLookupValue>> Function() fetchFn,
  ) async {
    final completer = Completer<void>();
    _pendingRefreshes[cacheKey] = completer;
    try {
      final values = await fetchFn();
      _memoryCache[cacheKey] = values;
      completer.complete();
      return values;
    } catch (e) {
      completer.complete();
      rethrow;
    } finally {
      _pendingRefreshes.remove(cacheKey);
    }
  }

  Future<void> _refreshInBackground(
    String cacheKey,
    Future<List<GlpiLookupValue>> Function() fetchFn,
  ) async {
    if (_pendingRefreshes.containsKey(cacheKey)) return;
    final completer = Completer<void>();
    _pendingRefreshes[cacheKey] = completer;
    try {
      final values = await fetchFn();
      _memoryCache[cacheKey] = values;
    } catch (_) {
    } finally {
      completer.complete();
      _pendingRefreshes.remove(cacheKey);
    }
  }

  Future<List<GlpiLookupValue>> _fetchLookupValues(String itemType) async {
    final items = await GlpiApiService.instance.listItems(
      itemType,
      start: 0,
      end: 300,
      expandDropdowns: false,
    );
    await _database.upsertLookupCache(lookupType: itemType, items: items);
    return items.map(GlpiLookupValue.fromMap).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  Future<List<GlpiLookupValue>> _fetchLocations() => _fetchLookupValues('Location');
  Future<List<GlpiLookupValue>> _fetchManufacturers() => _fetchLookupValues('Manufacturer');
  Future<List<GlpiLookupValue>> _fetchComputerModels() => _fetchLookupValues('ComputerModel');
  Future<List<GlpiLookupValue>> _fetchStates() => _fetchLookupValues('State');
  Future<List<GlpiLookupValue>> _fetchUserTitles() => _fetchLookupValues('UserTitle');

  Future<void> clearCache() async {
    _memoryCache.clear();
    _pendingRefreshes.clear();
  }
}