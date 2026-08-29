import 'dart:async';

import 'package:flutter/material.dart';

import '../routes/app_routes.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_auth_service.dart';
import '../services/glpi_inventory_repository.dart';
import '../services/glpi_offline_repository.dart';
import '../services/glpi_tickets_repository.dart';
import '../services/glpi_users_repository.dart';
import '../services/legacy_api_service.dart';
import '../themes/app_colors.dart';
import '../themes/app_tokens.dart';
import '../widgets/index.dart';

class GlpiHomeScreen extends StatefulWidget {
  const GlpiHomeScreen({super.key});

  @override
  State<GlpiHomeScreen> createState() => _GlpiHomeScreenState();
}

class _GlpiHomeScreenState extends State<GlpiHomeScreen> {
  bool _loading = true;
  int _users = 0;
  int _resguardos = 0;
  int _overdueResguardos = 0;
  int _dueSoonResguardos = 0;

  @override
  void initState() {
    super.initState();
    LegacyApiService.instance.loadConfig();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    try {
      final results = await Future.wait<Object?>([
        GlpiUsersRepository.instance.countUsers(),
        GlpiTicketsRepository.instance.fetchResguardos(),
      ]);
      _applyDashboardResults(results);
    } catch (_) {
      // The progressive refresh below keeps the page usable without cache.
    }
    unawaited(_refreshInBackground());
  }

  void _applyDashboardResults(List<Object?> results) {
    if (!mounted) return;
    final records = (results[1] as List).whereType<dynamic>().toList();
    setState(() {
      _users = results[0] as int? ?? 0;
      _resguardos = records.length;
      _overdueResguardos = records
          .where((item) => item.isOverdue == true)
          .length;
      _dueSoonResguardos = records
          .where((item) => item.isDueSoon == true)
          .length;
      _loading = false;
    });
  }

