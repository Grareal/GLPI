import 'dart:async';

import 'package:flutter/material.dart';

import '../routes/app_routes.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_auth_service.dart';
import '../services/glpi_inventory_repository.dart';
import '../services/glpi_tickets_repository.dart';
import '../services/glpi_users_repository.dart';
import '../services/legacy_api_service.dart';
import '../themes/app_colors.dart';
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
    // Intentar mostrar caché inmediatamente (no bloquea la UI)
    try {
      final cachedUsers = await GlpiUsersRepository.instance.fetchUsers();
      final cachedResguardos = await GlpiTicketsRepository.instance
          .fetchResguardos();
      if (!mounted) return;
      setState(() {
        _users = cachedUsers.length;
        final resguardos = cachedResguardos.whereType<dynamic>().toList();
        _resguardos = resguardos.length;
        _overdueResguardos =
            resguardos.where((item) => item.isOverdue == true).length;
        _dueSoonResguardos =
            resguardos.where((item) => item.isDueSoon == true).length;
        _loading = false;
      });
    } catch (_) {
      // Sin caché aún — mostrar loading mientras refresca
    }

    // Refrescar desde API en segundo plano (no bloquea)
    unawaited(_refreshInBackground());
  }

  Future<void> _refreshInBackground() async {
    try {
      final results = await Future.wait([
        GlpiUsersRepository.instance.fetchUsers(forceRefresh: true),
        GlpiTicketsRepository.instance.fetchResguardos(forceRefresh: true),
      ]);
      if (!mounted) return;
      setState(() {
        _users = (results[0] as List).length;
        final resguardos = (results[1] as List).whereType<dynamic>().toList();
        _resguardos = resguardos.length;
        _overdueResguardos =
            resguardos.where((item) => item.isOverdue == true).length;
        _dueSoonResguardos =
            resguardos.where((item) => item.isDueSoon == true).length;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _navigateTo(String route) async {
    final result = await Navigator.of(context).pushNamed(route);
    if (result != null && mounted) {
      _loadDashboard();
    }
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar sesion'),
        content: const Text('Estas seguro de que deseas cerrar sesion?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final navigator = Navigator.of(this.context);
              await GlpiAuthService.instance.signOut();
              navigator.pushReplacementNamed(AppRoutes.login);
            },
            child: const Text(
              'Cerrar sesion',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dayOfWeek = _getDayOfWeek(now.weekday);
    final monthName = _getMonthName(now.month);
    final session = GlpiApiService.instance.session.value;

    if (session == null) {
      Future.microtask(() {
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed(AppRoutes.login);
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    final canManageUsers = session.canManageUsers || session.isSuperAdmin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel Principal'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDashboard,
            tooltip: 'Actualizar',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
            tooltip: 'Cerrar sesion',
          ),
        ],
      ),
      body: AnimatedBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Bienvenido de nuevo,',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                session.displayName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                session.roleLabel,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.82),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.2),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                                width: 2,
                              ),
                            ),
                            child: const Icon(
                              Icons.person,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '$dayOfWeek, $monthName ${now.day}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  session.activeEntityName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.calendar_today,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Opciones principales',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          ValueListenableBuilder<int>(
                            valueListenable:
                                GlpiInventoryRepository.instance.totalAssets,
                            builder: (context, count, _) {
                              return AppHeaderBadge(
                                icon: Icons.inventory_2_outlined,
                                label: count == 0
                                    ? 'Cargando...'
                                    : '$count activos',
                              );
                            },
                          ),
                          AppHeaderBadge(
                            icon: Icons.group_outlined,
                            label: _loading ? '...' : '$_users usuarios',
                          ),
                          AppHeaderBadge(
                            icon: Icons.assignment_outlined,
                            label: _loading ? '...' : '$_resguardos resguardos',
                          ),
                          AppHeaderBadge(
                            icon: Icons.warning_amber_outlined,
                            label: _loading
                                ? '...'
                                : '$_overdueResguardos vencidos',
                          ),
                          AppHeaderBadge(
                            icon: Icons.event_available_outlined,
                            label: _loading
                                ? '...'
                                : '$_dueSoonResguardos por vencer',
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        children: [
                          AnimatedMenuItem(
                            title: 'Nuevo Resguardo',
                            subtitle: 'Crear una nueva asignacion',
                            icon: Icons.receipt_long,
                            iconColor: Colors.white,
                            backgroundColor: const Color(0xFF26C6DA),
                            onTap: () => _navigateTo(AppRoutes.newReceipt),
                          ),
                          AnimatedMenuItem(
                            title: 'Usuarios',
                            subtitle: 'Gestionar usuarios',
                            icon: Icons.group,
                            iconColor: Colors.white,
                            backgroundColor: const Color(0xFFF59E42),
                            onTap: () => _navigateTo(AppRoutes.users),
                          ),
                          AnimatedMenuItem(
                            title: 'Resguardos',
                            subtitle: 'Ver todos los registros',
                            icon: Icons.storage,
                            iconColor: Colors.white,
                            backgroundColor: const Color(0xFF2C3E50),
                            onTap: () => _navigateTo(AppRoutes.receipts),
                          ),
                          AnimatedMenuItem(
                            title: 'Nuevo Usuario',
                            subtitle: canManageUsers
                                ? 'Agregar usuario'
                                : 'Acceso restringido',
                            icon: Icons.person_add,
                            iconColor: Colors.white,
                            backgroundColor: const Color(0xFF3D5A80),
                            onTap: () => _navigateTo(AppRoutes.newUser),
                          ),
                          AnimatedMenuItem(
                            title: 'Inventario',
                            subtitle: 'Gestionar inventario',
                            icon: Icons.inventory_2,
                            iconColor: Colors.white,
                            backgroundColor: const Color(0xFF5E7B8C),
                            onTap: () => _navigateTo(AppRoutes.inventory),
                          ),
                          AnimatedMenuItem(
                            title: 'Historial',
                            subtitle: 'Ver actividades',
                            icon: Icons.history,
                            iconColor: Colors.white,
                            backgroundColor: const Color(0xFF7B68A6),
                            onTap: () => _navigateTo(AppRoutes.history),
                          ),
                          AnimatedMenuItem(
                            title: 'Configuracion',
                            subtitle: 'Preferencias',
                            icon: Icons.settings,
                            iconColor: Colors.white,
                            backgroundColor: const Color(0xFF1D3557),
                            onTap: () => _navigateTo(AppRoutes.appSettings),
                          ),
                          AnimatedMenuItem(
                            title: 'Legacy ICS',
                            subtitle: 'Datos historicos',
                            icon: Icons.cloud_outlined,
                            iconColor: Colors.white,
                            backgroundColor: const Color(0xFF6B4C3B),
                            onTap: () => _navigateTo(AppRoutes.legacyHome),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      drawer: Drawer(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primaryBlue, AppColors.secondaryBlue],
            ),
          ),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primaryDark, AppColors.primaryBlue],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.2),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.person,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      session.displayName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      session.roleLabel,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _DrawerItem(
                icon: Icons.home,
                title: 'Inicio',
                onTap: () => Navigator.pop(context),
              ),
              _DrawerItem(
                icon: Icons.settings,
                title: 'Configuracion',
                onTap: () => _navigateTo(AppRoutes.appSettings),
              ),
              _DrawerItem(
                icon: Icons.cloud_outlined,
                title: 'Legacy ICS',
                onTap: () => _navigateTo(AppRoutes.legacyHome),
              ),
              const Divider(color: Colors.white24, height: 20),
              _DrawerItem(
                icon: Icons.logout,
                title: 'Cerrar sesion',
                onTap: () async {
                  final navigator = Navigator.of(context);
                  await GlpiAuthService.instance.signOut();
                  navigator.pushReplacementNamed(AppRoutes.login);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getDayOfWeek(int weekday) {
    const days = ['Lun', 'Mar', 'Mie', 'Jue', 'Vie', 'Sab', 'Dom'];
    return days[weekday - 1];
  }

  String _getMonthName(int month) {
    const months = [
      'Ene',
      'Feb',
      'Mar',
      'Abr',
      'May',
      'Jun',
      'Jul',
      'Ago',
      'Sep',
      'Oct',
      'Nov',
      'Dic',
    ];
    return months[month - 1];
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: Colors.white.withValues(alpha: 0.8)),
      title: Text(
        title,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.9),
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }
}
