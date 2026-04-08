import 'package:flutter/material.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  late TextEditingController _searchController;

  final List<Map<String, dynamic>> users = [
    {
      'id': 'EQ-55021',
      'name': 'Jose Diaz',
      'email': 'jose@example.com',
      'department': 'Sistemas',
      'position': 'Gerente',
      'socialReason': 'Empresa A',
      'receipts': [
        {
          'folio': 'RES-2024-001',
          'archivo': 'ARCH-001',
          'descripcion': 'Laptop Dell Latitude 5440',
          'empresaTitular': 'Empresa A',
          'noSerie': 'DL5440-88921',
          'noInterno': 'INT-1001',
          'estatus': 'Activo',
          'fechaResguardo': '01/04/2024',
          'observaciones': 'Equipo asignado para actividades administrativas.',
          'tipoMovimiento': 'Asignacion',
          'fechaDevolucion': 'Pendiente',
          'tipoPrestamo': 'Interno',
          'usuarioAlta': 'Administrador TI',
        },
        {
          'folio': 'RES-2024-015',
          'archivo': 'ARCH-002',
          'descripcion': 'Monitor Samsung 24"',
          'empresaTitular': 'Empresa A',
          'noSerie': 'SMS24-44321',
          'noInterno': 'INT-1002',
          'estatus': 'Activo',
          'fechaResguardo': '12/04/2024',
          'observaciones': 'Monitor adicional para estacion de trabajo.',
          'tipoMovimiento': 'Prestamo',
          'fechaDevolucion': '30/12/2026',
          'tipoPrestamo': 'Temporal',
          'usuarioAlta': 'Soporte Sistemas',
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
          'folio': 'RES-2024-002',
          'archivo': 'ARCH-101',
          'descripcion': 'iPhone 14',
          'empresaTitular': 'Empresa B',
          'noSerie': 'APL-IP14-9901',
          'noInterno': 'INT-2010',
          'estatus': 'Pendiente',
          'fechaResguardo': '30/03/2024',
          'observaciones': 'Pendiente de firma fisica del resguardo.',
          'tipoMovimiento': 'Asignacion',
          'fechaDevolucion': 'N/A',
          'tipoPrestamo': 'Permanente',
          'usuarioAlta': 'Capital Humano',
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
          'folio': 'RES-2024-003',
          'archivo': 'ARCH-220',
          'descripcion': 'Radio de comunicacion Motorola',
          'empresaTitular': 'Empresa C',
          'noSerie': 'MTR-77882',
          'noInterno': 'INT-3050',
          'estatus': 'Activo',
          'fechaResguardo': '28/03/2024',
          'observaciones': 'Uso en operacion de planta turno nocturno.',
          'tipoMovimiento': 'Prestamo',
          'fechaDevolucion': '15/05/2026',
          'tipoPrestamo': 'Operativo',
          'usuarioAlta': 'Operaciones',
        },
        {
          'folio': 'RES-2024-009',
          'archivo': 'ARCH-224',
          'descripcion': 'Tableta Samsung Galaxy Tab',
          'empresaTitular': 'Empresa C',
          'noSerie': 'SGT-55410',
          'noInterno': 'INT-3054',
          'estatus': 'Devuelto',
          'fechaResguardo': '05/02/2024',
          'observaciones': 'Equipo regresado en buenas condiciones.',
          'tipoMovimiento': 'Devolucion',
          'fechaDevolucion': '20/03/2024',
          'tipoPrestamo': 'Temporal',
          'usuarioAlta': 'Operaciones',
        }
      ],
    },
  ];

  late List<Map<String, dynamic>> filteredUsers;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    filteredUsers = users;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterUsers() {
    final query = _searchController.text.toLowerCase().trim();

    setState(() {
      filteredUsers = users.where((user) {
        final matchesID = user['id'].toString().toLowerCase().contains(query);
        final matchesName = user['name'].toString().toLowerCase().contains(
          query,
        );
        return query.isEmpty || matchesID || matchesName;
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuarios'),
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
                AppHeroHeader(
                  title: 'Gestion de usuarios',
                  subtitle:
                      'Administra los colaboradores, sus resguardos activos y el equipo asignado.',
                  icon: Icons.people_alt_outlined,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _UsersBadge(
                      icon: Icons.people_outline,
                      label: '${users.length} usuarios',
                    ),
                    _UsersBadge(
                      icon: Icons.assignment_outlined,
                      label:
                          '${users.fold<int>(0, (sum, u) => sum + (u['receipts'] as List).length)} resguardos',
                    ),
                    _UsersBadge(
                      icon: Icons.domain_outlined,
                      label:
                          '${users.map((u) => u['socialReason']).toSet().length} empresas',
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                CustomTextField(
                  label: 'No. ID / Nombre',
                  hint: 'Buscar por No. ID, nombre o departamento...',
                  controller: _searchController,
                  prefixIcon: Icons.search,
                  onChanged: (_) => _filterUsers(),
                ),
                const SizedBox(height: 24),
                if (filteredUsers.isEmpty)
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
                          Icons.people_outline,
                          size: 42,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No se encontraron usuarios',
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
        heroTag: 'usersFab',
        onPressed: () => Navigator.pushNamed(context, '/new_user'),
        backgroundColor: AppColors.primaryBlue,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _UsersBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _UsersBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withValues(alpha: 0.35),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 15),
          const SizedBox(width: 6),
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

class _UserCard extends StatefulWidget {
  final Map<String, dynamic> user;

  const _UserCard({required this.user});

  @override
  State<_UserCard> createState() => _UserCardState();
}

class _UserCardState extends State<_UserCard> {
  bool _isExpanded = false;

  List<Map<String, dynamic>> get _receipts {
    final receipts = widget.user['receipts'];
    if (receipts is List) {
      return receipts.whereType<Map<String, dynamic>>().toList();
    }
    return [];
  }

  void _showReceiptDetails(Map<String, dynamic> receipt) {
    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 640),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: Theme.of(dialogContext).dialogTheme.backgroundColor ??
                  Theme.of(dialogContext).cardColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 28,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 20, 12, 20),
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primaryBlue,
                        AppColors.primaryBlue.withValues(alpha: 0.78),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.description_outlined,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              receipt['folio']?.toString() ??
                                  'Detalle de resguardo',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              receipt['descripcion']?.toString() ?? '',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.88),
                              ),
                            ),
                            const SizedBox(height: 10),
                            _buildStatusChip(
                              receipt['estatus']?.toString() ?? '',
                              isLight: true,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                    child: Column(
                      children: [
                        _DetailSection(
                          title: 'Informacion general',
                          icon: Icons.inventory_2_outlined,
                          children: [
                            _InfoRow(
                              'Folio:',
                              receipt['folio']?.toString() ?? '',
                            ),
                            _InfoRow(
                              'Archivo:',
                              receipt['archivo']?.toString() ?? '',
                            ),
                            _InfoRow(
                              'Descripcion Art.:',
                              receipt['descripcion']?.toString() ?? '',
                            ),
                            _InfoRow(
                              'Empresa Titular:',
                              receipt['empresaTitular']?.toString() ?? '',
                            ),
                            _InfoRow(
                              'No. Serie:',
                              receipt['noSerie']?.toString() ?? '',
                            ),
                            _InfoRow(
                              'No. Interno:',
                              receipt['noInterno']?.toString() ?? '',
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _DetailSection(
                          title: 'Seguimiento',
                          icon: Icons.history_toggle_off,
                          children: [
                            _InfoRow(
                              'Estatus:',
                              receipt['estatus']?.toString() ?? '',
                            ),
                            _InfoRow(
                              'Fecha Resguardo:',
                              receipt['fechaResguardo']?.toString() ?? '',
                            ),
                            _InfoRow(
                              'Tipo Movimiento:',
                              receipt['tipoMovimiento']?.toString() ?? '',
                            ),
                            _InfoRow(
                              'Fecha Devolucion:',
                              receipt['fechaDevolucion']?.toString() ?? '',
                            ),
                            _InfoRow(
                              'Tipo Prestamo:',
                              receipt['tipoPrestamo']?.toString() ?? '',
                            ),
                            _InfoRow(
                              'Usuario Alta:',
                              receipt['usuarioAlta']?.toString() ?? '',
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _DetailSection(
                          title: 'Observaciones',
                          icon: Icons.sticky_note_2_outlined,
                          children: [
                            _InfoRow(
                              'Detalle:',
                              receipt['observaciones']?.toString() ?? '',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  decoration: BoxDecoration(
                    color: Theme.of(dialogContext).brightness == Brightness.dark
                        ? const Color(0xFF121A27)
                        : Colors.grey[50],
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(24),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {},
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(
                              color: AppColors.primaryBlue.withValues(alpha: 0.35),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.visibility_outlined),
                          label: const Text('Visualizar documento'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(dialogContext);
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (!mounted) return;
                              _showEditReceiptModal(receipt);
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Editar'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showEditReceiptModal(Map<String, dynamic> receipt) async {
    final descripcionController = TextEditingController(
      text: receipt['descripcion']?.toString() ?? '',
    );
    final archivoController = TextEditingController(
      text: receipt['archivo']?.toString() ?? '',
    );
    final serieController = TextEditingController(
      text: receipt['noSerie']?.toString() ?? '',
    );
    final internoController = TextEditingController(
      text: receipt['noInterno']?.toString() ?? '',
    );
    final empresaController = TextEditingController(
      text: receipt['empresaTitular']?.toString() ?? '',
    );
    final observacionesController = TextEditingController(
      text: receipt['observaciones']?.toString() ?? '',
    );

    final updatedReceipt = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720, maxHeight: 680),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: Theme.of(dialogContext).dialogTheme.backgroundColor ??
                  Theme.of(dialogContext).cardColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 28,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 20, 12, 20),
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primaryBlue,
                        AppColors.secondaryBlue.withValues(alpha: 0.92),
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.edit_note_rounded, color: Colors.white),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Editar resguardo del usuario',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Actualiza la informacion del articulo y del resguardo asignado.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        CustomTextField(
                          label: 'Descripcion del articulo',
                          hint: 'Descripcion',
                          controller: descripcionController,
                          prefixIcon: Icons.inventory_2_outlined,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'Archivo',
                          hint: 'Archivo',
                          controller: archivoController,
                          prefixIcon: Icons.attach_file_outlined,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'No. Serie',
                          hint: 'No. Serie',
                          controller: serieController,
                          prefixIcon: Icons.qr_code_2_outlined,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'No. Interno',
                          hint: 'No. Interno',
                          controller: internoController,
                          prefixIcon: Icons.badge_outlined,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'Empresa titular',
                          hint: 'Empresa titular',
                          controller: empresaController,
                          prefixIcon: Icons.domain_outlined,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'Observaciones',
                          hint: 'Observaciones',
                          controller: observacionesController,
                          prefixIcon: Icons.sticky_note_2_outlined,
                          lines: 3,
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  decoration: BoxDecoration(
                    color: Theme.of(dialogContext).brightness == Brightness.dark
                        ? const Color(0xFF121A27)
                        : Colors.grey[50],
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(24),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text('Cancelar'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: CustomButton(
                          label: 'Guardar cambios',
                          icon: Icons.save_outlined,
                          borderRadius: 14,
                          onPressed: () {
                            Navigator.pop(dialogContext, {
                              'descripcion': descripcionController.text,
                              'archivo': archivoController.text,
                              'noSerie': serieController.text,
                              'noInterno': internoController.text,
                              'empresaTitular': empresaController.text,
                              'observaciones': observacionesController.text,
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (!mounted || updatedReceipt == null) return;

    setState(() {
      receipt.addAll(updatedReceipt);
    });
  }

  Widget _buildStatusChip(String status, {bool isLight = false}) {
    final normalizedStatus = status.toLowerCase();
    Color backgroundColor = AppColors.warning.withValues(alpha: 0.2);
    Color textColor = AppColors.warning;

    if (normalizedStatus == 'activo') {
      backgroundColor = AppColors.success.withValues(alpha: 0.2);
      textColor = AppColors.success;
    } else if (normalizedStatus == 'devuelto') {
      backgroundColor = AppColors.primaryBlue.withValues(alpha: 0.15);
      textColor = AppColors.primaryBlue;
    }

    if (isLight) {
      backgroundColor = Colors.white.withValues(alpha: 0.18);
      textColor = Colors.white;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: backgroundColor,
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 10,
          color: textColor,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.1),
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
                color: AppColors.primaryBlue.withValues(alpha: 0.2),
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
              style: const TextStyle(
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
                  _InfoRow('Razon Social:', widget.user['socialReason']),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        'Resguardos:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).textTheme.bodyMedium?.color,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_receipts.length}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ..._receipts.map((receipt) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: isDark
                              ? const Color(0xFF111826)
                              : Colors.grey[100],
                          border: Border.all(
                            color: AppColors.primaryBlue.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        receipt['folio']?.toString() ?? '',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context).textTheme.bodyMedium?.color,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        receipt['descripcion']?.toString() ?? '',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Theme.of(context).textTheme.bodySmall?.color,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _buildStatusChip(
                                  receipt['estatus']?.toString() ?? '',
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 12,
                              runSpacing: 6,
                              children: [
                                _ReceiptMetaItem(
                                  label: 'Archivo',
                                  value: receipt['archivo']?.toString() ?? '',
                                ),
                                _ReceiptMetaItem(
                                  label: 'No. Serie',
                                  value: receipt['noSerie']?.toString() ?? '',
                                ),
                                _ReceiptMetaItem(
                                  label: 'Fecha',
                                  value: receipt['fechaResguardo']?.toString() ??
                                      '',
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                onPressed: () => _showReceiptDetails(receipt),
                                icon: const Icon(Icons.visibility_outlined),
                                label: const Text('Detalles'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _DetailSection({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF111826) : Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryBlue.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primaryBlue),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.titleLarge?.color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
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
                color: Theme.of(context).textTheme.bodyMedium?.color,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptMetaItem extends StatelessWidget {
  final String label;
  final String value;

  const _ReceiptMetaItem({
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
