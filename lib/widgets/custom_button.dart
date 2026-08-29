import 'package:flutter/material.dart';

import '../themes/app_colors.dart';

class CustomButton extends StatelessWidget {
  const CustomButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.backgroundColor = AppColors.primary,
    this.textColor = Colors.white,
    this.borderRadius = 12,
    this.elevation = 0,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
    this.isFullWidth = true,
    this.icon,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback onPressed;
  final Color backgroundColor;
  final Color textColor;
  final double borderRadius;
  final double elevation;
  final EdgeInsets padding;
  final bool isFullWidth;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: backgroundColor,
      foregroundColor: textColor,
      padding: padding,
    );
    final child = isLoading
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Text(label, overflow: TextOverflow.ellipsis);
    final button = icon == null || isLoading
        ? FilledButton(
            onPressed: isLoading ? null : onPressed,
            style: style,
            child: child,
          )
        : FilledButton.icon(
            onPressed: onPressed,
            style: style,
            icon: Icon(icon),
            label: child,
          );
    return SizedBox(width: isFullWidth ? double.infinity : null, child: button);
  }
}
