import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/services/performance_metrics.dart';

void main() {
  test('metrics keep only safe endpoint and correlation fields', () async {
    final metrics = PerformanceMetrics.instance;
    metrics.clear();
    OperationMetric? captured;
    metrics.sink = (metric) => captured = metric;

    await metrics.withCorrelation('local-uuid-1', () {
      return metrics.measure(
        'login',
        () async => 1,
        endpoint:
            'https://glpi.example/apirest.php/initSession?user_token=secret&password=secret',
      );
    });

    expect(captured, isNotNull);
    expect(captured!.operation, 'login');
    expect(captured!.result, 'success');
    expect(captured!.correlationId, 'local-uuid-1');
    expect(captured!.endpoint, 'https://glpi.example/apirest.php/initSession');
    expect(captured!.toJson().toString(), isNot(contains('secret')));
    metrics.sink = null;
  });

  test('metrics report errors without recording exception contents', () async {
    final metrics = PerformanceMetrics.instance;
    metrics.clear();

    await expectLater(
      metrics.measure<void>(
        'users.search',
        () async => throw StateError('password=do-not-log'),
        endpoint: '/search/User?criteria=value',
      ),
      throwsStateError,
    );

    final metric = metrics.recent.single;
    expect(metric.result, 'error');
    expect(metric.endpoint, '/search/User');
    expect(metric.toJson().toString(), isNot(contains('do-not-log')));
  });
}
