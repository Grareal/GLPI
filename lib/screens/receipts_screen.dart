import 'package:flutter/material.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class ReceiptsScreen extends StatefulWidget {
  const ReceiptsScreen({super.key});

  @override
  State<ReceiptsScreen> createState() => _ReceiptsScreenState();
}

class _ReceiptsScreenState extends State<ReceiptsScreen> {
  late TextEditingController _searchController;

  final List<Map<String, dynamic>> receipts = [
    {
      'id': 'RES-2024-001',
      'user': 'Jose Diaz',
      'userID': 'EQ-0001',
      'date': '01/04/2024',
      'items': 5,
      'status': 'Completado',
      'department': 'Sistemas',
    },
    {
      'id': 'RES-2024-002',
      'user': 'Maria Lopez',
      'userID': 'EQ-0002',
      'date': '30/03/2024',
      'items': 3,
      'status': 'Pendiente',
      'department': 'Recursos Humanos',
    },
    {
      'id': 'RES-2024-003',
      'user': 'Juan Martinez',
      'userID': 'EQ-0003',
      'date': '28/03/2024',
      'items': 7,
      'status': 'Completado',
      'department': 'Operaciones',
    },
    {
      'id': 'RES-2024-004',
      'user': 'Carlos Gutierrez',
      'userID': 'EQ-0004',
      'date': '25/03/2024',
      'items': 4,
      'status': 'Completado',
      'department': 'Finanzas',
    },
  ];

  late List<Map<String, dynamic>> filteredReceipts;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    filteredReceipts = receipts;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterReceipts() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      filteredReceipts = receipts.where((receipt) {
        final matchesID = receipt['id'].toLowerCase().contains(query);
        final matchesUser = receipt['user'].toLowerCase().contains(query);
        final matchesUserID = receipt['userID'].toLowerCase().contains(query);
        return matchesID || matchesUser || matchesUserID;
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
        title: const Text('Resguardos'),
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
                  label: 'No. Empleado/Nombre',
                  hint: 'Buscar resguardo...',
                  controller: _searchController,
                  prefixIcon: Icons.search,
                  onChanged: (_) => _filterReceipts(),
                ),
                const SizedBox(height: 24),

                // Lista de resguardos
                if (filteredReceipts.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      'No se encontraron resguardos',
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
                    itemCount: filteredReceipts.length,
                    itemBuilder: (context, index) {
                      final receipt = filteredReceipts[index];
                      final isCompleted = receipt['status'] == 'Completado';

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
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Encabezado
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            receipt['id'],
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            receipt['user'],
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.mediumText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius:
                                            BorderRadius.circular(6),
                                        color: isCompleted
                                            ? AppColors.success.withOpacity(0.2)
                                            : AppColors.warning
                                                .withOpacity(0.2),
                                      ),
                                      child: Text(
                                        receipt['status'],
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: isCompleted
                                              ? AppColors.success
                                              : AppColors.warning,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Divider(height: 1),
                                const SizedBox(height: 12),
                                // Información adicional
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'ID Empleado',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.grey[500],
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          receipt['userID'],
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Fecha',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.grey[500],
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          receipt['date'],
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          'Items',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.grey[500],
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${receipt['items']}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primaryBlue,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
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
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, '/new_receipt'),
        backgroundColor: AppColors.primaryBlue,
        child: const Icon(Icons.add),
      ),
    );
  }
}
