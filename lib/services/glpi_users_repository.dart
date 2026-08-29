import '../models/glpi_models.dart';
import 'glpi_api_service.dart';
import 'performance_metrics.dart';

class GlpiUsersPage {
  const GlpiUsersPage({
    required this.items,
    required this.hasMore,
    this.totalCount,
  });

  final List<GlpiUserRecord> items;
  final bool hasMore;
  final int? totalCount;
}

class GlpiUsersRepository {
  GlpiUsersRepository._();

  static final GlpiUsersRepository instance = GlpiUsersRepository._();

  List<GlpiUserRecord>? _memoryCache;
  final Map<String, Future<GlpiUsersPage>> _pagesInFlight = {};

  Future<GlpiUsersPage> fetchPage({
    String query = '',
    int offset = 0,
    int limit = 20,
  }) {
    final normalizedQuery = query.trim();
    final safeLimit = limit.clamp(1, 50);
    final safeOffset = offset < 0 ? 0 : offset;
    final key = '$normalizedQuery|$safeOffset|$safeLimit';
    final running = _pagesInFlight[key];
    if (running != null) return running;
    final future = PerformanceMetrics.instance.measure(
      normalizedQuery.isEmpty ? 'users.page' : 'users.search',
      () => _fetchPageNow(
        query: normalizedQuery,
        offset: safeOffset,
        limit: safeLimit,
      ),
      endpoint: 'search/User',
    );
    _pagesInFlight[key] = future;
    return future.whenComplete(() => _pagesInFlight.remove(key));
  }

  Future<GlpiUsersPage> _fetchPageNow({
    required String query,
    required int offset,
    required int limit,
  }) async {
    final requested = limit + 1;
    final page = await GlpiApiService.instance.searchItemsPage(
      'User',
      fieldIds: query.isEmpty ? const [] : const [1, 9, 34, 5, 3, 80],
      value: query,
      start: offset,
      end: offset + requested - 1,
      forcedDisplay: const [1, 2, 3, 5, 8, 9, 20, 34, 80],
    );
    final users = page.rows.map(_fromSearchRow).where((user) => user.id > 0);
    final visible = users.take(limit).toList(growable: false);
    final totalCount = page.totalCount;
    return GlpiUsersPage(
      items: visible,
      hasMore: totalCount != null
          ? offset + visible.length < totalCount
          : page.rows.length > limit,
      totalCount: totalCount,
    );
  }

  Future<int?> countUsers() async {
    final page = await fetchPage(limit: 1);
    return page.totalCount ?? page.items.length;
  }

  Future<List<GlpiUserRecord>> fetchUsers({bool forceRefresh = false}) async {
    if (!forceRefresh && _memoryCache != null) return _memoryCache!;
    final page = await fetchPage(limit: 50);
    _memoryCache = page.items;
    return page.items;
  }

  Future<List<GlpiUserRecord>> searchUsers(
    String query, {
    int limit = 20,
    int offset = 0,
  }) async {
    if (query.trim().isEmpty) return const [];
    return (await fetchPage(query: query, offset: offset, limit: limit)).items;
  }

  Future<GlpiUserRecord> fetchUserDetail(
    int id, {
    GlpiUserRecord? fallback,
  }) async {
    final remote = await PerformanceMetrics.instance.measure(
      'users.detail',
      () => GlpiApiService.instance.getItem('User', id),
      endpoint: 'User/:id',
    );
    final merged = <String, dynamic>{
      if (fallback != null) ...fallback.raw,
      ...remote,
      'id': id,
    };

    // User search exposes relational labels (perfil/entidad/ubicacion) that
    // getItem may omit depending on the active GLPI profile. Preserve those
    // labels without replacing fresher scalar fields from the detail response.
    if (fallback != null) {
      merged.putIfAbsent('profiles_id_dropdown', () => fallback.profileName);
      merged.putIfAbsent('entities_id_dropdown', () => fallback.entity);
      merged.putIfAbsent('locations_id_dropdown', () => fallback.location);
    }
    return GlpiUserRecord.fromMap(merged);
  }

  GlpiUserRecord _fromSearchRow(Map<String, dynamic> row) {
    return GlpiUserRecord.fromMap({
      'id': row['2'] ?? row['id'],
      'name': row['1'] ?? row['name'],
      'email': row['5'] ?? row['email'],
      'is_active': row['8'] ?? row['is_active'],
      'firstname': row['9'] ?? row['firstname'],
      'realname': row['34'] ?? row['realname'],
      'locations_id_dropdown': row['3'] ?? row['locations_id_dropdown'],
      'profiles_id_dropdown': row['20'] ?? row['profiles_id_dropdown'],
      'entities_id_dropdown': row['80'] ?? row['entities_id_dropdown'],
      '_rawSearch': row,
    });
  }

  Future<int> createUser({
    required String login,
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String password,
    required String comment,
    required String employeeNumber,
    int? userTitleId,
  }) {
    clearCache();
    return GlpiApiService.instance.createItem('User', {
      'name': login.trim(),
      'firstname': firstName.trim(),
      'realname': lastName.trim(),
      'password': password,
      'password2': password,
      'email': email.trim(),
      'phone': phone.trim(),
      'comment': comment.trim(),
      'registration_number': employeeNumber.trim(),
      'usertitles_id': userTitleId,
      'is_active': 1,
    });
  }

  Future<void> updateUser({
    required int id,
    required String login,
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String comment,
    required String employeeNumber,
    int? userTitleId,
  }) {
    clearCache();
    return GlpiApiService.instance.updateItem('User', id, {
      'name': login.trim(),
      'firstname': firstName.trim(),
      'realname': lastName.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'comment': comment.trim(),
      'registration_number': employeeNumber.trim(),
      'usertitles_id': userTitleId,
    });
  }

  Future<void> deleteUser(int id) {
    clearCache();
    return GlpiApiService.instance.deleteItem('User', id);
  }

  void clearCache() {
    _memoryCache = null;
    _pagesInFlight.clear();
  }
}
