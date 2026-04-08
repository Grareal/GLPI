import 'package:flutter/material.dart';

import '../services/index.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  void _navigateTo(String route) {
    Navigator.of(context).pushNamed(route);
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
              await AuthService.instance.logout();
              navigator.pushReplacementNamed('/login');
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
    final userName = AuthService.instance.getCurrentUser() ?? 'Jose Diaz';
    final showGame = AuthService.instance.isEasterEggUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel Principal'),
        centerTitle: true,
        actions: [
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
                                userName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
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
                            const Icon(
                              Icons.calendar_today,
                              color: Colors.white,
                              size: 14,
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
                            subtitle: 'Crear un nuevo resguardo',
                            icon: Icons.receipt_long,
                            iconColor: Colors.white,
                            backgroundColor: const Color(0xFF26C6DA),
                            onTap: () => _navigateTo('/new_receipt'),
                          ),
                          AnimatedMenuItem(
                            title: 'Usuarios',
                            subtitle: 'Gestionar usuarios',
                            icon: Icons.group,
                            iconColor: Colors.white,
                            backgroundColor: const Color(0xFFF59E42),
                            onTap: () => _navigateTo('/users'),
                          ),
                          AnimatedMenuItem(
                            title: 'Resguardos',
                            subtitle: 'Ver todos los resguardos',
                            icon: Icons.storage,
                            iconColor: Colors.white,
                            backgroundColor: const Color(0xFF2C3E50),
                            onTap: () => _navigateTo('/receipts'),
                          ),
                          AnimatedMenuItem(
                            title: 'Nuevo Usuario',
                            subtitle: 'Agregar usuario',
                            icon: Icons.person_add,
                            iconColor: Colors.white,
                            backgroundColor: const Color(0xFF3D5A80),
                            onTap: () => _navigateTo('/new_user'),
                          ),
                          AnimatedMenuItem(
                            title: 'Inventario',
                            subtitle: 'Gestionar inventario',
                            icon: Icons.inventory_2,
                            iconColor: Colors.white,
                            backgroundColor: const Color(0xFF5E7B8C),
                            onTap: () => _navigateTo('/inventory'),
                          ),
                          AnimatedMenuItem(
                            title: 'Historial',
                            subtitle: 'Ver actividades',
                            icon: Icons.history,
                            iconColor: Colors.white,
                            backgroundColor: const Color(0xFF7B68A6),
                            onTap: () => _navigateTo('/history'),
                          ),
                          if (showGame)
                            AnimatedMenuItem(
                              title: 'Abyss Survivor',
                              subtitle: 'Roguelite top-down',
                              icon: Icons.auto_awesome_motion_rounded,
                              iconColor: Colors.white,
                              backgroundColor: const Color(0xFF1D3557),
                              onTap: () => _navigateTo('/survivor_game'),
                            ),
                          if (showGame)
                            AnimatedMenuItem(
                              title: 'Zona Arcade',
                              subtitle: 'Minijuego secreto',
                              icon: Icons.sports_esports,
                              iconColor: Colors.white,
                              backgroundColor: const Color(0xFFE44D8C),
                              onTap: () => _navigateTo('/secret_game'),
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
              colors: [
                AppColors.primaryBlue,
                AppColors.secondaryBlue,
              ],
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
                    colors: [
                      AppColors.primaryDark,
                      AppColors.primaryBlue,
                    ],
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
                        border: Border.all(
                          color: Colors.white,
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.person,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      userName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      showGame ? 'Usuario especial' : 'Administrador',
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
                onTap: () => _navigateTo('/settings'),
              ),
              if (showGame)
                _DrawerItem(
                  icon: Icons.auto_awesome_motion_rounded,
                  title: 'Abyss Survivor',
                  onTap: () => _navigateTo('/survivor_game'),
                ),
              if (showGame)
                _DrawerItem(
                  icon: Icons.videogame_asset_rounded,
                  title: 'Zona Arcade',
                  onTap: () => _navigateTo('/secret_game'),
                ),
              const Divider(color: Colors.white24, height: 20),
              _DrawerItem(
                icon: Icons.logout,
                title: 'Cerrar sesion',
                onTap: () async {
                  final navigator = Navigator.of(context);
                  await AuthService.instance.logout();
                  navigator.pushReplacementNamed('/login');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getDayOfWeek(int weekday) {
    const days = [
      'Lun',
      'Mar',
      'Mie',
      'Jue',
      'Vie',
      'Sab',
      'Dom',
    ];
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
