import 'package:flutter/material.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  late TextEditingController _searchControllerID;
  late TextEditingController _searchControllerName;

  final List<Map<String, dynamic>> users = [
    {
      'id': 'EQ-0001',
      'name': 'Jose Diaz',
      'email': 'jose@example.com',
      'department': 'Sistemas',
      'position': 'Gerente',
      'socialReason': 'Empresa A',
      'receipts': [
        {
          'id': 'RES-2024-001',
          'date': '01/04/2024',
          'status': 'activo',
          'items': 5,
        }
      ],
    },
    {
      'id': 'EQ-0002',
      'name': 'Maria Lopez',
      'email': 'maria@example.com',
      'department': 'Recursos Humanos',
      'position': 'Coordinadora',
      'socialReason': 'Empresa B',
      'receipts': [
        {
          'id': 'RES-2024-002',
          'date': '30/03/2024',
          'status': 'pendiente',
          'items': 3,
        }
      ],
    },
    {
      'id': 'EQ-0003',
      'name': 'Juan Martinez',
      'email': 'juan@example.com',
      'department': 'Operaciones',
      'position': 'Supervisor',
      'socialReason': 'Empresa C',
      'receipts': [
        {
          'id': 'RES-2024-003',
          'date': '28/03/2024',
          'status': 'activo',
          'items': 7,
        }
      ],
    },
  ];

  late List<Map<String, dynamic>> filteredUsers;

  @override
  void initState() {
    super.initState();
    _searchControllerID = TextEditingController();
    _searchControllerName = TextEditingController();
    filteredUsers = users;
  }

  @override
  void dispose() {
    _searchControllerID.dispose();
    _searchControllerName.dispose();
    super.dispose();
  }

  void _filterUsers() {
    final idQuery = _searchControllerID.text.toLowerCase();
    final nameQuery = _searchControllerName.text.toLowerCase();

    setState(() {
      filteredUsers = users.where((user) {
        final matchesID = user['id'].toString().toLowerCase().contains(idQuery);
        final matchesName = user['name'].toString().toLowerCase().contains(nameQuery);
        return (idQuery.isEmpty || matchesID) &&
            (nameQuery.isEmpty || matchesName);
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
        title: const Text('Usuarios'),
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
                // Buscador por ID
                CustomTextField(
                  label: 'No. ID/Nombre',
                  hint: 'Buscar por ID...',
                  controller: _searchControllerID,
                  prefixIcon: Icons.search,
                  onChanged: (_) => _filterUsers(),
                ),
                const SizedBox(height: 16),

                // Buscador por Nombre
                CustomTextField(
                  label: 'Usuarios',
                  hint: 'Buscar por nombre...',
                  controller: _searchControllerName,
                  prefixIcon: Icons.person_search,
                  onChanged: (_) => _filterUsers(),
                ),
                const SizedBox(height: 24),

                // Lista de usuarios
                if (filteredUsers.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      'No se encontraron usuarios',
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
                    itemCount: filteredUsers.length,
                    itemBuilder: (context, index) {
                      final user = filteredUsers[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _UserCard(user: user),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, '/new_user'),
        backgroundColor: AppColors.primaryBlue,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _UserCard extends StatefulWidget {
  final Map<String, dynamic> user;

  const _UserCard({required this.user});

  @override
  State<_UserCard> createState() => _UserCardState();
}

class _UserCardState extends State<_UserCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryBlue.withOpacity(0.2),
              ),
              child: const Icon(
                Icons.person,
                color: AppColors.primaryBlue,
              ),
            ),
            title: Text(
              widget.user['name'],
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            subtitle: Text(
              widget.user['id'],
              style: TextStyle(
                fontSize: 12,
                color: AppColors.primaryBlue,
              ),
            ),
            trailing: IconButton(
              icon: Icon(
                _isExpanded ? Icons.expand_less : Icons.expand_more,
              ),
              onPressed: () {
                setState(() => _isExpanded = !_isExpanded);
              },
            ),
            onTap: () {
              setState(() => _isExpanded = !_isExpanded);
            },
          ),
          if (_isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(),
                  const SizedBox(height: 12),
                  _InfoRow('Email:', widget.user['email']),
                  _InfoRow('Departamento:', widget.user['department']),
                  _InfoRow('Puesto:', widget.user['position']),
                  _InfoRow('Razón Social:', widget.user['socialReason']),
                  const SizedBox(height: 12),
                  Text(
                    'Resguardos:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...?widget.user['receipts']?.map<Widget>((receipt) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.grey[100],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    receipt['id'],
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    receipt['date'],
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                color: receipt['status'] == 'activo'
                                    ? AppColors.success.withOpacity(0.2)
                                    : AppColors.warning.withOpacity(0.2),
                              ),
                              child: Text(
                                receipt['status'],
                                style: TextStyle(
                                  fontSize: 10,
                                  color: receipt['status'] == 'activo'
                                      ? AppColors.success
                                      : AppColors.warning,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList() ?? [],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.darkText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
