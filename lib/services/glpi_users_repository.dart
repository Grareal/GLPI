import 'dart:async';

import '../models/glpi_models.dart';
import 'glpi_api_service.dart';

class GlpiUsersRepository {
  GlpiUsersRepository._();

  static final GlpiUsersRepository instance = GlpiUsersRepository._();

  List<GlpiUserRecord>? _memoryCache;
  bool _isRefreshing = false;

  Future<List<GlpiUserRecord>> fetchUsers({bool forceRefresh = false}) async {
    if (!forceRefresh && _memoryCache != null) {
      unawaited(_refreshInBackground());
      return _memoryCache!;
    }

    if (_isRefreshing) {
      await Future.doWhile(() async {
        await Future.delayed(const Duration(milliseconds: 50));
        return _isRefreshing;
      });
      return _memoryCache ?? [];
    }

    return _refreshNow();
  }

  Future<void> _refreshInBackground() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    try {
      final items = await GlpiApiService.instance.listItems(
        'User',
        start: 0,
        end: 400,
        expandDropdowns: false,
      );
      _memoryCache = items.map(GlpiUserRecord.fromMap).toList()
        ..sort(
          (a, b) => a.displayName.toLowerCase().compareTo(
            b.displayName.toLowerCase(),
          ),
        );
    } catch (_) {
    } finally {
      _isRefreshing = false;
    }
  }

  Future<List<GlpiUserRecord>> _refreshNow() async {
    _isRefreshing = true;
    try {
      final items = await GlpiApiService.instance.listItems(
        'User',
        start: 0,
        end: 400,
        expandDropdowns: false,
      );
      _memoryCache = items.map(GlpiUserRecord.fromMap).toList()
        ..sort(
          (a, b) => a.displayName.toLowerCase().compareTo(
            b.displayName.toLowerCase(),
          ),
        );
      return _memoryCache!;
    } finally {
      _isRefreshing = false;
    }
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
    _memoryCache = null;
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
    _memoryCache = null;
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
    _memoryCache = null;
    return GlpiApiService.instance.deleteItem('User', id);
  }

  void clearCache() {
    _memoryCache = null;
  }
}