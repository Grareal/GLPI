import 'package:flutter/material.dart';

import '../services/performance_service.dart';

class FpsOverlay extends StatelessWidget {
  const FpsOverlay({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: PerformanceService.instance.showFpsOverlay,
      builder: (context, showOverlay, _) {
        return Stack(
          children: [
            child,
            if (showOverlay)
              Positioned(
                top: MediaQuery.of(context).padding.top + 10,
                right: 12,
                child: IgnorePointer(
                  child: ValueListenableBuilder<double>(
                    valueListenable: PerformanceService.instance.currentFps,
                    builder: (context, fps, _) {
                      return DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.74),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.12),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Text(
                            'FPS ${fps.toStringAsFixed(0)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
