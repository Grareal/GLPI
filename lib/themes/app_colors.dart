import 'package:flutter/material.dart';

class AppColors {
  // Primary colors
  static const Color primaryBlue = Color(0xFF1E90FF);
  static const Color primaryDark = Color(0xFF0055CC);
  static const Color primaryLight = Color(0xFF4DB8FF);
  
  // Secondary colors
  static const Color secondaryBlue = Color(0xFF00BCD4);
  static const Color accentOrange = Color(0xFFFFB84D);
  static const Color accentTeal = Color(0xFF26C6DA);
  
  // Neutral colors
  static const Color darkText = Color(0xFF1A1A1A);
  static const Color mediumText = Color(0xFF424242);
  static const Color lightText = Color(0xFF757575);
  static const Color hintText = Color(0xFFBDBDBD);
  
  // Backgrounds
  static const Color white = Color(0xFFFFFFFF);
  static const Color lightGray = Color(0xFFF5F5F5);
  static const Color mediumGray = Color(0xFFEEEEEE);
  static const Color darkGray = Color(0xFF212121);
  
  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF1E90FF),
      Color(0xFF00BCD4),
    ],
  );

  static const LinearGradient darkGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF0055CC),
      Color(0xFF0097A7),
    ],
  );

  static const LinearGradient softGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF87CEEB),
      Color(0xFF4DB8FF),
    ],
  );

  // Success, Error, Warning
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFE53935);
  static const Color warning = Color(0xFFFBC02D);
}
