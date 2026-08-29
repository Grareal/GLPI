import 'package:flutter/material.dart';

abstract final class AppSpacing {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

abstract final class AppRadius {
  static const small = 8.0;
  static const medium = 12.0;
  static const large = 16.0;
  static const pill = 999.0;

  static const smallBorder = BorderRadius.all(Radius.circular(small));
  static const mediumBorder = BorderRadius.all(Radius.circular(medium));
  static const largeBorder = BorderRadius.all(Radius.circular(large));
}

abstract final class AppSizes {
  static const iconSmall = 16.0;
  static const icon = 20.0;
  static const iconLarge = 24.0;
  static const minTouchTarget = 48.0;
  static const maxContentWidth = 1200.0;
  static const sideNavigationWidth = 264.0;
}

abstract final class AppBreakpoints {
  static const compact = 600.0;
  static const medium = 1024.0;
  static const expanded = 1280.0;
}

abstract final class AppMotion {
  static const fast = Duration(milliseconds: 150);
  static const standard = Duration(milliseconds: 220);
}
