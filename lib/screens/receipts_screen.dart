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
      'folio': 'RES-2024-001',
      'user': 'Jose Diaz',
      'userID': 'EQ-0001',
      'noSerie': 'DL5440-88921',
      'noInventario': 'INT-1001',
      'date': '01/04/2024',
      'items': 5,
      'status': 'Activo',
      'department': 'Sistemas',
      'position': 'Gerente',
      'company': 'Empresa A',
      'movementType': 'Asignacion',
      'loanType': 'Interno',
      'returnDate': 'Pendiente',
      'file': 'ARCH-001',
      'location': 'Campo de Golf',
      'approvedBy': 'Victor Hernandez Urban',
      'notes': 'Resguardo vigente con articulos asignados a oficina.',
    },
    {
      'folio': 'RES-2024-002',
      'user': 'Maria Lopez',
      'userID': 'EQ-0002',
      'noSerie': 'APL-IP14-9901',
      'noInventario': 'INT-2010',
      'date': '30/03/2024',
      'items': 3,
      'status': 'Pendiente',
      'department': 'Recursos Humanos',
      'position': 'Coordinadora',
      'company': 'Empresa B',
      'movementType': 'Asignacion',
      'loanType': 'Permanente',
      'returnDate': 'N/A',
      'file': 'ARCH-101',
      'location': 'Oficina Central',
      'approvedBy': 'Capital Humano',
      'notes': 'Pendiente de firma de conformidad del colaborador.',
    },
    {
      'folio': 'RES-2024-003',
      'user': 'Juan Martinez',
      'userID': 'EQ-0003',
      'noSerie': 'MTR-77882',
      'noInventario': 'INT-3050',
      'date': '28/03/2024',
      'items': 7,
      'status': 'Activo',
      'department': 'Operaciones',
      'position': 'Supervisor',
      'company': 'Empresa C',
      'movementType': 'Prestamo',
      'loanType': 'Operativo',
      'returnDate': '15/05/2026',
      'file': 'ARCH-220',
      'location': 'Planta Norte',
      'approvedBy': 'Operaciones',
      'notes': 'Equipo en uso para supervisiones de planta.',
    },
    {
      'folio': 'RES-2024-004',
      'user': 'Carlos Gutierrez',
      'userID': 'EQ-0004',
      'noSerie': 'SMS24-44321',
      'noInventario': 'INT-1002',
      'date': '25/03/2024',
      'items': 4,
      'status': 'Devuelto',
      'department': 'Finanzas',
      'position': 'Analista',
      'company': 'Empresa D',
      'movementType': 'Devolucion',
      'loanType': 'Temporal',
      'returnDate': '25/03/2024',
      'file': 'ARCH-305',
      'location': 'Corporativo',
      'approvedBy': 'Finanzas',
      'notes': 'Resguardo cerrado y articulos devueltos correctamente.',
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
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      filteredReceipts = receipts.where((receipt) {
        final matchesFolio = receipt['folio'].toString().toLowerCase().contains(
          query,
        );
        final matchesUser = receipt['user'].toString().toLowerCase().contains(
          query,
        );
        final matchesUserID = receipt['userID']
            .toString()
            .toLowerCase()
            .contains(query);
        final matchesNoSerie = receipt['noSerie']
            .toString()
            .toLowerCase()
            .contains(query);
        final matchesNoInventario = receipt['noInventario']
            .toString()
            .toLowerCase()
            .contains(query);
        return query.isEmpty ||
            matchesFolio ||
            matchesUser ||
            matchesUserID ||
            matchesNoSerie ||
            matchesNoInventario;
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
    final activeCount = receipts
        .where(
          (receipt) => receipt['status'].toString().toLowerCase() == 'activo',
        )
        .length;
    final pendingCount = receipts
        .where(
          (receipt) =>
              receipt['status'].toString().toLowerCase() == 'pendiente',
        )
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resguardos'),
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
                AppHeaderBadgeWrap(
                  children: [
                    AppHeaderBadge(
                      icon: Icons.assignment_outlined,
                      label: '${receipts.length} registros',
                    ),
                    AppHeaderBadge(
                      icon: Icons.check_circle_outline,
                      label: '$activeCount activos',
                    ),
                    AppHeaderBadge(
                      icon: Icons.schedule_outlined,
                      label: '$pendingCount pendientes',
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                CustomTextField(
                  label: 'Folio / Usuario / Serie / Inventario',
                  hint:
                      'Buscar por folio, usuario, no. serie o no. inventario...',
                  controller: _searchController,
                  prefixIcon: Icons.search,
                  onChanged: (_) => _filterReceipts(),
                ),
                const SizedBox(height: 24),
                if (filteredReceipts.isEmpty)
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
                          Icons.assignment_late_outlined,
                          size: 42,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No se encontraron resguardos',
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).textTheme.bodyMedium?.color,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...filteredReceipts.map((receipt) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ReceiptCard(receipt: receipt),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'receiptsFab',
        onPressed: () => Navigator.pushNamed(context, '/new_receipt'),
        backgroundColor: AppColors.primaryBlue,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildTopBanner() {
    return const AppHeroHeader(
      title: 'Control de resguardos',
      subtitle:
          'Visualiza, busca y consulta el detalle de los resguardos generados en el sistema.',
      icon: Icons.assignment_turned_in_outlined,
    );
  }
}

class _ReceiptCard extends StatefulWidget {
  final Map<String, dynamic> receipt;

  const _ReceiptCard({required this.receipt});

  @override
  State<_ReceiptCard> createState() => _ReceiptCardState();
}

class _ReceiptCardState extends State<_ReceiptCard> {
  bool _isExpanded = false;

  Future<void> _showEditReceiptModal() async {
    final userController = TextEditingController(
      text: widget.receipt['user']?.toString() ?? '',
    );
    final userIdController = TextEditingController(
      text: widget.receipt['userID']?.toString() ?? '',
    );
    final companyController = TextEditingController(
      text: widget.receipt['company']?.toString() ?? '',
    );
    final departmentController = TextEditingController(
      text: widget.receipt['department']?.toString() ?? '',
    );
    final positionController = TextEditingController(
      text: widget.receipt['position']?.toString() ?? '',
    );
    final serialController = TextEditingController(
      text: widget.receipt['noSerie']?.toString() ?? '',
    );
    final inventoryNumberController = TextEditingController(
      text: widget.receipt['noInventario']?.toString() ?? '',
    );
    final locationController = TextEditingController(
      text: widget.receipt['location']?.toString() ?? '',
    );
    final fileController = TextEditingController(
      text: widget.receipt['file']?.toString() ?? '',
    );
    final approvedByController = TextEditingController(
      text: widget.receipt['approvedBy']?.toString() ?? '',
    );
    final notesController = TextEditingController(
      text: widget.receipt['notes']?.toString() ?? '',
    );

    final updatedReceipt = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 720),
          child: Container(
            decoration: BoxDecoration(
              color:
                  Theme.of(dialogContext).dialogTheme.backgroundColor ??
                  Theme.of(dialogContext).cardColor,
              borderRadius: BorderRadius.circular(24),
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
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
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
                        child: const Icon(
                          Icons.edit_note_rounded,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Editar resguardo',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Actualiza la informacion administrativa y general del resguardo.',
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CustomTextField(
                          label: 'Usuario',
                          hint: 'Nombre del usuario',
                          controller: userController,
                          prefixIcon: Icons.person_outline,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'No. Empleado',
                          hint: 'EQ-0001',
                          controller: userIdController,
                          prefixIcon: Icons.badge_outlined,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'Empresa',
                          hint: 'Empresa',
                          controller: companyController,
                          prefixIcon: Icons.domain_outlined,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'Departamento',
                          hint: 'Departamento',
                          controller: departmentController,
                          prefixIcon: Icons.apartment_outlined,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'Puesto',
                          hint: 'Puesto',
                          controller: positionController,
                          prefixIcon: Icons.work_outline,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'No. Serie',
                          hint: 'No. Serie',
                          controller: serialController,
                          prefixIcon: Icons.qr_code_2_outlined,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'No. Inventario',
                          hint: 'No. Inventario',
                          controller: inventoryNumberController,
                          prefixIcon: Icons.badge_outlined,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'Ubicacion',
                          hint: 'Ubicacion',
                          controller: locationController,
                          prefixIcon: Icons.place_outlined,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'Archivo',
                          hint: 'Archivo',
                          controller: fileController,
                          prefixIcon: Icons.attach_file_outlined,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'Vo.Bo',
                          hint: 'Responsable',
                          controller: approvedByController,
                          prefixIcon: Icons.verified_user_outlined,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'Notas',
                          hint: 'Observaciones',
                          controller: notesController,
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
                              'user': userController.text,
                              'userID': userIdController.text,
                              'company': companyController.text,
                              'department': departmentController.text,
                              'position': positionController.text,
                              'noSerie': serialController.text,
                              'noInventario': inventoryNumberController.text,
                              'location': locationController.text,
                              'file': fileController.text,
                              'approvedBy': approvedByController.text,
                              'notes': notesController.text,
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
      widget.receipt.addAll(updatedReceipt);
    });
  }

  void _showReceiptDetails() {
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
              color:
                  Theme.of(dialogContext).dialogTheme.backgroundColor ??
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
                              widget.receipt['folio'],
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.receipt['user'],
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.88),
                              ),
                            ),
                            const SizedBox(height: 10),
                            _buildStatusChip(
                              widget.receipt['status'].toString(),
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
                          icon: Icons.assignment_outlined,
                          children: [
                            _InfoRow('Folio:', widget.receipt['folio']),
                            _InfoRow('Usuario:', widget.receipt['user']),
                            _InfoRow('No. Empleado:', widget.receipt['userID']),
                            _InfoRow('No. Serie:', widget.receipt['noSerie']),
                            _InfoRow(
                              'No. Inventario:',
                              widget.receipt['noInventario'],
                            ),
                            _InfoRow(
                              'Departamento:',
                              widget.receipt['department'],
                            ),
                            _InfoRow('Puesto:', widget.receipt['position']),
                            _InfoRow('Empresa:', widget.receipt['company']),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _DetailSection(
                          title: 'Seguimiento',
                          icon: Icons.history_toggle_off,
                          children: [
                            _InfoRow('Fecha:', widget.receipt['date']),
                            _InfoRow('Estatus:', widget.receipt['status']),
                            _InfoRow('Items:', '${widget.receipt['items']}'),
                            _InfoRow(
                              'Tipo Movimiento:',
                              widget.receipt['movementType'],
                            ),
                            _InfoRow(
                              'Tipo Prestamo:',
                              widget.receipt['loanType'],
                            ),
                            _InfoRow(
                              'Fecha Devolucion:',
                              widget.receipt['returnDate'],
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _DetailSection(
                          title: 'Control administrativo',
                          icon: Icons.inventory_2_outlined,
                          children: [
                            _InfoRow('Archivo:', widget.receipt['file']),
                            _InfoRow('Ubicacion:', widget.receipt['location']),
                            _InfoRow('Vo.Bo:', widget.receipt['approvedBy']),
                            _InfoRow('Notas:', widget.receipt['notes']),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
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
                          icon: const Icon(Icons.visibility_outlined),
                          label: const Text('Visualizar'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(dialogContext);
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (!mounted) return;
                              _showEditReceiptModal();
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
    final receipt = widget.receipt;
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
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: AppColors.primaryBlue.withValues(alpha: 0.12),
              ),
              child: const Icon(
                Icons.assignment_turned_in_outlined,
                color: AppColors.primaryBlue,
              ),
            ),
            title: Text(
              receipt['folio'],
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${receipt['user']} · ${receipt['userID']}',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).textTheme.bodySmall?.color,
                ),
              ),
            ),
            trailing: IconButton(
              icon: Icon(_isExpanded ? Icons.expand_less : Icons.expand_more),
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
                  Row(
                    children: [
                      _buildStatusChip(receipt['status'].toString()),
                      const SizedBox(width: 8),
                      Text(
                        '${receipt['items']} articulos',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      _ReceiptMetaItem(label: 'Fecha', value: receipt['date']),
                      _ReceiptMetaItem(
                        label: 'No. Serie',
                        value: receipt['noSerie'],
                      ),
                      _ReceiptMetaItem(
                        label: 'No. Inventario',
                        value: receipt['noInventario'],
                      ),
                      _ReceiptMetaItem(
                        label: 'Departamento',
                        value: receipt['department'],
                      ),
                      _ReceiptMetaItem(
                        label: 'Movimiento',
                        value: receipt['movementType'],
                      ),
                      _ReceiptMetaItem(
                        label: 'Prestamo',
                        value: receipt['loanType'],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: isDark
                          ? const Color(0xFF111826)
                          : Colors.grey[100],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          receipt['notes'],
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(
                              context,
                            ).textTheme.bodyMedium?.color,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            onPressed: _showReceiptDetails,
                            icon: const Icon(Icons.visibility_outlined),
                            label: const Text('Detalles'),
                          ),
                        ),
                      ],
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

  const _ReceiptMetaItem({required this.label, required this.value});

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
