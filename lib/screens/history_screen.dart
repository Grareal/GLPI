import 'package:flutter/material.dart';

import '../themes/app_colors.dart';
import '../widgets/index.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late TextEditingController _searchController;

  final List<Map<String, dynamic>> history = [
    {
      'timestamp': '02/04/2024 14:30',
      'user': 'Jose Diaz',
      'action': 'Crear Resguardo',
      'details': 'RES-2024-001',
      'description': 'Se genero un nuevo resguardo para el usuario EQ-0001.',
      'module': 'Resguardos',
      'icon': Icons.receipt_long_outlined,
      'color': const Color(0xFF26C6DA),
    },
    {
      'timestamp': '02/04/2024 13:15',
      'user': 'Maria Lopez',
      'action': 'Actualizar Inventario',
      'details': 'Laptop HP ProBook',
      'description': 'Se ajusto la existencia y ubicacion del articulo.',
      'module': 'Inventario',
      'icon': Icons.inventory_2_outlined,
      'color': const Color(0xFFF59E42),
    },
    {
      'timestamp': '02/04/2024 11:50',
      'user': 'Admin',
      'action': 'Crear Usuario',
      'details': 'Juan Martinez',
      'description': 'Alta de colaborador para el area de operaciones.',
      'module': 'Usuarios',
      'icon': Icons.person_add_alt_1_outlined,
      'color': const Color(0xFF3D5A80),
    },
    {
      'timestamp': '01/04/2024 10:20',
      'user': 'Jose Diaz',
      'action': 'Eliminar Item',
      'details': 'Mouse viejo',
      'description': 'Articulo removido por baja definitiva de inventario.',
      'module': 'Inventario',
      'icon': Icons.delete_outline,
      'color': AppColors.error,
    },
    {
      'timestamp': '01/04/2024 09:45',
      'user': 'Carlos Gutierrez',
      'action': 'Actualizar Usuario',
      'details': 'EQ-0004',
      'description': 'Se modifico la razon social y puesto del usuario.',
      'module': 'Usuarios',
      'icon': Icons.manage_accounts_outlined,
      'color': const Color(0xFF7B68A6),
    },
  ];

  late List<Map<String, dynamic>> filteredHistory;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    filteredHistory = history;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterHistory() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      filteredHistory = history.where((item) {
        final matchesUser = item['user'].toString().toLowerCase().contains(query);
        final matchesAction = item['action'].toString().toLowerCase().contains(query);
        final matchesDetails =
            item['details'].toString().toLowerCase().contains(query);
        final matchesModule =
            item['module'].toString().toLowerCase().contains(query);
        return query.isEmpty ||
            matchesUser ||
            matchesAction ||
            matchesDetails ||
            matchesModule;
      }).toList();
    });
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar Sesion'),
        content: const Text('Estas seguro de que deseas cerrar sesion?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushReplacementNamed(this.context, '/login');
            },
            child: const Text(
              'Cerrar Sesion',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final receiptsActions = history
        .where((item) => item['module'].toString().toLowerCase() == 'resguardos')
        .length;
    final inventoryActions = history
        .where((item) => item['module'].toString().toLowerCase() == 'inventario')
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
            tooltip: 'Cerrar sesion',
          ),
        ],
      ),
      body: AnimatedBackground(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopBanner(),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _HistoryBadge(
                      icon: Icons.history_toggle_off,
                      label: '${history.length} movimientos',
                    ),
                    _HistoryBadge(
                      icon: Icons.receipt_long_outlined,
                      label: '$receiptsActions resguardos',
                    ),
                    _HistoryBadge(
                      icon: Icons.inventory_2_outlined,
                      label: '$inventoryActions inventario',
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                CustomTextField(
                  label: 'Buscar en historial',
                  hint: 'Usuario, accion, modulo o detalle...',
                  controller: _searchController,
                  prefixIcon: Icons.search,
                  onChanged: (_) => _filterHistory(),
                ),
                const SizedBox(height: 24),
                if (filteredHistory.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.history_outlined,
                          size: 42,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No se encontraron actividades',
                          style: TextStyle(
                            color: Theme.of(context).textTheme.bodyMedium?.color,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...filteredHistory.map((item) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _HistoryCard(item: item),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBanner() {
    return const AppHeroHeader(
      title: 'Bitacora del sistema',
      subtitle:
          'El historial sirve para saber que paso en la app, quien lo hizo y en que momento se realizo.',
      icon: Icons.history_toggle_off,
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final Map<String, dynamic> item;

  const _HistoryCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final color = item['color'] as Color? ?? AppColors.primaryBlue;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: color.withValues(alpha: 0.15),
              ),
              child: Icon(
                item['icon'],
                color: color,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item['action'],
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Theme.of(context).textTheme.titleLarge?.color,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          item['module'],
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item['details'],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item['description'],
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).textTheme.bodyMedium?.color,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      _HistoryMetaItem(label: 'Usuario', value: item['user']),
                      _HistoryMetaItem(label: 'Fecha', value: item['timestamp']),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HistoryBadge({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.primaryBlue.withValues(alpha: 0.28)
            : AppColors.primaryBlue,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withValues(alpha: isDark ? 0.22 : 0.35),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(
          color: isDark
              ? AppColors.primaryBlue.withValues(alpha: 0.50)
              : Colors.white.withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 7),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryMetaItem extends StatelessWidget {
  final String label;
  final String value;

  const _HistoryMetaItem({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontSize: 11,
          color: Theme.of(context).textTheme.bodyMedium?.color,
        ),
        children: [
          TextSpan(
            text: '$label: ',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).textTheme.bodyLarge?.color,
            ),
          ),
          TextSpan(text: value),
        ],
      ),
    );
  }
}