  Future<void> _refreshInBackground() async {
    try {
      final results = await Future.wait<Object?>([
        GlpiUsersRepository.instance.countUsers(),
        GlpiTicketsRepository.instance.fetchResguardos(forceRefresh: true),
      ]);
      _applyDashboardResults(results);
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _navigateTo(String route) async {
    final result = await Navigator.of(context).pushNamed(route);
    if (result != null && mounted) _loadDashboard();
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.logout_outlined),
        title: const Text('Cerrar sesión'),
        content: const Text('¿Deseas cerrar la sesión actual?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final navigator = Navigator.of(context);
    await GlpiAuthService.instance.signOut();
    navigator.pushReplacementNamed(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final session = GlpiApiService.instance.session.value;
    if (session == null) {
      Future.microtask(() {
        if (mounted) {
          Navigator.of(this.context).pushReplacementNamed(AppRoutes.login);
        }
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= AppBreakpoints.medium;
        final dashboard = _DashboardContent(
          loading: _loading,
          users: _users,
          receipts: _resguardos,
          overdue: _overdueResguardos,
          dueSoon: _dueSoonResguardos,
          displayName: session.displayName,
          roleLabel: session.roleLabel,
          entityName: session.activeEntityName,
          canManageUsers: session.canManageUsers || session.isSuperAdmin,
          onRefresh: _loadDashboard,
          onNavigate: _navigateTo,
        );

        return Scaffold(
          appBar: desktop
              ? null
              : AppBar(
                  title: const Text('InventoryFront'),
                  actions: [
                    IconButton(
                      onPressed: () => _navigateTo(AppRoutes.globalSearch),
                      icon: const Icon(Icons.search),
                      tooltip: 'Búsqueda global',
                    ),
                    IconButton(
                      onPressed: _loadDashboard,
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Actualizar',
                    ),
                  ],
                ),
          drawer: desktop
              ? null
              : Drawer(
                  child: SafeArea(
                    child: _HomeNavigation(
                      displayName: session.displayName,
                      roleLabel: session.roleLabel,
                      onNavigate: (route) {
                        Navigator.pop(context);
                        _navigateTo(route);
                      },
                      onLogout: _confirmLogout,
                    ),
                  ),
                ),
          body: Row(
            children: [
              if (desktop)
                SizedBox(
                  width: AppSizes.sideNavigationWidth,
                  child: _HomeNavigation(
                    displayName: session.displayName,
                    roleLabel: session.roleLabel,
                    onNavigate: _navigateTo,
                    onLogout: _confirmLogout,
                  ),
                ),
              if (desktop) const VerticalDivider(width: 1),
              Expanded(child: dashboard),
            ],
          ),
        );
      },
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.loading,
    required this.users,
    required this.receipts,
    required this.overdue,
    required this.dueSoon,
    required this.displayName,
    required this.roleLabel,
    required this.entityName,
    required this.canManageUsers,
    required this.onRefresh,
    required this.onNavigate,
  });

  final bool loading;
  final int users;
  final int receipts;
  final int overdue;
  final int dueSoon;
  final String displayName;
  final String roleLabel;
  final String entityName;
  final bool canManageUsers;
  final VoidCallback onRefresh;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: AppResponsiveContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeroHeader(
                title: 'Centro operativo',
                subtitle:
                    'Hola, $displayName. Consulta el estado de $entityName y continúa tus tareas.',
                icon: Icons.space_dashboard_outlined,
                actions: [
                  FilledButton.icon(
                    onPressed: () => onNavigate(AppRoutes.newReceipt),
                    icon: const Icon(Icons.add),
                    label: const Text('Nuevo resguardo'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const AppSectionHeader(
                title: 'Resumen',
                subtitle: 'Información disponible en esta sesión',
              ),
              const SizedBox(height: AppSpacing.sm),
              ValueListenableBuilder<int>(
                valueListenable: GlpiInventoryRepository.instance.totalAssets,
                builder: (context, assets, _) {
                  return ValueListenableBuilder(
                    valueListenable:
                        GlpiOfflineRepository.instance.pendingActions,
                    builder: (context, pending, _) {
                      final metrics = [
                        AppMetricCard(
                          label: 'Activos',
                          value: assets == 0 ? '—' : '$assets',
                          icon: Icons.inventory_2_outlined,
                          onTap: () => onNavigate(AppRoutes.inventory),
                        ),
                        AppMetricCard(
                          label: 'Usuarios',
                          value: loading ? '—' : '$users',
                          icon: Icons.people_outline,
                          onTap: () => onNavigate(AppRoutes.users),
                        ),
                        AppMetricCard(
                          label: 'Resguardos',
                          value: loading ? '—' : '$receipts',
                          icon: Icons.assignment_outlined,
                          onTap: () => onNavigate(AppRoutes.receipts),
                        ),
                        AppMetricCard(
                          label: 'Pendientes de sincronización',
                          value: '${pending.length}',
                          icon: Icons.cloud_upload_outlined,
                          tone: pending.isEmpty
                              ? AppStatusTone.success
                              : AppStatusTone.warning,
                          onTap: () => onNavigate(AppRoutes.appSettings),
                        ),
                      ];
                      return _ResponsiveGrid(
                        minItemWidth: 220,
                        childAspectRatio: 2.35,
                        children: metrics,
                      );
                    },
                  );
                },
              ),
              if (!loading && (overdue > 0 || dueSoon > 0)) ...[
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  onTap: () => onNavigate(AppRoutes.receipts),
                  child: Wrap(
                    spacing: AppSpacing.lg,
                    runSpacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Icon(Icons.schedule_outlined),
                      if (overdue > 0)
                        AppStatusChip(
                          label: '$overdue vencidos',
                          icon: Icons.error_outline,
                          tone: AppStatusTone.error,
                        ),
                      if (dueSoon > 0)
                        AppStatusChip(
                          label: '$dueSoon por vencer',
                          icon: Icons.warning_amber_outlined,
                          tone: AppStatusTone.warning,
                        ),
                      Text(
                        'Revisar resguardos',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              AppSectionHeader(
                title: 'Módulos',
                subtitle: roleLabel,
                trailing: IconButton(
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Actualizar dashboard',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _ResponsiveGrid(
                minItemWidth: 270,
                childAspectRatio: 2.8,
                children: [
                  AnimatedMenuItem(
                    title: 'Activos',
                    subtitle: 'Consultar y gestionar inventario',
                    icon: Icons.inventory_2_outlined,
                    onTap: () => onNavigate(AppRoutes.inventory),
                  ),
                  AnimatedMenuItem(
                    title: 'Usuarios',
                    subtitle: 'Directorio y perfiles de GLPI',
                    icon: Icons.people_outline,
                    onTap: () => onNavigate(AppRoutes.users),
                  ),
                  AnimatedMenuItem(
                    title: 'Resguardos',
                    subtitle: 'Asignaciones y documentos',
                    icon: Icons.assignment_outlined,
                    onTap: () => onNavigate(AppRoutes.receipts),
                  ),
                  AnimatedMenuItem(
                    title: 'Historial',
                    subtitle: 'Actividad y movimientos recientes',
                    icon: Icons.history_outlined,
                    onTap: () => onNavigate(AppRoutes.history),
                  ),
                  AnimatedMenuItem(
                    title: 'Configuración',
                    subtitle: 'Sesión, sincronización y preferencias',
                    icon: Icons.settings_outlined,
                    onTap: () => onNavigate(AppRoutes.appSettings),
                  ),
                  AnimatedMenuItem(
                    title: 'Nuevo usuario',
                    subtitle: canManageUsers
                        ? 'Registrar usuario'
                        : 'Acceso restringido',
                    icon: Icons.person_add_alt_outlined,
                    onTap: () => onNavigate(AppRoutes.newUser),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResponsiveGrid extends StatelessWidget {
  const _ResponsiveGrid({
    required this.children,
    required this.minItemWidth,
    required this.childAspectRatio,
  });

  final List<Widget> children;
  final double minItemWidth;
  final double childAspectRatio;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = (constraints.maxWidth / minItemWidth).floor().clamp(1, 4);
        return GridView.count(
          crossAxisCount: count,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AppSpacing.sm,
          crossAxisSpacing: AppSpacing.sm,
          childAspectRatio: childAspectRatio,
          children: children,
        );
      },
    );
  }
}

class _HomeNavigation extends StatelessWidget {
  const _HomeNavigation({
    required this.displayName,
    required this.roleLabel,
    required this.onNavigate,
    required this.onLogout,
  });

  final String displayName;
  final String roleLabel;
  final ValueChanged<String> onNavigate;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: AppRadius.mediumBorder,
                  ),
                  child: const Icon(
                    Icons.inventory_2_outlined,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'InventoryFront',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        'Gestión de activos',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.sm),
              children: [
                _NavigationItem(
                  icon: Icons.space_dashboard_outlined,
                  label: 'Dashboard',
                  selected: true,
                  onTap: () {},
                ),
                _NavigationItem(
                  icon: Icons.inventory_2_outlined,
                  label: 'Activos',
                  onTap: () => onNavigate(AppRoutes.inventory),
                ),
                _NavigationItem(
                  icon: Icons.people_outline,
                  label: 'Usuarios',
                  onTap: () => onNavigate(AppRoutes.users),
                ),
                _NavigationItem(
                  icon: Icons.assignment_outlined,
                  label: 'Resguardos',
                  onTap: () => onNavigate(AppRoutes.receipts),
                ),
                _NavigationItem(
                  icon: Icons.history_outlined,
                  label: 'Historial',
                  onTap: () => onNavigate(AppRoutes.history),
                ),
                _NavigationItem(
                  icon: Icons.sync_outlined,
                  label: 'Sincronización',
                  onTap: () => onNavigate(AppRoutes.appSettings),
                ),
                _NavigationItem(
                  icon: Icons.settings_outlined,
                  label: 'Configuración',
                  onTap: () => onNavigate(AppRoutes.appSettings),
                ),
              ],
            ),
          ),
          ValueListenableBuilder(
            valueListenable: GlpiOfflineRepository.instance.pendingActions,
            builder: (context, pending, _) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: AppStatusChip(
                label: pending.isEmpty
                    ? 'Sincronizado'
                    : '${pending.length} pendientes',
                icon: pending.isEmpty
                    ? Icons.cloud_done_outlined
                    : Icons.cloud_upload_outlined,
                tone: pending.isEmpty
                    ? AppStatusTone.success
                    : AppStatusTone.warning,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const Divider(),
          ListTile(
            leading: CircleAvatar(
              backgroundColor: scheme.primaryContainer,
              foregroundColor: scheme.primary,
              child: Text(
                displayName.isEmpty
                    ? '?'
                    : displayName.characters.first.toUpperCase(),
              ),
            ),
            title: Text(
              displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              roleLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              0,
              AppSpacing.sm,
              AppSpacing.md,
            ),
            child: OutlinedButton.icon(
              onPressed: onLogout,
              icon: const Icon(Icons.logout_outlined),
              label: const Text('Cerrar sesión'),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
      child: ListTile(
        selected: selected,
        selectedTileColor: scheme.primaryContainer,
        selectedColor: scheme.primary,
        leading: Icon(icon),
        title: Text(label),
        onTap: onTap,
      ),
    );
  }
}
