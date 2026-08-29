import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/glpi_models.dart';
import 'connectivity_sync_coordinator.dart';
import 'glpi_api_service.dart';
import 'performance_metrics.dart';

class GlpiAuthService {
  GlpiAuthService._();

  static final GlpiAuthService instance = GlpiAuthService._();

  ValueNotifier<GlpiSession?> get session => GlpiApiService.instance.session;

  Future<GlpiSession> signIn({
    required String serverUrl,
    required String login,
    required String password,
  }) async {
    return PerformanceMetrics.instance.measure('login.total', () async {
      final normalizedLogin = login.trim();
      final trimmedPassword = password.trim();

      if (normalizedLogin.isEmpty || trimmedPassword.isEmpty) {
        throw const GlpiApiException('Captura usuario y contrasena.');
      }

      final session = await GlpiApiService.instance.connectWithCredentials(
        serverUrl: serverUrl,
        login: login,
        password: password,
      );
      unawaited(ConnectivitySyncCoordinator.instance.recheck());
      return session;
    }, endpoint: serverUrl);
  }

  Future<void> signOut() {
    return GlpiApiService.instance.disconnect();
  }
}
