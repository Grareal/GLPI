import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class SavedSearch {
  const SavedSearch({
    required this.text,
    required this.filters,
    required this.timestamp,
  });

  factory SavedSearch.fromJson(Map<String, dynamic> json) => SavedSearch(
    text: json['text']?.toString() ?? '',
    filters: (json['filters'] as Map? ?? const {}).map(
      (key, value) => MapEntry(key.toString(), value.toString()),
    ),
    timestamp:
        DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
  );

  final String text;
  final Map<String, String> filters;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
    'text': text,
    'filters': filters,
    'timestamp': timestamp.toUtc().toIso8601String(),
  };
}

class SearchHistoryService {
  const SearchHistoryService();

  static const _key = 'global_search.history.v1';
  static const maxEntries = 20;

  Future<List<SavedSearch>> read() async {
    final prefs = await SharedPreferences.getInstance();
    final decoded = jsonDecode(prefs.getString(_key) ?? '[]');
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map((item) => SavedSearch.fromJson(Map<String, dynamic>.from(item)))
        .take(maxEntries)
        .toList(growable: false);
  }

  Future<void> add(String text, Map<String, String> filters) async {
    final normalized = text.trim();
    if (normalized.isEmpty) return;
    final current = await read();
    final next = [
      SavedSearch(
        text: normalized,
        filters: Map.unmodifiable(filters),
        timestamp: DateTime.now(),
      ),
      ...current.where(
        (item) =>
            item.text.toLowerCase() != normalized.toLowerCase() ||
            !_sameFilters(item.filters, filters),
      ),
    ].take(maxEntries).toList();
    await _save(next);
  }

  Future<void> remove(SavedSearch target) async {
    final current = await read();
    await _save(
      current.where((item) => item.timestamp != target.timestamp).toList(),
    );
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  Future<void> _save(List<SavedSearch> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(items.map((item) => item.toJson()).toList()),
    );
  }

  bool _sameFilters(Map<String, String> left, Map<String, String> right) {
    if (left.length != right.length) return false;
    return left.entries.every((entry) => right[entry.key] == entry.value);
  }
}
