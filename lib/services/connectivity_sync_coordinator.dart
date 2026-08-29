import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import 'glpi_api_service.dart';
import 'glpi_offline_repository.dart';

enum ConnectivitySyncState {
  offline,
  checkingGlpi,
  glpiUnavailable,
  online,
  syncing,
  error,
}

abstract interface class ConnectivityEvents {
  Future<bool> isOnline();
  Stream<bool> get changes;
}

class PlusConnectivityEvents implements ConnectivityEvents {
  PlusConnectivityEvents({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<bool> isOnline() async =>
      _hasTransport(await _connectivity.checkConnectivity());

  @override
  Stream<bool> get changes =>
      _connectivity.onConnectivityChanged.map(_hasTransport).distinct();

  bool _hasTransport(List<ConnectivityResult> values) {
    return values.any((value) => value != ConnectivityResult.none);
  }
}

abstract interface class GlpiReachability {
  Future<bool> check();
}

class ApiGlpiReachability implements GlpiReachability {
  @override
  Future<bool> check() => GlpiApiService.instance.isGlpiReachable();
}

abstract interface class PendingSyncRunner {
  Future<void> run();
}

class OfflinePendingSyncRunner implements PendingSyncRunner {
  @override
  Future<void> run() async {
    await GlpiOfflineRepository.instance.syncPendingActionsSilently();
  }
}

class ConnectivitySyncCoordinator {
  ConnectivitySyncCoordinator({
    ConnectivityEvents? connectivity,
    GlpiReachability? reachability,
    PendingSyncRunner? runner,
  }) : _connectivity = connectivity ?? PlusConnectivityEvents(),
       _reachability = reachability ?? ApiGlpiReachability(),
       _runner = runner ?? OfflinePendingSyncRunner();

  static final ConnectivitySyncCoordinator instance =
      ConnectivitySyncCoordinator();

  final ConnectivityEvents _connectivity;
  final GlpiReachability _reachability;
  final PendingSyncRunner _runner;
  final ValueNotifier<ConnectivitySyncState> state = ValueNotifier(
    ConnectivitySyncState.offline,
  );
  StreamSubscription<bool>? _subscription;
  bool? _wasOnline;
  Future<void>? _handling;

  Future<void> start() async {
    if (_subscription != null) return;
    _subscription = _connectivity.changes.listen(_onTransportChanged);
    _onTransportChanged(await _connectivity.isOnline());
  }

  Future<void> recheck() async {
    final active = _handling;
    if (active != null) await active;
    _wasOnline = false;
    _onTransportChanged(await _connectivity.isOnline());
    final next = _handling;
    if (next != null) await next;
  }

  void _onTransportChanged(bool online) {
    final recovered = online && _wasOnline != true;
    _wasOnline = online;
    if (!online) {
      state.value = ConnectivitySyncState.offline;
      return;
    }
    if (recovered) _handling ??= _handleRecovery();
  }

  Future<void> _handleRecovery() async {
    try {
      state.value = ConnectivitySyncState.checkingGlpi;
      if (!await _reachability.check()) {
        state.value = ConnectivitySyncState.glpiUnavailable;
        return;
      }
      state.value = ConnectivitySyncState.online;
      state.value = ConnectivitySyncState.syncing;
      await _runner.run();
      state.value = ConnectivitySyncState.online;
    } catch (_) {
      state.value = ConnectivitySyncState.error;
    } finally {
      _handling = null;
    }
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
