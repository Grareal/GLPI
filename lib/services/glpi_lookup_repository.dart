import 'dart:async';

import '../database/app_database.dart';
import '../models/glpi_models.dart';
import 'glpi_api_service.dart';
import 'performance_metrics.dart';

typedef GlpiLookupFetcher =
    Future<List<Map<String, dynamic>>> Function(String itemType);
typedef GlpiLookupCreator =
    Future<int> Function(String itemType, Map<String, dynamic> input);

class GlpiLookupRepository {
  GlpiLookupRepository._({
    AppDatabase? database,
    GlpiLookupFetcher? fetcher,
    GlpiLookupCreator? creator,
    DateTime Function()? now,
    Duration cacheTtl = const Duration(hours: 24),
  }) : _database = database ?? AppDatabase.instance,
       _fetcher = fetcher ?? _fetchFromGlpi,
       _creator = creator ?? _createInGlpi,
       _now = now ?? DateTime.now,
       _cacheTtl = cacheTtl;

  static final GlpiLookupRepository instance = GlpiLookupRepository._();

  factory GlpiLookupRepository.forTesting({
    required AppDatabase database,
    required GlpiLookupFetcher fetcher,
    GlpiLookupCreator? creator,
    DateTime Function()? now,
    Duration cacheTtl = const Duration(hours: 24),
  }) => GlpiLookupRepository._(
    database: database,
    fetcher: fetcher,
    creator: creator,
    now: now,
    cacheTtl: cacheTtl,
  );

  final AppDatabase _database;
  final GlpiLookupFetcher _fetcher;
  final GlpiLookupCreator _creator;
  final DateTime Function() _now;
  final Duration _cacheTtl;

  final Map<String, List<GlpiLookupValue>?> _memoryCache = {};
  final Map<String, DateTime> _memoryLoadedAt = {};
  final Map<String, Completer<void>> _pendingRefreshes = {};

  Future<List<GlpiLookupValue>> fetchLocations({
    bool forceRefresh = false,
  }) async {
    return _getCachedOrFetch(
      'Location',
      _fetchLocations,
      forceRefresh: forceRefresh,
    );
  }

  Future<List<GlpiLookupValue>> fetchManufacturers({
    bool forceRefresh = false,
  }) async {
    return _getCachedOrFetch(
      'Manufacturer',
      _fetchManufacturers,
      forceRefresh: forceRefresh,
    );
  }

  Future<List<GlpiLookupValue>> fetchComputerModels({
    bool forceRefresh = false,
  }) async {
    return _getCachedOrFetch(
      'ComputerModel',
      _fetchComputerModels,
      forceRefresh: forceRefresh,
    );
  }

  Future<List<GlpiLookupValue>> fetchMonitorModels({
    bool forceRefresh = false,
  }) => _getCachedOrFetch(
    'MonitorModel',
    () => _fetchLookupValues('MonitorModel'),
    forceRefresh: forceRefresh,
  );

  Future<List<GlpiLookupValue>> fetchPrinterModels({
    bool forceRefresh = false,
  }) => _getCachedOrFetch(
    'PrinterModel',
    () => _fetchLookupValues('PrinterModel'),
    forceRefresh: forceRefresh,
  );

  Future<List<GlpiLookupValue>> fetchPeripheralModels({
    bool forceRefresh = false,
  }) => _getCachedOrFetch(
    'PeripheralModel',
    () => _fetchLookupValues('PeripheralModel'),
    forceRefresh: forceRefresh,
  );

  Future<List<GlpiLookupValue>> fetchPhoneModels({bool forceRefresh = false}) =>
      _getCachedOrFetch(
        'PhoneModel',
        () => _fetchLookupValues('PhoneModel'),
        forceRefresh: forceRefresh,
      );

  Future<List<GlpiLookupValue>> fetchNetworkEquipmentModels({
    bool forceRefresh = false,
  }) => _getCachedOrFetch(
    'NetworkEquipmentModel',
    () => _fetchLookupValues('NetworkEquipmentModel'),
    forceRefresh: forceRefresh,
  );

  Future<List<GlpiLookupValue>> fetchEntities({bool forceRefresh = false}) =>
      _getCachedOrFetch(
        'Entity',
        () => _fetchLookupValues('Entity'),
        forceRefresh: forceRefresh,
      );

  Future<List<GlpiLookupValue>> fetchStates({bool forceRefresh = false}) async {
    return _getCachedOrFetch('State', _fetchStates, forceRefresh: forceRefresh);
  }

  Future<List<GlpiLookupValue>> fetchUserTitles({
    bool forceRefresh = false,
  }) async {
    return _getCachedOrFetch(
      'UserTitle',
      _fetchUserTitles,
      forceRefresh: forceRefresh,
    );
  }

