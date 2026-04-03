import 'package:flutter/material.dart';

/// Widget para animar el fondo con partículas oscilantes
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
    return Stack(
      children: [
        // Fondo gradiente base
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF87CEEB),
                Color(0xFF4DB8FF),
              ],
            ),
          ),
        ),
        // Capas animadas de círculos para efecto flotante
        AnimatedBuilder(
          animation: _controller1,
          builder: (context, child) {
            return Positioned(
              top: 50 + (sin(_controller1.value * 2 * 3.14159) * 20),
              left: 30,
              child: Opacity(
                opacity: 0.15,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                ),
              ),
            );
          },
        ),
        AnimatedBuilder(
          animation: _controller1,
          builder: (context, child) {
            return Positioned(
              bottom: 100 + (sin((_controller1.value + 0.5) * 2 * 3.14159) * 30),
              right: 20,
              child: Opacity(
                opacity: 0.1,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                ),
              ),
            );
          },
        ),
        AnimatedBuilder(
          animation: _controller2,
          builder: (context, child) {
            return Positioned(
              top: 200 + (sin(_controller2.value * 2 * 3.14159) * 25),
              right: 50,
              child: Opacity(
                opacity: 0.12,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                ),
              ),
            );
          },
        ),
        // Contenido encima del fondo animado
        widget.child,
      ],
    );
  }
}

// Función auxiliar para usar sin en Dart
double sin(double x) {
  return (x - (x * x * x / 6) + (x * x * x * x * x / 120));
}
