import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/themes/app_colors.dart';
import 'package:inventoryfront/themes/app_theme.dart';
import 'package:inventoryfront/themes/app_tokens.dart';
import 'package:inventoryfront/widgets/index.dart';

void main() {
  test('la paleta y los tokens coinciden con el sistema documentado', () {
    expect(AppColors.primary, const Color(0xFF155E75));
    expect(AppColors.primaryDark, const Color(0xFF0F3D4C));
    expect(AppColors.accent, const Color(0xFF2563EB));
    expect(AppColors.background, const Color(0xFFF8FAFC));
    expect(AppColors.textPrimary, const Color(0xFF0F172A));
    expect(AppSpacing.md, 16);
    expect(AppRadius.small, 8);
    expect(AppRadius.medium, 12);
    expect(AppRadius.large, 16);
  });

  test('los contrastes base superan WCAG AA para texto normal', () {
    expect(
      _contrast(AppColors.textPrimary, AppColors.background),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(AppColors.textSecondary, AppColors.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(Colors.white, AppColors.primary),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(AppColors.darkText, AppColors.darkBackground),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('el catálogo visual no desborda en los anchos objetivo', (
    tester,
  ) async {
    for (final width in [360.0, 390.0, 600.0, 768.0, 1024.0, 1280.0, 1440.0]) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const _VisualCatalog()),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'overflow a $width px');
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('estados incluyen texto e icono además del color', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: AppStatusChip(
            label: 'Sincronizado',
            icon: Icons.cloud_done_outlined,
            tone: AppStatusTone.success,
          ),
        ),
      ),
    );
    expect(find.text('Sincronizado'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_done_outlined), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Estado: Sincronizado')),
      findsOneWidget,
    );
    semantics.dispose();
  });
}

double _contrast(Color foreground, Color background) {
  final lighter = foreground.computeLuminance() > background.computeLuminance()
      ? foreground.computeLuminance()
      : background.computeLuminance();
  final darker = foreground.computeLuminance() > background.computeLuminance()
      ? background.computeLuminance()
      : foreground.computeLuminance();
  return (lighter + .05) / (darker + .05);
}

class _VisualCatalog extends StatelessWidget {
  const _VisualCatalog();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('InventoryFront')),
      body: AppPageList(
        children: [
          const AppHeroHeader(
            title: 'Centro operativo',
            subtitle:
                'Consulta el estado del inventario y continúa tus tareas.',
            icon: Icons.space_dashboard_outlined,
          ),
          const SizedBox(height: AppSpacing.lg),
          const AppSectionHeader(
            title: 'Resumen',
            subtitle: 'Datos de esta sesión',
          ),
          const SizedBox(height: AppSpacing.sm),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 1024
                  ? 4
                  : constraints.maxWidth >= 600
                  ? 2
                  : 1;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: AppSpacing.sm,
                crossAxisSpacing: AppSpacing.sm,
                childAspectRatio: 2.2,
                children: const [
                  AppMetricCard(
                    label: 'Activos',
                    value: '248',
                    icon: Icons.inventory_2_outlined,
                  ),
                  AppMetricCard(
                    label: 'Usuarios',
                    value: '86',
                    icon: Icons.people_outline,
                  ),
                  AppMetricCard(
                    label: 'Resguardos',
                    value: '41',
                    icon: Icons.assignment_outlined,
                  ),
                  AppMetricCard(
                    label: 'Pendientes',
                    value: '2',
                    icon: Icons.cloud_upload_outlined,
                    tone: AppStatusTone.warning,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          const AppSectionHeader(
            title: 'Activos recientes',
            icon: Icons.inventory_2_outlined,
          ),
          const SizedBox(height: AppSpacing.sm),
          const AppCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.laptop_mac_outlined),
                  title: Text('Laptop Operaciones 014'),
                  subtitle: Text('INV-014 · LT-2026-014 · Piso 2'),
                  trailing: AppStatusChip(
                    label: 'En uso',
                    icon: Icons.check_circle_outline,
                    tone: AppStatusTone.success,
                  ),
                ),
                Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.desktop_windows_outlined),
                  title: Text('Estación Mesa de Ayuda'),
                  subtitle: Text('INV-108 · DT-2026-108 · Soporte'),
                  trailing: AppStatusChip(
                    label: 'Pendiente',
                    icon: Icons.schedule_outlined,
                    tone: AppStatusTone.warning,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
