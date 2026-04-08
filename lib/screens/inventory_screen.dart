import 'package:flutter/material.dart';

import '../themes/app_colors.dart';
import '../widgets/index.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  late TextEditingController _searchController;
  String _selectedTipo = 'Todos';
  String _selectedEstatus = 'Todos';

  final List<Map<String, dynamic>> items = [
    {
      'id': 'INV-001',
      'name': 'Laptop HP ProBook',
      'category': 'Electronica',
      'brand': 'HP',
      'model': 'ProBook 440',
      'serial': 'HP440-9981',
      'internal': 'INT-1001',
      'quantity': 5,
      'status': 'En Stock',
      'location': 'Almacen Central',
      'company': 'Empresa A',
      'notes': 'Equipo listo para asignacion inmediata.',
    },
    {
      'id': 'INV-002',
      'name': 'Monitor LG 24"',
      'category': 'Electronica',
      'brand': 'LG',
      'model': '24MK430H',
      'serial': 'LG24-7732',
      'internal': 'INT-1022',
      'quantity': 3,
      'status': 'En Stock',
      'location': 'Oficina Central',
      'company': 'Empresa A',
      'notes': 'Existencia actual para estaciones administrativas.',
    },
    {
      'id': 'INV-003',
      'name': 'Teclado Mecanico',
      'category': 'Perifericos',
      'brand': 'Logitech',
      'model': 'MX Keys',
      'serial': 'LOG-MXK-2201',
      'internal': 'INT-1088',
      'quantity': 1,
      'status': 'Bajo Stock',
      'location': 'Soporte TI',
      'company': 'Empresa B',
      'notes': 'Requiere compra adicional en proxima semana.',
    },
    {
      'id': 'INV-004',
      'name': 'Mouse Inalambrico',
      'category': 'Perifericos',
      'brand': 'Dell',
      'model': 'WM126',
      'serial': 'DLL-WM126-002',
      'internal': 'INT-1104',
      'quantity': 0,
      'status': 'Agotado',
      'location': 'Corporativo',
      'company': 'Empresa C',
      'notes': 'Sin existencias disponibles para nuevos resguardos.',
    },
  ];

  late List<Map<String, dynamic>> filteredItems;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    filteredItems = items;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  static const Map<String, List<String>> _tipoKeywords = {
    'Monitor': ['monitor'],
    'Teclado': ['teclado', 'keyboard'],
    'Mouse': ['mouse', 'raton'],
    'CPU': ['cpu', 'torre', 'desktop', 'computadora', 'pc'],
    'Laptop': ['laptop', 'notebook', 'portatil'],
    'Impresora': ['impresora', 'printer', 'multifuncional'],
    'Escaner': ['escaner', 'scanner'],
    'Tablet': ['tablet', 'ipad'],
    'Servidor': ['servidor', 'server'],
    'Switch': ['switch', 'hub', 'red'],
    'UPS': ['ups', 'nobreak'],
    'Proyector': ['proyector', 'projector'],
    'Telefono': ['telefono', 'phone', 'celular'],
    'Disco': ['disco', 'ssd', 'hdd', 'almacenamiento'],
  };

  void _filterItems() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      filteredItems = items.where((item) {
        final name = item['name'].toString().toLowerCase();
        final category = item['category'].toString().toLowerCase();
        final serial = item['serial'].toString().toLowerCase();
        final internal = item['internal']?.toString().toLowerCase() ?? '';
        final brand = item['brand']?.toString().toLowerCase() ?? '';
        final model = item['model']?.toString().toLowerCase() ?? '';

        final matchesQuery = query.isEmpty ||
            name.contains(query) ||
            category.contains(query) ||
            serial.contains(query) ||
            internal.contains(query) ||
            brand.contains(query) ||
            model.contains(query);

        final matchesTipo = _selectedTipo == 'Todos' ||
            (_tipoKeywords[_selectedTipo] ?? []).any(
              (kw) => name.contains(kw) || category.contains(kw),
            );

        final matchesEstatus = _selectedEstatus == 'Todos' ||
            item['status'].toString().toLowerCase() ==
                _selectedEstatus.toLowerCase();

        return matchesQuery && matchesTipo && matchesEstatus;
      }).toList();
    });
  }

  void _showQrScannerPlaceholder(String target) {
    _scanQrValue(
      title: 'Escanear QR',
      subtitle: 'Escanea el codigo QR para completar $target.',
    );
  }

  Future<String?> _scanQrValue({
    required String title,
    required String subtitle,
  }) async {
    final scannedValue = await showQrScannerDialog(
      context,
      title: title,
      subtitle: subtitle,
    );

    if (!mounted || scannedValue == null || scannedValue.isEmpty) {
      return scannedValue;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('QR capturado: $scannedValue'),
        backgroundColor: AppColors.success,
      ),
    );
    return scannedValue;
  }

  Future<void> _scanQrIntoSearch() async {
    final scannedValue = await _scanQrValue(
      title: 'Buscar por QR',
      subtitle: 'Escanea el codigo del equipo para buscarlo por numero de serie.',
    );
    if (!mounted || scannedValue == null || scannedValue.isEmpty) return;

    _searchController.text = scannedValue;
    _filterItems();
  }

  Future<void> _scanQrIntoController(
    TextEditingController controller, {
    required String fieldLabel,
  }) async {
    final scannedValue = await _scanQrValue(
      title: 'Escanear $fieldLabel',
      subtitle: 'Escanea el QR para llenar el campo $fieldLabel.',
    );
    if (!mounted || scannedValue == null || scannedValue.isEmpty) return;
    controller.text = scannedValue;
  }

  String _resolveInventoryStatus(int quantity) {
    if (quantity <= 0) return 'Agotado';
    if (quantity == 1) return 'Bajo Stock';
    return 'En Stock';
  }

  Color _estatusChipColor(String estatus) {
    switch (estatus.toLowerCase()) {
      case 'en stock':
        return AppColors.success;
      case 'bajo stock':
        return Colors.orange;
      case 'agotado':
        return AppColors.error;
      default:
        return AppColors.primaryBlue;
    }
  }

  Future<void> _showEditItemModal(Map<String, dynamic> item) async {
    final nameController = TextEditingController(text: item['name']?.toString() ?? '');
    final categoryController = TextEditingController(text: item['category']?.toString() ?? '');
    final brandController = TextEditingController(text: item['brand']?.toString() ?? '');
    final modelController = TextEditingController(text: item['model']?.toString() ?? '');
    final serialController = TextEditingController(text: item['serial']?.toString() ?? '');
    final internalController = TextEditingController(text: item['internal']?.toString() ?? '');
    final quantityController = TextEditingController(text: item['quantity']?.toString() ?? '');
    final locationController = TextEditingController(text: item['location']?.toString() ?? '');
    final companyController = TextEditingController(text: item['company']?.toString() ?? '');
    final notesController = TextEditingController(text: item['notes']?.toString() ?? '');

    final updatedItem = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 720),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(dialogContext).dialogTheme.backgroundColor ??
                  Theme.of(dialogContext).cardColor,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.18),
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
                        AppColors.secondaryBlue.withOpacity(0.92),
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.16),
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
                              'Editar articulo',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Actualiza la informacion principal del articulo dentro del inventario.',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.88),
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
                        _InventorySectionTitle(
                          title: 'Informacion general',
                          subtitle:
                              'Datos base del articulo y su identificacion dentro del sistema.',
                          icon: Icons.inventory_2_outlined,
                        ),
                        const SizedBox(height: 18),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final columns = constraints.maxWidth > 640 ? 2 : 1;
                            final width = columns == 1
                                ? constraints.maxWidth
                                : (constraints.maxWidth - 18) / 2;
                            return Wrap(
                              spacing: 18,
                              runSpacing: 16,
                              children: [
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Nombre del articulo',
                                    hint: 'Ej. Laptop Dell Latitude',
                                    controller: nameController,
                                    prefixIcon: Icons.devices_other_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Categoria',
                                    hint: 'Ej. Electronica',
                                    controller: categoryController,
                                    prefixIcon: Icons.category_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Marca',
                                    hint: 'Ej. Dell',
                                    controller: brandController,
                                    prefixIcon: Icons.workspace_premium_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Modelo',
                                    hint: 'Ej. 5440',
                                    controller: modelController,
                                    prefixIcon: Icons.tune_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'No. Serie',
                                    hint: 'Ingresa el numero de serie',
                                    controller: serialController,
                                    prefixIcon: Icons.qr_code_2_outlined,
                                    suffixIcon: Icons.camera_alt_outlined,
                                    onSuffixIconPressed: () {
                                      _scanQrIntoController(
                                        serialController,
                                        fieldLabel: 'No. Serie',
                                      );
                                    },
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'No. Interno',
                                    hint: 'Ej. INT-1001',
                                    controller: internalController,
                                    prefixIcon: Icons.badge_outlined,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 24),
                        const Divider(height: 1),
                        const SizedBox(height: 24),
                        _InventorySectionTitle(
                          title: 'Control de existencia',
                          subtitle:
                              'Ubicacion actual, cantidad disponible y empresa responsable.',
                          icon: Icons.approval_outlined,
                        ),
                        const SizedBox(height: 18),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final columns = constraints.maxWidth > 640 ? 2 : 1;
                            final width = columns == 1
                                ? constraints.maxWidth
                                : (constraints.maxWidth - 18) / 2;
                            return Wrap(
                              spacing: 18,
                              runSpacing: 16,
                              children: [
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Cantidad',
                                    hint: 'Ej. 5',
                                    controller: quantityController,
                                    prefixIcon: Icons.format_list_numbered,
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Ubicacion',
                                    hint: 'Ej. Almacen Central',
                                    controller: locationController,
                                    prefixIcon: Icons.place_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Empresa',
                                    hint: 'Ej. Empresa A',
                                    controller: companyController,
                                    prefixIcon: Icons.domain_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Notas',
                                    hint: 'Observaciones del articulo',
                                    controller: notesController,
                                    prefixIcon: Icons.sticky_note_2_outlined,
                                    lines: 3,
                                  ),
                                ),
                              ],
                            );
                          },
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
                            if (nameController.text.isEmpty ||
                                serialController.text.isEmpty) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Completa al menos nombre y numero de serie',
                                  ),
                                  backgroundColor: AppColors.error,
                                ),
                              );
                              return;
                            }

                            final quantity = int.tryParse(quantityController.text) ?? 0;
                            Navigator.pop(dialogContext, {
                              'name': nameController.text,
                              'category': categoryController.text.isEmpty
                                  ? 'Sin categoria'
                                  : categoryController.text,
                              'brand': brandController.text.isEmpty
                                  ? 'Sin marca'
                                  : brandController.text,
                              'model': modelController.text.isEmpty
                                  ? 'Sin modelo'
                                  : modelController.text,
                              'serial': serialController.text,
                              'internal': internalController.text.isEmpty
                                  ? 'Sin interno'
                                  : internalController.text,
                              'quantity': quantity,
                              'status': _resolveInventoryStatus(quantity),
                              'location': locationController.text.isEmpty
                                  ? 'Sin ubicacion'
                                  : locationController.text,
                              'company': companyController.text.isEmpty
                                  ? 'Sin empresa'
                                  : companyController.text,
                              'notes': notesController.text.isEmpty
                                  ? 'Sin observaciones registradas.'
                                  : notesController.text,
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

    if (!mounted || updatedItem == null) return;

    setState(() {
      item.addAll(updatedItem);
      filteredItems = items;
    });
  }

  Future<void> _showNewItemModal() async {
    final internalController = TextEditingController();
    final serialController = TextEditingController();
    final companyController = TextEditingController();
    final estatusController = TextEditingController();
    final familiaController = TextEditingController();
    final subfamiliaController = TextEditingController();
    final usuarioAltaController = TextEditingController();
    final usuarioBajaController = TextEditingController();
    final fechaInicioController = TextEditingController();
    final fechaFinalController = TextEditingController();
    final noFacturaController = TextEditingController();
    final folioResguardoController = TextEditingController();
    final modelController = TextEditingController();
    final descripcionController = TextEditingController();
    bool sinFactura = false;

    final newItem = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 720),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(dialogContext).dialogTheme.backgroundColor ??
                  Theme.of(dialogContext).cardColor,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.18),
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
                        AppColors.secondaryBlue.withOpacity(0.92),
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.add_box_outlined,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Nuevo articulo',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Captura la informacion principal del articulo para integrarlo al inventario.',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.88),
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
                        _InventorySectionTitle(
                          title: 'Informacion del articulo',
                          subtitle:
                              'Datos de identificacion, clasificacion y adquisicion.',
                          icon: Icons.inventory_2_outlined,
                        ),
                        const SizedBox(height: 18),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final columns = constraints.maxWidth > 640 ? 2 : 1;
                            final width = columns == 1
                                ? constraints.maxWidth
                                : (constraints.maxWidth - 18) / 2;
                            return Wrap(
                              spacing: 18,
                              runSpacing: 16,
                              children: [
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'No. Interno',
                                    hint: 'Ej. INT-1001',
                                    controller: internalController,
                                    prefixIcon: Icons.badge_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'No. Serie',
                                    hint: 'Ingresa el numero de serie',
                                    controller: serialController,
                                    prefixIcon: Icons.qr_code_2_outlined,
                                    suffixIcon: Icons.camera_alt_outlined,
                                    onSuffixIconPressed: () {
                                      _scanQrIntoController(
                                        serialController,
                                        fieldLabel: 'No. Serie',
                                      );
                                    },
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Empresa',
                                    hint: 'Ej. Empresa A',
                                    controller: companyController,
                                    prefixIcon: Icons.domain_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Estatus',
                                    hint: 'Ej. Activo',
                                    controller: estatusController,
                                    prefixIcon: Icons.toggle_on_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Familia',
                                    hint: 'Ej. Computo',
                                    controller: familiaController,
                                    prefixIcon: Icons.folder_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Sub Familia',
                                    hint: 'Ej. Laptops',
                                    controller: subfamiliaController,
                                    prefixIcon: Icons.folder_open_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Usuario Alta',
                                    hint: 'Ej. jperez',
                                    controller: usuarioAltaController,
                                    prefixIcon: Icons.person_add_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Usuario Baja',
                                    hint: 'Ej. jlopez',
                                    controller: usuarioBajaController,
                                    prefixIcon: Icons.person_remove_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Fecha Inicio',
                                    hint: 'DD/MM/AAAA',
                                    controller: fechaInicioController,
                                    prefixIcon: Icons.calendar_today_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Fecha Final',
                                    hint: 'DD/MM/AAAA',
                                    controller: fechaFinalController,
                                    prefixIcon: Icons.event_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'No. Factura',
                                    hint: 'Ej. FAC-2024-001',
                                    controller: noFacturaController,
                                    prefixIcon: Icons.receipt_long_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Folio Resguardo',
                                    hint: 'Ej. RES-0042',
                                    controller: folioResguardoController,
                                    prefixIcon: Icons.assignment_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Modelo',
                                    hint: 'Ej. 5440',
                                    controller: modelController,
                                    prefixIcon: Icons.tune_outlined,
                                  ),
                                ),
                                SizedBox(
                                  width: width,
                                  child: CustomTextField(
                                    label: 'Descripcion',
                                    hint: 'Descripcion del articulo',
                                    controller: descripcionController,
                                    prefixIcon: Icons.notes_outlined,
                                    lines: 3,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        StatefulBuilder(
                          builder: (context, setStateDialog) {
                            return InkWell(
                              onTap: () => setStateDialog(
                                () => sinFactura = !sinFactura,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: sinFactura
                                        ? AppColors.primaryBlue
                                        : Theme.of(context)
                                            .dividerColor
                                            .withOpacity(0.5),
                                  ),
                                  color: sinFactura
                                      ? AppColors.primaryBlue.withOpacity(0.08)
                                      : Colors.transparent,
                                ),
                                child: Row(
                                  children: [
                                    Checkbox(
                                      value: sinFactura,
                                      onChanged: (val) => setStateDialog(
                                        () => sinFactura = val ?? false,
                                      ),
                                      activeColor: AppColors.primaryBlue,
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'Articulo sin factura',
                                      style: TextStyle(fontSize: 14),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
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
                          label: 'Guardar articulo',
                          onPressed: () {
                            if (internalController.text.isEmpty ||
                                serialController.text.isEmpty) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Completa al menos No. Interno y No. Serie',
                                  ),
                                  backgroundColor: AppColors.error,
                                ),
                              );
                              return;
                            }

                            Navigator.pop(dialogContext, {
                              'id': 'INV-${items.length + 1}'.padLeft(7, '0'),
                              'name': internalController.text,
                              'internal': internalController.text,
                              'serial': serialController.text,
                              'company': companyController.text.isEmpty
                                  ? 'Sin empresa'
                                  : companyController.text,
                              'status': estatusController.text.isEmpty
                                  ? 'Sin estatus'
                                  : estatusController.text,
                              'familia': familiaController.text.isEmpty
                                  ? 'Sin familia'
                                  : familiaController.text,
                              'subfamilia': subfamiliaController.text.isEmpty
                                  ? 'Sin sub familia'
                                  : subfamiliaController.text,
                              'usuarioAlta': usuarioAltaController.text.isEmpty
                                  ? 'Sin usuario'
                                  : usuarioAltaController.text,
                              'usuarioBaja': usuarioBajaController.text.isEmpty
                                  ? 'Sin usuario'
                                  : usuarioBajaController.text,
                              'fechaInicio': fechaInicioController.text.isEmpty
                                  ? 'Sin fecha'
                                  : fechaInicioController.text,
                              'fechaFinal': fechaFinalController.text.isEmpty
                                  ? 'Sin fecha'
                                  : fechaFinalController.text,
                              'noFactura': sinFactura
                                  ? 'Sin factura'
                                  : noFacturaController.text.isEmpty
                                      ? 'Sin factura'
                                      : noFacturaController.text,
                              'sinFactura': sinFactura,
                              'folioResguardo':
                                  folioResguardoController.text.isEmpty
                                      ? 'Sin folio'
                                      : folioResguardoController.text,
                              'model': modelController.text.isEmpty
                                  ? 'Sin modelo'
                                  : modelController.text,
                              'description': descripcionController.text.isEmpty
                                  ? 'Sin descripcion'
                                  : descripcionController.text,
                              'quantity': 1,
                              'category': familiaController.text.isEmpty
                                  ? 'Sin categoria'
                                  : familiaController.text,
                              'brand': 'Sin marca',
                              'location': 'Sin ubicacion',
                              'notes': descripcionController.text.isEmpty
                                  ? 'Sin descripcion'
                                  : descripcionController.text,
                            });
                          },
                          borderRadius: 14,
                          icon: Icons.save_outlined,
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

    if (!mounted || newItem == null) return;

    setState(() {
      items.insert(0, newItem);
      filteredItems = items;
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
    final inStock = items
        .where((item) => item['status'].toString().toLowerCase() == 'en stock')
        .length;
    final lowStock = items
        .where((item) => item['status'].toString().toLowerCase() == 'bajo stock')
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventario'),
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
                    _InventoryBadge(
                      icon: Icons.inventory_2_outlined,
                      label: '${items.length} articulos',
                    ),
                    _InventoryBadge(
                      icon: Icons.check_circle_outline,
                      label: '$inStock disponibles',
                    ),
                    _InventoryBadge(
                      icon: Icons.warning_amber_outlined,
                      label: '$lowStock bajo stock',
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                CustomTextField(
                  label: 'Buscar articulo',
                  hint: 'Nombre, marca, no. serie, no. interno...',
                  controller: _searchController,
                  prefixIcon: Icons.search,
                  suffixIcon: Icons.camera_alt_outlined,
                  onSuffixIconPressed: () {
                    _scanQrIntoSearch();
                  },
                  onChanged: (_) => _filterItems(),
                ),
                const SizedBox(height: 14),
                // --- Filtros por tipo ---
                _FilterSectionLabel(label: 'Tipo de equipo'),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final tipo in [
                        'Todos',
                        'Monitor',
                        'Teclado',
                        'Mouse',
                        'CPU',
                        'Laptop',
                        'Impresora',
                        'Escaner',
                        'Tablet',
                        'Servidor',
                        'Switch',
                        'UPS',
                        'Proyector',
                        'Telefono',
                        'Disco',
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(tipo),
                            selected: _selectedTipo == tipo,
                            onSelected: (_) {
                              setState(() => _selectedTipo = tipo);
                              _filterItems();
                            },
                            selectedColor:
                                AppColors.primaryBlue.withOpacity(0.18),
                            checkmarkColor: AppColors.primaryBlue,
                            labelStyle: TextStyle(
                              color: _selectedTipo == tipo
                                  ? AppColors.primaryBlue
                                  : null,
                              fontWeight: _selectedTipo == tipo
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                            side: BorderSide(
                              color: _selectedTipo == tipo
                                  ? AppColors.primaryBlue
                                  : Colors.grey.withOpacity(0.4),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // --- Filtros por estatus ---
                _FilterSectionLabel(label: 'Estatus'),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final estatus in [
                        'Todos',
                        'En Stock',
                        'Bajo Stock',
                        'Agotado',
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(estatus),
                            selected: _selectedEstatus == estatus,
                            onSelected: (_) {
                              setState(() => _selectedEstatus = estatus);
                              _filterItems();
                            },
                            selectedColor: _estatusChipColor(estatus)
                                .withOpacity(0.15),
                            checkmarkColor: _estatusChipColor(estatus),
                            labelStyle: TextStyle(
                              color: _selectedEstatus == estatus
                                  ? _estatusChipColor(estatus)
                                  : null,
                              fontWeight: _selectedEstatus == estatus
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                            side: BorderSide(
                              color: _selectedEstatus == estatus
                                  ? _estatusChipColor(estatus)
                                  : Colors.grey.withOpacity(0.4),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (filteredItems.isEmpty)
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
                          Icons.inventory_2_outlined,
                          size: 42,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No se encontraron articulos',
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
                  ...filteredItems.map((item) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _InventoryCard(item: item),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'inventoryFab',
        onPressed: _showNewItemModal,
        backgroundColor: AppColors.primaryBlue,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildTopBanner() {
    return const AppHeroHeader(
      title: 'Control de inventario',
      subtitle:
          'Consulta existencias, series, ubicaciones y estado actual de los articulos disponibles.',
      icon: Icons.inventory_2_outlined,
    );
  }
}

class _FilterSectionLabel extends StatelessWidget {
  final String label;
  const _FilterSectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7),
        letterSpacing: 0.5,
      ),
    );
  }
}

class _InventoryCard extends StatefulWidget {
  final Map<String, dynamic> item;

  const _InventoryCard({required this.item});

  @override
  State<_InventoryCard> createState() => _InventoryCardState();
}

class _InventoryCardState extends State<_InventoryCard> {
  bool _isExpanded = false;

  ({Color bg, Color fg, IconData icon}) _statusStyle(String status) {
    final normalized = status.toLowerCase();
    if (normalized == 'agotado') {
      return (
        bg: AppColors.error.withOpacity(0.15),
        fg: AppColors.error,
        icon: Icons.cancel_outlined,
      );
    }
    if (normalized == 'bajo stock') {
      return (
        bg: AppColors.warning.withOpacity(0.2),
        fg: AppColors.warning,
        icon: Icons.warning_amber_outlined,
      );
    }
    return (
      bg: AppColors.success.withOpacity(0.15),
      fg: AppColors.success,
      icon: Icons.check_circle_outline,
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final style = _statusStyle(item['status'].toString());
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.24 : 0.1),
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
                color: AppColors.primaryBlue.withOpacity(0.12),
              ),
              child: const Icon(
                Icons.devices_other_outlined,
                color: AppColors.primaryBlue,
              ),
            ),
            title: Text(
              item['name'],
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${item['category']} · ${item['brand']}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.mediumText,
                ),
              ),
            ),
            trailing: IconButton(
              icon: Icon(_isExpanded ? Icons.expand_less : Icons.expand_more),
              onPressed: () => setState(() => _isExpanded = !_isExpanded),
            ),
            onTap: () => setState(() => _isExpanded = !_isExpanded),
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: style.bg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(style.icon, size: 14, color: style.fg),
                            const SizedBox(width: 6),
                            Text(
                              item['status'],
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: style.fg,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${item['quantity']} unidades',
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
                      _InventoryMetaItem(label: 'No. Serie', value: item['serial']),
                      _InventoryMetaItem(
                        label: 'No. Interno',
                        value: item['internal'],
                      ),
                      _InventoryMetaItem(label: 'Modelo', value: item['model']),
                      _InventoryMetaItem(
                        label: 'Ubicacion',
                        value: item['location'],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: isDark ? const Color(0xFF111826) : Colors.grey[100],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['notes'],
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).textTheme.bodyMedium?.color,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              context
                                  .findAncestorStateOfType<_InventoryScreenState>()
                                  ?._showEditItemModal(item);
                            },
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
        ],
      ),
    );
  }
}

class _InventoryBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InventoryBadge({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.primaryBlue.withOpacity(0.18)
            : AppColors.primaryBlue.withOpacity(0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDark
              ? AppColors.primaryBlue.withOpacity(0.24)
              : AppColors.primaryBlue.withOpacity(0.12),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.primaryBlue),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.primaryBlue,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _InventoryMetaItem extends StatelessWidget {
  final String label;
  final String value;

  const _InventoryMetaItem({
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

class _InventorySectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const _InventorySectionTitle({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.primaryBlue.withOpacity(0.18)
                : AppColors.primaryBlue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: AppColors.primaryBlue,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.titleLarge?.color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
