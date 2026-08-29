import 'package:shared_preferences/shared_preferences.dart';

class LastLoginService {
  const LastLoginService();

  static const _key = 'auth.last_successful_login_at';

  Future<void> record(DateTime value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, value.toUtc().toIso8601String());
  }

  Future<DateTime?> read() async {
    final prefs = await SharedPreferences.getInstance();
    return DateTime.tryParse(prefs.getString(_key) ?? '')?.toLocal();
  }
}
