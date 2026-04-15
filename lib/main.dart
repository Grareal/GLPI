import 'package:flutter/material.dart';

import 'routes/app_routes.dart';
import 'services/index.dart';
import 'themes/app_theme.dart';
import 'widgets/index.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeService.instance.loadThemeMode();
  await PerformanceService.instance.load();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService.instance.themeMode,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: 'Inventory Management',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          initialRoute: AppRoutes.splash,
          onGenerateRoute: AppRoutes.generateRoute,
          debugShowCheckedModeBanner: false,
          builder: (context, child) =>
              FpsOverlay(child: child ?? const SizedBox.shrink()),
        );
      },
    );
  }
}
