import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/services/connectivity_sync_coordinator.dart';

void main() {
  test('offline a online verifica GLPI y sincroniza una vez', () async {
    final events = _Events(false);
    final reachability = _Reachability(true);
    final runner = _Runner();
    final coordinator = ConnectivitySyncCoordinator(
      connectivity: events,
      reachability: reachability,
      runner: runner,
    );
    await coordinator.start();
    events.emit(true);
    await _flush();
    events.emit(true);
    await _flush();
    expect(reachability.calls, 1);
    expect(runner.calls, 1);
    expect(coordinator.state.value, ConnectivitySyncState.online);
    await coordinator.dispose();
  });

  test('internet activo con GLPI caído no ejecuta jobs', () async {
    final events = _Events(true);
    final runner = _Runner();
    final coordinator = ConnectivitySyncCoordinator(
      connectivity: events,
      reachability: _Reachability(false),
      runner: runner,
    );
    await coordinator.start();
    await _flush();
    expect(runner.calls, 0);
    expect(coordinator.state.value, ConnectivitySyncState.glpiUnavailable);
    await coordinator.dispose();
  });
}

Future<void> _flush() => Future<void>.delayed(const Duration(milliseconds: 20));

class _Events implements ConnectivityEvents {
  _Events(this.current);
  bool current;
  final controller = StreamController<bool>.broadcast();
  void emit(bool value) {
    current = value;
    controller.add(value);
  }

  @override
  Future<bool> isOnline() async => current;
  @override
  Stream<bool> get changes => controller.stream;
}

class _Reachability implements GlpiReachability {
  _Reachability(this.result);
  final bool result;
  int calls = 0;
  @override
  Future<bool> check() async {
    calls++;
    return result;
  }
}

class _Runner implements PendingSyncRunner {
  int calls = 0;
  @override
  Future<void> run() async {
    calls++;
  }
}
