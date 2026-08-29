import 'package:flutter/material.dart';

/// Compatibility wrapper for existing screens.
///
/// The previous animated gradient made every view visually noisy. The design
/// system now uses the scaffold surface and keeps content stable while users
/// search, scroll or complete forms.
class AnimatedBackground extends StatelessWidget {
  const AnimatedBackground({
    super.key,
    required this.child,
    this.baseColor = Colors.transparent,
  });

  final Widget child;
  final Color baseColor;

  @override
  Widget build(BuildContext context) {
    final background = baseColor == Colors.transparent
        ? Theme.of(context).scaffoldBackgroundColor
        : baseColor;
    return ColoredBox(color: background, child: child);
  }
}
