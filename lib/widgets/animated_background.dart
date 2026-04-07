import 'package:flutter/material.dart';

import '../themes/app_colors.dart';

/// Widget para animar el fondo con particulas oscilantes.
class AnimatedBackground extends StatefulWidget {
  final Widget child;
  final Color baseColor;

  const AnimatedBackground({
    super.key,
    required this.child,
    this.baseColor = Colors.transparent,
  });

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground>
    with TickerProviderStateMixin {
  late AnimationController _controller1;
  late AnimationController _controller2;

  @override
  void initState() {
    super.initState();
    _controller1 = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    )..repeat();

    _controller2 = AnimationController(
      duration: const Duration(seconds: 25),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller1.dispose();
    _controller2.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const [
                      Color(0xFF09101B),
                      Color(0xFF0F1E33),
                      Color(0xFF11304D),
                    ]
                  : const [
                      Color(0xFF87CEEB),
                      Color(0xFF4DB8FF),
                    ],
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _controller1,
          builder: (context, child) {
            return Positioned(
              top: 50 + (_sin(_controller1.value * 2 * 3.14159) * 20),
              left: 30,
              child: Opacity(
                opacity: isDark ? 0.08 : 0.15,
                child: _FloatingCircle(
                  size: 150,
                  color: isDark ? AppColors.primaryLight : Colors.white,
                ),
              ),
            );
          },
        ),
        AnimatedBuilder(
          animation: _controller1,
          builder: (context, child) {
            return Positioned(
              bottom: 100 + (_sin((_controller1.value + 0.5) * 2 * 3.14159) * 30),
              right: 20,
              child: Opacity(
                opacity: isDark ? 0.06 : 0.1,
                child: _FloatingCircle(
                  size: 200,
                  color: isDark ? AppColors.secondaryBlue : Colors.white,
                ),
              ),
            );
          },
        ),
        AnimatedBuilder(
          animation: _controller2,
          builder: (context, child) {
            return Positioned(
              top: 200 + (_sin(_controller2.value * 2 * 3.14159) * 25),
              right: 50,
              child: Opacity(
                opacity: isDark ? 0.07 : 0.12,
                child: _FloatingCircle(
                  size: 120,
                  color: isDark ? AppColors.primaryBlue : Colors.white,
                ),
              ),
            );
          },
        ),
        widget.child,
      ],
    );
  }
}

class _FloatingCircle extends StatelessWidget {
  final double size;
  final Color color;

  const _FloatingCircle({
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}

double _sin(double x) {
  return x - (x * x * x / 6) + (x * x * x * x * x / 120);
}
