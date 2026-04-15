import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PerformanceService {
  PerformanceService._();

  static final PerformanceService instance = PerformanceService._();

  static const _highRefreshKey = 'performance_high_refresh';
  static const _showFpsKey = 'performance_show_fps';

  final ValueNotifier<bool> highRefreshEnabled = ValueNotifier(false);
  final ValueNotifier<bool> showFpsOverlay = ValueNotifier(false);
  final ValueNotifier<double> currentFps = ValueNotifier(0);

  bool _initialized = false;

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    highRefreshEnabled.value = preferences.getBool(_highRefreshKey) ?? false;
    showFpsOverlay.value = preferences.getBool(_showFpsKey) ?? false;

    if (_initialized) return;
    _initialized = true;
    SchedulerBinding.instance.addTimingsCallback(_handleFrameTimings);
  }

  Future<void> setHighRefreshEnabled(bool value) async {
    highRefreshEnabled.value = value;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_highRefreshKey, value);
  }

  Future<void> setShowFpsOverlay(bool value) async {
    showFpsOverlay.value = value;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_showFpsKey, value);
  }

  void _handleFrameTimings(List<FrameTiming> timings) {
    if (timings.isEmpty) return;
    final fpsValues = timings
        .map((timing) => timing.totalSpan.inMicroseconds)
        .where((micros) => micros > 0)
        .map((micros) => 1000000 / micros)
        .toList();
    if (fpsValues.isEmpty) return;
    final average = fpsValues.reduce((a, b) => a + b) / fpsValues.length;
    currentFps.value = average.clamp(0, 240).toDouble();
  }
}
