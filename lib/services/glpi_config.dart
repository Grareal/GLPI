import 'package:shared_preferences/shared_preferences.dart';

import 'app_secret_store.dart';

class GlpiConfig {
  static const String _baseUrlKey = 'glpi_base_url';
  static const String _appTokenKey = 'glpi_app_token';
  static const String _userTokenKey = 'glpi_user_token';
  static const String _appTokenSecretKey = 'glpi.app_token';
  static const String _userTokenSecretKey = 'glpi.user_token';

  static const String defaultBaseUrl = String.fromEnvironment('GLPI_BASE_URL');
  static const String defaultAppToken = String.fromEnvironment(
    'GLPI_APP_TOKEN',
  );
  static const String defaultUserToken = String.fromEnvironment(
    'GLPI_USER_TOKEN',
  );

  static Future<void> saveConfig({
    required String baseUrl,
    required String appToken,
    required String userToken,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, baseUrl);
    await AppSecretStore.instance.write(_appTokenSecretKey, appToken);
    await AppSecretStore.instance.write(_userTokenSecretKey, userToken);
    await prefs.remove(_appTokenKey);
    await prefs.remove(_userTokenKey);
  }

  static Future<GlpiConfigData?> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final baseUrl = prefs.getString(_baseUrlKey) ?? defaultBaseUrl;
    final appToken = await AppSecretStore.readWithMigration(
      secureKey: _appTokenSecretKey,
      legacyValue: prefs.getString(_appTokenKey) ?? '',
      fallback: defaultAppToken,
      deleteLegacy: () => prefs.remove(_appTokenKey),
    );
    final userToken = await AppSecretStore.readWithMigration(
      secureKey: _userTokenSecretKey,
      legacyValue: prefs.getString(_userTokenKey) ?? '',
      fallback: defaultUserToken,
      deleteLegacy: () => prefs.remove(_userTokenKey),
    );

    if (baseUrl.isEmpty || appToken.isEmpty || userToken.isEmpty) {
      return null;
    }

    return GlpiConfigData(
      baseUrl: baseUrl,
      appToken: appToken,
      userToken: userToken,
    );
  }

  static Future<void> clearConfig() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_baseUrlKey);
    await prefs.remove(_appTokenKey);
    await prefs.remove(_userTokenKey);
    await AppSecretStore.instance.delete(_appTokenSecretKey);
    await AppSecretStore.instance.delete(_userTokenSecretKey);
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
