import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class SecretStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

class FlutterSecretStore implements SecretStore {
  const FlutterSecretStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) {
    return _storage.write(key: key, value: value);
  }

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class AppSecretStore {
  AppSecretStore._();

  static SecretStore instance = const FlutterSecretStore();

  static Future<String> readWithMigration({
    required String secureKey,
    required String legacyValue,
    required Future<void> Function() deleteLegacy,
    String fallback = '',
  }) async {
    final secureValue = await instance.read(secureKey);
    if (secureValue != null && secureValue.isNotEmpty) {
      if (legacyValue.isNotEmpty) await deleteLegacy();
      return secureValue;
    }
    if (legacyValue.isNotEmpty) {
      await instance.write(secureKey, legacyValue);
      await deleteLegacy();
      return legacyValue;
    }
    return fallback;
  }
}