  Future<GlpiLookupValue> createLookupValue({
    required String itemType,
    required String name,
    Map<String, dynamic> extraInput = const <String, dynamic>{},
  }) async {
    final normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'El nombre es obligatorio.');
    }

    // A fresh read prevents creating a duplicate from a stale/offline catalog.
    // If GLPI denies this read, creation is intentionally not attempted.
    final current = await _getCachedOrFetchMeasured(
      itemType,
      () => _fetchLookupValues(itemType),
      forceRefresh: true,
    );
    final normalizedComparison = normalizedName.toLowerCase();
    for (final value in current) {
      if (value.name.trim().toLowerCase() == normalizedComparison) {
        return value;
      }
    }

    final id = await _creator(itemType, <String, dynamic>{
      'name': normalizedName,
      ...extraInput,
    });
    final created = GlpiLookupValue(id: id, name: normalizedName);
    final updated = <GlpiLookupValue>[...current, created]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _memoryCache[itemType] = updated;
    _memoryLoadedAt[itemType] = _now();
    await _database.upsertLookupCache(
      lookupType: itemType,
      items: <Map<String, dynamic>>[
        <String, dynamic>{'id': id, 'name': normalizedName, ...extraInput},
      ],
    );
    return created;
  }

  Future<List<GlpiLookupValue>> _getCachedOrFetch(
    String cacheKey,
    Future<List<GlpiLookupValue>> Function() fetchFn, {
    bool forceRefresh = false,
  }) {
    return PerformanceMetrics.instance.measure(
      'catalog.${cacheKey.toLowerCase()}',
      () => _getCachedOrFetchMeasured(
        cacheKey,
        fetchFn,
        forceRefresh: forceRefresh,
      ),
      endpoint: cacheKey,
    );
  }

  Future<List<GlpiLookupValue>> _getCachedOrFetchMeasured(
    String cacheKey,
    Future<List<GlpiLookupValue>> Function() fetchFn, {
    required bool forceRefresh,
  }) async {
    if (!forceRefresh && _memoryCache.containsKey(cacheKey)) {
      final cached = _memoryCache[cacheKey];
      if (cached != null) {
        final loadedAt = _memoryLoadedAt[cacheKey];
        final isFresh =
            loadedAt != null && _now().difference(loadedAt) < _cacheTtl;
        if (!isFresh) {
          unawaited(_refreshInBackground(cacheKey, fetchFn));
        }
        return cached;
      }
    }

    if (!forceRefresh) {
      final dbRows = await _database.readLookupCache(cacheKey);
      if (dbRows.isNotEmpty) {
        final values = dbRows.map(GlpiLookupValue.fromMap).toList()
          ..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
        _memoryCache[cacheKey] = values;
        final updatedAt = await _database.getLookupCacheAge(cacheKey);
        _memoryLoadedAt[cacheKey] =
            updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        if (updatedAt == null || _now().difference(updatedAt) >= _cacheTtl) {
          unawaited(_refreshInBackground(cacheKey, fetchFn));
        }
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
      _memoryLoadedAt[cacheKey] = _now();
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
      _memoryLoadedAt[cacheKey] = _now();
    } catch (_) {
    } finally {
      completer.complete();
      _pendingRefreshes.remove(cacheKey);
    }
  }

  Future<List<GlpiLookupValue>> _fetchLookupValues(String itemType) async {
    final items = await _fetcher(itemType);
    await _database.upsertLookupCache(lookupType: itemType, items: items);
    return items.map(GlpiLookupValue.fromMap).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  Future<List<GlpiLookupValue>> _fetchLocations() =>
      _fetchLookupValues('Location');
  Future<List<GlpiLookupValue>> _fetchManufacturers() =>
      _fetchLookupValues('Manufacturer');
  Future<List<GlpiLookupValue>> _fetchComputerModels() =>
      _fetchLookupValues('ComputerModel');
  Future<List<GlpiLookupValue>> _fetchStates() => _fetchLookupValues('State');
  Future<List<GlpiLookupValue>> _fetchUserTitles() =>
      _fetchLookupValues('UserTitle');

  Future<void> clearCache() async {
    _memoryCache.clear();
    _memoryLoadedAt.clear();
    _pendingRefreshes.clear();
  }

  static Future<List<Map<String, dynamic>>> _fetchFromGlpi(String itemType) =>
      GlpiApiService.instance.listItems(
        itemType,
        start: 0,
        end: 300,
        expandDropdowns: false,
      );

  static Future<int> _createInGlpi(
    String itemType,
    Map<String, dynamic> input,
  ) => GlpiApiService.instance.createItem(itemType, input);
}
