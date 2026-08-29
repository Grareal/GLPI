import 'package:flutter/material.dart';

/// Semantic color tokens for InventoryFront.
///
/// Screens should prefer [Theme.of] / [ColorScheme]. These constants are kept
/// for semantic states and backwards-compatible aliases used by older views.
abstract final class AppColors {
  static const primary = Color(0xFF155E75);
  static const primaryDark = Color(0xFF0F3D4C);
  static const accent = Color(0xFF2563EB);

  static const background = Color(0xFFF8FAFC);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceSecondary = Color(0xFFF1F5F9);
  static const border = Color(0xFFCBD5E1);
  static const textPrimary = Color(0xFF0F172A);
  static const textSecondary = Color(0xFF475569);

  static const success = Color(0xFF15803D);
  static const warning = Color(0xFFB45309);
  static const error = Color(0xFFB91C1C);

  static const darkBackground = Color(0xFF0F172A);
  static const darkSurface = Color(0xFF1E293B);
  static const darkSurfaceSecondary = Color(0xFF334155);
  static const darkText = Color(0xFFF8FAFC);
  static const darkTextSecondary = Color(0xFFCBD5E1);

  // Compatibility aliases. New UI must use the semantic names above.
  static const primaryBlue = primary;
  static const primaryLight = Color(0xFF67AFC0);
  static const secondaryBlue = accent;
  static const accentOrange = warning;
  static const accentTeal = primary;
  static const mediumText = textSecondary;
  static const lightText = Color(0xFF64748B);
  static const hintText = Color(0xFF94A3B8);
  static const white = surface;
  static const lightGray = surfaceSecondary;
  static const mediumGray = border;
  static const darkGray = textPrimary;

  static const primaryGradient = LinearGradient(colors: [primaryDark, primary]);
  static const darkGradient = LinearGradient(
    colors: [darkBackground, darkSurface],
  );
  static const softGradient = LinearGradient(
    colors: [surfaceSecondary, background],
  );
}
