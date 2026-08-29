import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

class OperationMetric {
  const OperationMetric({
    required this.operation,
    required this.duration,
    required this.result,
    this.endpoint,
    this.correlationId,
  });

  final String operation;
  final Duration duration;
  final String result;
  final String? endpoint;
  final String? correlationId;

  Map<String, Object> toJson() => <String, Object>{
    'operation': operation,
    'durationMs': duration.inMicroseconds / 1000,
    'result': result,
    'endpoint': ?endpoint,
    'correlationId': ?correlationId,
  };
}

typedef OperationMetricSink = void Function(OperationMetric metric);

/// Lightweight process-local tracing. It deliberately accepts no headers,
/// request bodies or arbitrary metadata so secrets cannot be logged by mistake.
class PerformanceMetrics {
  PerformanceMetrics._();

  static final PerformanceMetrics instance = PerformanceMetrics._();
  static final Object _correlationZoneKey = Object();
  static const int _maximumRecentMetrics = 500;

  final List<OperationMetric> _recent = <OperationMetric>[];
  OperationMetricSink? sink;

  List<OperationMetric> get recent =>
      List<OperationMetric>.unmodifiable(_recent);

  String? get currentCorrelationId =>
      Zone.current[_correlationZoneKey] as String?;

  R withCorrelation<R>(String? correlationId, R Function() action) {
    final normalized = correlationId?.trim();
    if (normalized == null || normalized.isEmpty) return action();
    return runZoned(
      action,
      zoneValues: <Object, Object>{_correlationZoneKey: normalized},
    );
  }

  Future<T> measure<T>(
    String operation,
    Future<T> Function() action, {
    String? endpoint,
    String? correlationId,
  }) async {
    final stopwatch = Stopwatch()..start();
    try {
      final value = await action();
      stopwatch.stop();
      record(
        operation: operation,
        duration: stopwatch.elapsed,
        result: 'success',
        endpoint: endpoint,
        correlationId: correlationId,
      );
      return value;
    } catch (_) {
      stopwatch.stop();
      record(
        operation: operation,
        duration: stopwatch.elapsed,
        result: 'error',
        endpoint: endpoint,
        correlationId: correlationId,
      );
      rethrow;
    }
  }

  T measureSync<T>(
    String operation,
    T Function() action, {
    String? endpoint,
    String? correlationId,
  }) {
    final stopwatch = Stopwatch()..start();
    try {
      final value = action();
      stopwatch.stop();
      record(
        operation: operation,
        duration: stopwatch.elapsed,
        result: 'success',
        endpoint: endpoint,
        correlationId: correlationId,
      );
      return value;
    } catch (_) {
      stopwatch.stop();
      record(
        operation: operation,
        duration: stopwatch.elapsed,
        result: 'error',
        endpoint: endpoint,
        correlationId: correlationId,
      );
      rethrow;
    }
  }

  void record({
    required String operation,
    required Duration duration,
    required String result,
    String? endpoint,
    String? correlationId,
  }) {
    final metric = OperationMetric(
      operation: operation,
      duration: duration,
      result: result,
      endpoint: endpoint == null ? null : sanitizeEndpoint(endpoint),
      correlationId: correlationId ?? currentCorrelationId,
    );
    _recent.add(metric);
    if (_recent.length > _maximumRecentMetrics) {
      _recent.removeRange(0, _recent.length - _maximumRecentMetrics);
    }
    sink?.call(metric);
    developer.log(jsonEncode(metric.toJson()), name: 'inventory.performance');
  }

  void clear() => _recent.clear();

  static String sanitizeEndpoint(String rawEndpoint) {
    try {
      final uri = Uri.parse(rawEndpoint);
      if (!uri.hasScheme) return uri.path;
      return Uri(
        scheme: uri.scheme,
        host: uri.host,
        port: uri.hasPort ? uri.port : null,
        path: uri.path,
      ).toString();
    } on FormatException {
      final queryIndex = rawEndpoint.indexOf('?');
      final fragmentIndex = rawEndpoint.indexOf('#');
      final cutAt = <int>[
        if (queryIndex >= 0) queryIndex,
        if (fragmentIndex >= 0) fragmentIndex,
      ];
      if (cutAt.isEmpty) return rawEndpoint;
      cutAt.sort();
      return rawEndpoint.substring(0, cutAt.first);
    }
  }
}
