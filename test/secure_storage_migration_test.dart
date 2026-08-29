import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/services/app_secret_store.dart';
import 'package:inventoryfront/services/glpi_api_service.dart';
import 'package:inventoryfront/services/office_smtp_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SecretStore originalStore;
  late _MemorySecretStore secureStore;

  setUp(() {
    originalStore = AppSecretStore.instance;
    secureStore = _MemorySecretStore();
    AppSecretStore.instance = secureStore;
  });

  tearDown(() {
    AppSecretStore.instance = originalStore;
  });

  test(
    'migrates GLPI tokens and removes them from SharedPreferences',
    () async {
      SharedPreferences.setMockInitialValues({
        'glpi_config': jsonEncode({
          'serverUrl': 'https://glpi.example/apirest.php',
          'userToken': 'legacy-user-token',
          'appToken': 'legacy-app-token',
          'alias': 'GLPI',
        }),
      });

      await GlpiApiService.instance.loadConfig();

      expect(secureStore.values['glpi.user_token'], 'legacy-user-token');
      expect(secureStore.values['glpi.app_token'], 'legacy-app-token');
      final preferences = await SharedPreferences.getInstance();
      final publicJson = preferences.getString('glpi_config')!;
      expect(publicJson, isNot(contains('legacy-user-token')));
      expect(publicJson, isNot(contains('legacy-app-token')));
      expect(publicJson, isNot(contains('userToken')));
      expect(publicJson, isNot(contains('appToken')));
    },
  );

  test('migrates SMTP password and deletes its legacy key', () async {
    SharedPreferences.setMockInitialValues({
      'smtp_username': 'ti@example.com',
      'smtp_password': 'legacy-password',
    });

    final config = await OfficeSmtpConfig.load();

    expect(config.password, 'legacy-password');
    expect(secureStore.values['smtp.password'], 'legacy-password');
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.containsKey('smtp_password'), isFalse);
  });
}

class _MemorySecretStore implements SecretStore {
  final Map<String, String> values = {};

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}
