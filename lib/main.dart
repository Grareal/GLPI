import 'package:flutter/material.dart';

import 'routes/app_routes.dart';
import 'services/index.dart';
import 'themes/app_theme.dart';

Future<void> main() async {
  final startup = Stopwatch()..start();
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeService.instance.loadThemeMode();
  await GlpiInventoryRepository.instance.init();
  await GlpiOfflineRepository.instance.init();
  await ConnectivitySyncCoordinator.instance.start();
  startup.stop();
  PerformanceMetrics.instance.record(
    operation: 'startup.bootstrap',
    duration: startup.elapsed,
    result: 'success',
    endpoint: 'local/bootstrap',
  );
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
          title: 'InventoryFront',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          initialRoute: AppRoutes.splash,
          onGenerateRoute: AppRoutes.generateRoute,
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
