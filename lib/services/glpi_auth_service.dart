import 'package:flutter/foundation.dart';

import '../models/glpi_models.dart';
import 'glpi_api_service.dart';

class GlpiAuthService {
  GlpiAuthService._();

  static final GlpiAuthService instance = GlpiAuthService._();

  ValueNotifier<GlpiSession?> get session => GlpiApiService.instance.session;

  Future<GlpiSession> signIn({
    required String serverUrl,
    required String login,
    required String password,
  }) async {
    final normalizedLogin = login.trim().toLowerCase();
    final trimmedPassword = password.trim();

    if (normalizedLogin.isEmpty || trimmedPassword.isEmpty) {
      throw const GlpiApiException('Captura usuario y contrasena.');
    }

    if (normalizedLogin == GlpiApiService.bootstrapLogin &&
        trimmedPassword == GlpiApiService.bootstrapPassword) {
      return GlpiApiService.instance.connectAsBootstrapAdmin(
        serverUrl: serverUrl,
      );
    }

    return GlpiApiService.instance.connectWithCredentials(
      serverUrl: serverUrl,
      login: login,
      password: password,
    );
  }

  Future<void> signOut() {
    return GlpiApiService.instance.disconnect();
  }
}
