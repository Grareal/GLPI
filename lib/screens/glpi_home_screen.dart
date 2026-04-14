import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../routes/app_routes.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_auth_service.dart';
import '../services/glpi_inventory_repository.dart';
import '../services/glpi_tickets_repository.dart';
import '../services/glpi_users_repository.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class GlpiHomeScreen extends StatefulWidget {
  const GlpiHomeScreen({super.key});

  @override
  State<GlpiHomeScreen> createState() => _GlpiHomeScreenState();
}

class _GlpiHomeScreenState extends State<GlpiHomeScreen> {
  bool _loading = true;
  String? _error;
  int _assets = 0;
  int _users = 0;
  int _resguardos = 0;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        GlpiInventoryRepository.instance.fetchAssets(),
        GlpiUsersRepository.instance.fetchUsers(),
        GlpiTicketsRepository.instance.fetchResguardos(),
      ]);

      if (!mounted) return;
      setState(() {
        _assets = (results[0] as List).length;
        _users = (results[1] as List).length;
        _resguardos = (results[2] as List).length;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _logout() async {
    await GlpiAuthService.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final session = GlpiApiService.instance.session.value;
    if (session == null) {
      Future.microtask(() {
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed(AppRoutes.login);
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    final features = <_HomeFeature>[
      _HomeFeature(
        title: 'Inventario',
        subtitle: 'Consulta y administra todos los activos',
        icon: Icons.inventory_2_outlined,
        color: const Color(0xFF0F6CAB),
        route: AppRoutes.inventory,
      ),
      _HomeFeature(
        title: 'Resguardos',
        subtitle: 'Busca por nombre, codigo o usuario',
        icon: Icons.assignment_ind_outlined,
        color: const Color(0xFF008C72),
        route: AppRoutes.receipts,
      ),
      _HomeFeature(
        title: 'Nuevo resguardo',
        subtitle: 'Asigna activos a usuarios desde GLPI',
        icon: Icons.note_add_outlined,
        color: const Color(0xFFBC6A00),
        route: AppRoutes.newReceipt,
        enabled: session.canManageReceipts || session.isSuperAdmin,
      ),
      _HomeFeature(
        title: 'Usuarios',
        subtitle: 'Consulta usuarios y sus datos de operacion',
        icon: Icons.groups_2_outlined,
        color: const Color(0xFF5A4FCF),
        route: AppRoutes.users,
      ),
      _HomeFeature(
        title: 'Nuevo usuario',
        subtitle: 'Solo super admin puede dar de alta',
        icon: Icons.person_add_alt_1_outlined,
        color: const Color(0xFFAA335C),
        route: AppRoutes.newUser,
        enabled: session.canManageUsers || session.isSuperAdmin,
      ),
      _HomeFeature(
        title: 'Historial',
        subtitle: 'Movimientos, cambios y responsables',
        icon: Icons.history_toggle_off_outlined,
        color: const Color(0xFF2C6B5E),
        route: AppRoutes.history,
      ),
      _HomeFeature(
        title: 'Configuracion',
        subtitle: 'Servidor, tokens, entidad y sesion',
        icon: Icons.settings_outlined,
        color: const Color(0xFF374151),
        route: AppRoutes.appSettings,
      ),
      _HomeFeature(
        title: 'Abyss Survivor',
        subtitle: 'Unico apartado arcade disponible',
        icon: Icons.sports_esports_outlined,
        color: const Color(0xFF1B1F3B),
        route: AppRoutes.survivorGame,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de gestion GLPI'),
        actions: [
          IconButton(
            onPressed: _loadDashboard,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
          ),
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesion',
          ),
        ],
      ),
      body: AnimatedBackground(
        child: RefreshIndicator(
          onRefresh: _loadDashboard,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AppHeroHeader(
                title: 'Gestion de activos y resguardos',
                subtitle:
                    '${session.displayName} inicio sesion como ${session.roleLabel} en ${session.activeEntityName}.',
                icon: Icons.hub_outlined,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  AppHeaderBadge(
                    icon: Icons.verified_user_outlined,
                    label: session.roleLabel,
                  ),
                  AppHeaderBadge(
                    icon: Icons.login_outlined,
                    label: session.loginName,
                  ),
                  AppHeaderBadge(
                    icon: Icons.route_outlined,
                    label: _authModeLabel(session.authMode),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (session.isSuperAdmin)
                const _StatusBanner(
                  icon: Icons.admin_panel_settings_outlined,
                  color: AppColors.success,
                  text:
                      'Tienes permisos de super admin para crear, editar y borrar usuarios, activos y resguardos.',
                )
              else
                _StatusBanner(
                  icon: Icons.manage_accounts_outlined,
                  color: AppColors.warning,
                  text:
                      'Tu perfil actual puede consultar informacion, pero las acciones administrativas dependen de los permisos GLPI del perfil ${session.profileName}.',
                ),
              const SizedBox(height: 18),
              _DashboardStrip(
                assets: _assets,
                users: _users,
                resguardos: _resguardos,
                loading: _loading,
              ),
              const SizedBox(height: 20),
              if (_error != null) ...[
                _StatusBanner(
                  icon: Icons.error_outline,
                  color: AppColors.error,
                  text: _error!,
                ),
                const SizedBox(height: 18),
              ],
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final crossAxisCount = width >= 1100
                      ? 4
                      : width >= 760
                      ? 3
                      : 2;

                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: features.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: width < 560 ? 1.04 : 1.12,
                    ),
                    itemBuilder: (context, index) {
                      final feature = features[index];
                      return _FeatureCard(
                        feature: feature,
                        onTap: feature.enabled
                            ? () async {
                                final result = await Navigator.of(
                                  context,
                                ).pushNamed(feature.route);
                                if (result != null) {
                                  await _loadDashboard();
                                }
                              }
                            : null,
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _authModeLabel(GlpiAuthMode authMode) {
    switch (authMode) {
      case GlpiAuthMode.credentials:
        return 'Credenciales';
      case GlpiAuthMode.serviceToken:
        return 'Token de servicio';
      case GlpiAuthMode.bootstrap:
        return 'Bootstrap pipe';
    }
  }
}

class _DashboardStrip extends StatelessWidget {
  const _DashboardStrip({
    required this.assets,
    required this.users,
    required this.resguardos,
    required this.loading,
  });

  final int assets;
  final int users;
  final int resguardos;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          _CounterTile(
            icon: Icons.inventory_2_outlined,
            label: 'Activos',
            value: loading ? '...' : '$assets',
          ),
          _DividerLine(),
          _CounterTile(
            icon: Icons.group_outlined,
            label: 'Usuarios',
            value: loading ? '...' : '$users',
          ),
          _DividerLine(),
          _CounterTile(
            icon: Icons.assignment_outlined,
            label: 'Resguardos',
            value: loading ? '...' : '$resguardos',
          ),
        ],
      ),
    );
  }
}

class _CounterTile extends StatelessWidget {
  const _CounterTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppColors.primaryBlue, size: 28),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(label),
        ],
      ),
    );
  }
}

class _DividerLine extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 74,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      color: AppColors.primaryBlue.withValues(alpha: 0.12),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.feature, this.onTap});

  final _HomeFeature feature;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [feature.color, feature.color.withValues(alpha: 0.82)],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(feature.icon, color: Colors.white, size: 28),
                  ),
                  const Spacer(),
                  if (!enabled)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Restringido',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Text(
                feature.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                feature.subtitle,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: enabled ? 0.88 : 0.70),
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: TextStyle(color: color, height: 1.45)),
          ),
        ],
      ),
    );
  }
}

class _HomeFeature {
  const _HomeFeature({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.route,
    this.enabled = true,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String route;
  final bool enabled;
}
