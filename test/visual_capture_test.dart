import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/screens/glpi_login_screen.dart';
import 'package:inventoryfront/services/app_secret_store.dart';
import 'package:inventoryfront/themes/app_theme.dart';
import 'package:inventoryfront/themes/app_tokens.dart';
import 'package:inventoryfront/widgets/index.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    AppSecretStore.instance = _MemorySecretStore();
    final loader = FontLoader('Roboto')
      ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Roboto-Bold.ttf'));
    await loader.load();
  });
  tearDownAll(() {
    AppSecretStore.instance = const FlutterSecretStore();
  });

  testWidgets('captura login móvil', (tester) async {
    await _setViewport(tester, const Size(390, 844));
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const GlpiLoginScreen()),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 1300));
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/login_mobile_390.png'),
    );
  });

  testWidgets('captura login escritorio', (tester) async {
    await _setViewport(tester, const Size(1440, 900));
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const GlpiLoginScreen()),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 1300));
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/login_desktop_1440.png'),
    );
  });

  testWidgets('captura componentes oscuros tablet', (tester) async {
    await _setViewport(tester, const Size(768, 1024));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const _DarkComponentsPreview(),
      ),
    );
    await tester.pump();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/components_dark_768.png'),
    );
  });
}

class _MemorySecretStore implements SecretStore {
  final Map<String, String> _values = {};

  @override
  Future<void> delete(String key) async => _values.remove(key);

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;
}

Future<void> _setViewport(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _DarkComponentsPreview extends StatelessWidget {
  const _DarkComponentsPreview();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sincronización')),
      body: AppPageList(
        children: const [
          AppHeroHeader(
            title: 'Centro de sincronización',
            subtitle: 'Estado de conectividad, pendientes y conflictos.',
            icon: Icons.sync_outlined,
          ),
          SizedBox(height: AppSpacing.lg),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSectionHeader(
                  title: 'Estado GLPI',
                  subtitle: 'Última sincronización: hoy, 12:42',
                  icon: Icons.cloud_outlined,
                  trailing: AppStatusChip(
                    label: 'Sincronizado',
                    icon: Icons.cloud_done_outlined,
                    tone: AppStatusTone.success,
                  ),
                ),
                SizedBox(height: AppSpacing.lg),
                LinearProgressIndicator(value: .72),
                SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    AppStatusChip(
                      label: '2 pendientes',
                      icon: Icons.schedule_outlined,
                      tone: AppStatusTone.warning,
                    ),
                    AppStatusChip(
                      label: '1 conflicto',
                      icon: Icons.error_outline,
                      tone: AppStatusTone.error,
                    ),
                    AppStatusChip(
                      label: 'Online',
                      icon: Icons.wifi_outlined,
                      tone: AppStatusTone.primary,
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: AppSpacing.md),
          AppStateView(
            icon: Icons.cloud_done_outlined,
            title: 'Todo al día',
            message: 'No hay resguardos adicionales por sincronizar.',
            tone: AppStatusTone.success,
          ),
        ],
      ),
    );
  }
}
