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
      'icon': Icons.receipt_long,
      'color': const Color(0xFF26C6DA),
    },
    {
      'timestamp': '02/04/2024 13:15',
      'user': 'Maria Lopez',
      'action': 'Actualizar Inventario',
      'details': 'Laptop HP',
      'icon': Icons.edit,
      'color': const Color(0xFFF59E42),
    },
    {
      'timestamp': '02/04/2024 11:50',
      'user': 'Admin',
      'action': 'Crear Usuario',
      'details': 'Juan Martinez',
      'icon': Icons.person_add,
      'color': const Color(0xFF3D5A80),
    },
    {
      'timestamp': '01/04/2024 10:20',
      'user': 'Jose Diaz',
      'action': 'Eliminar Item',
      'details': 'Mouse viejo',
      'icon': Icons.delete,
      'color': AppColors.error,
    },
    {
      'timestamp': '01/04/2024 09:45',
      'user': 'Carlos Gutierrez',
      'action': 'Actualizar Usuario',
      'details': 'EQ-0004',
      'icon': Icons.edit_attributes,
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
    final query = _searchController.text.toLowerCase();
    setState(() {
      filteredHistory = history.where((item) {
        final matchesUser = item['user'].toLowerCase().contains(query);
        final matchesAction = item['action'].toLowerCase().contains(query);
        final matchesDetails = item['details'].toLowerCase().contains(query);
        return matchesUser || matchesAction || matchesDetails;
      }).toList();
    });
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Cerrar Sesión'),
        content: const Text('¿Estás seguro de que deseas cerrar sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushReplacementNamed(context, '/login');
            },
            child: const Text(
              'Cerrar Sesión',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
            tooltip: 'Cerrar sesión',
          ),
        ],
      ),
      body: AnimatedBackground(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Buscador
                CustomTextField(
                  label: 'Buscar en historial',
                  hint: 'Usuario, acción o detalles...',
                  controller: _searchController,
                  prefixIcon: Icons.search,
                  onChanged: (_) => _filterHistory(),
                ),
                const SizedBox(height: 24),

                // Lista de historial
                if (filteredHistory.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      'No se encontraron actividades',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 16,
                      ),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredHistory.length,
                    itemBuilder: (context, index) {
                      final item = filteredHistory[index];

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: Colors.white,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                // Icono de acción
                                Container(
                                  width: 50,
                                  height: 50,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: (item['color'] as Color?)?.withOpacity(0.2) ??
                                        AppColors.primaryBlue.withOpacity(0.2),
                                  ),
                                  child: Icon(
                                    item['icon'],
                                    color: item['color'] ?? AppColors.primaryBlue,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                // Información
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item['action'],
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        item['details'],
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.mediumText,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Text(
                                            item['user'],
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey[600],
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(4),
                                              color: Colors.grey[200],
                                            ),
                                            child: Text(
                                              item['timestamp'],
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: Colors.grey[600],
                                              ),
                                            ),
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
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
