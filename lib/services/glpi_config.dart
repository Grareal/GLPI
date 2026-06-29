import 'package:shared_preferences/shared_preferences.dart';

class GlpiConfig {
  static const String _baseUrlKey = 'glpi_base_url';
  static const String _appTokenKey = 'glpi_app_token';
  static const String _userTokenKey = 'glpi_user_token';

  static const String defaultBaseUrl = 'http://localhost:8081/apirest.php';
  static const String defaultAppToken = 'bT9kC9HWfYR5w98cIAfvyw4UERp7YvhmpPWKxGPZ';
  static const String defaultUserToken = 'ljXhu2h2aJtTCTBuWwKVE6HIbWgn2yCw6yPsj5CV';

  static Future<void> saveConfig({
    required String baseUrl,
    required String appToken,
    required String userToken,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, baseUrl);
    await prefs.setString(_appTokenKey, appToken);
    await prefs.setString(_userTokenKey, userToken);
  }

  static Future<GlpiConfigData?> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final baseUrl = prefs.getString(_baseUrlKey) ?? defaultBaseUrl;
    final appToken = prefs.getString(_appTokenKey) ?? defaultAppToken;
    final userToken = prefs.getString(_userTokenKey) ?? defaultUserToken;

    if (baseUrl.isEmpty || appToken.isEmpty || userToken.isEmpty) {
      return null;
    }

    return GlpiConfigData(baseUrl: baseUrl, appToken: appToken, userToken: userToken);
  }

  static Future<void> clearConfig() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_baseUrlKey);
    await prefs.remove(_appTokenKey);
    await prefs.remove(_userTokenKey);
  }
}

class GlpiConfigData {
  final String baseUrl;
  final String appToken;
  final String userToken;

  GlpiConfigData({
    required this.baseUrl,
    required this.appToken,
    required this.userToken,
  });

  String get authHeader => 'user_token $userToken app_token $appToken';
}
