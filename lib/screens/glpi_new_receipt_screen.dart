import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_inventory_repository.dart';
import '../services/glpi_tickets_repository.dart';
import '../services/glpi_users_repository.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class GlpiNewReceiptScreen extends StatefulWidget {
  const GlpiNewReceiptScreen({super.key});

  @override
  State<GlpiNewReceiptScreen> createState() => _GlpiNewReceiptScreenState();
}

class _GlpiNewReceiptScreenState extends State<GlpiNewReceiptScreen> {
  final _assetSearchController = TextEditingController();
  final _locationController = TextEditingController();
  final _departmentController = TextEditingController();
  final _positionController = TextEditingController();
  final _siteController = TextEditingController();
  final _companyController = TextEditingController();
  final _approvedByController = TextEditingController();
  final _returnDateController = TextEditingController();
  final _observationsController = TextEditingController();

  bool _loading = true;
  bool _submitting = false;
  List<GlpiUserRecord> _users = const [];
  List<InventoryAsset> _assets = const [];
  final Set<String> _selectedAssetKeys = <String>{};
  int? _selectedUserId;
  String _movementType = 'Asignacion';
  String _loanType = 'Interno';

  bool get _canManage {
    final session = GlpiApiService.instance.session.value;
    return session?.canManageReceipts == true || session?.isSuperAdmin == true;
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _assetSearchController.dispose();
    _locationController.dispose();
    _departmentController.dispose();
    _positionController.dispose();
    _siteController.dispose();
    _companyController.dispose();
    _approvedByController.dispose();
    _returnDateController.dispose();
    _observationsController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        GlpiUsersRepository.instance.fetchUsers(),
        GlpiInventoryRepository.instance.fetchAssets(),
      ]);

      if (!mounted) return;
      setState(() {
        _users = results[0] as List<GlpiUserRecord>;
        _assets = results[1] as List<InventoryAsset>;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  List<InventoryAsset> get _filteredAssets {
    final query = _assetSearchController.text.toLowerCase().trim();
    if (query.isEmpty) return _assets;
    return _assets.where((asset) {
      return asset.name.toLowerCase().contains(query) ||
          asset.serial.toLowerCase().contains(query) ||
          asset.inventoryNumber.toLowerCase().contains(query) ||
          asset.ownerName.toLowerCase().contains(query);
    }).toList();
  }

  List<InventoryAsset> get _selectedAssets => _assets
      .where((asset) => _selectedAssetKeys.contains(asset.assetKey))
      .toList();

  Future<void> _pickReturnDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 30)),
      firstDate: now,
      lastDate: DateTime(now.year + 5),
    );
    if (selected == null) return;

    setState(() {
      _returnDateController.text =
          '${selected.year}-${selected.month.toString().padLeft(2, '0')}-${selected.day.toString().padLeft(2, '0')}';
    });
  }

  Future<void> _submit() async {
    if (!_canManage) return;

    final requester = _users.cast<GlpiUserRecord?>().firstWhere(
      (user) => user?.id == _selectedUserId,
      orElse: () => null,
    );
    if (requester == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Selecciona el usuario al que se asignaran los activos.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_selectedAssetKeys.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona al menos un activo para el resguardo.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await GlpiTicketsRepository.instance.createResguardo(
        requesterUserId: requester.id,
        requesterName: requester.displayName,
        assets: _selectedAssets,
        movementType: _movementType,
        loanType: _loanType,
        location: _locationController.text,
        department: _departmentController.text,
        position: _positionController.text,
        site: _siteController.text,
        company: _companyController.text,
        approvedBy: _approvedByController.text,
        returnDate: _returnDateController.text,
        observations: _observationsController.text,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Resguardo creado y activos asignados correctamente.'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredAssets = _filteredAssets;

    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo resguardo')),
      body: AnimatedBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const AppHeroHeader(
                    title: 'Asignacion de activos',
                    subtitle:
                        'Crea un resguardo y vincula los equipos seleccionados al usuario.',
                    icon: Icons.assignment_outlined,
                  ),
                  const SizedBox(height: 16),
                  if (!_canManage)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.lock_outline, color: AppColors.warning),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Tu perfil no tiene permisos para crear resguardos o asignar activos.',
                              style: TextStyle(
                                color: AppColors.warning,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        children: [
                          DropdownButtonFormField<int>(
                            initialValue: _selectedUserId,
                            decoration: const InputDecoration(
                              labelText: 'Usuario receptor',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            items: _users
                                .map(
                                  (user) => DropdownMenuItem<int>(
                                    value: user.id,
                                    child: Text(
                                      '${user.displayName} (${user.login})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              setState(() => _selectedUserId = value);
                            },
                          ),
                          const SizedBox(height: 16),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final stackFields = constraints.maxWidth < 540;
                              final fields = [
                                DropdownButtonFormField<String>(
                                  initialValue: _movementType,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Tipo de movimiento',
                                    prefixIcon: Icon(Icons.swap_horiz_outlined),
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'Asignacion',
                                      child: Text('Asignacion'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Prestamo',
                                      child: Text('Prestamo'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Reasignacion',
                                      child: Text('Reasignacion'),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    setState(
                                      () =>
                                          _movementType = value ?? 'Asignacion',
                                    );
                                  },
                                ),
                                DropdownButtonFormField<String>(
                                  initialValue: _loanType,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Tipo de prestamo',
                                    prefixIcon: Icon(Icons.category_outlined),
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'Interno',
                                      child: Text('Interno'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Temporal',
                                      child: Text('Temporal'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'Permanente',
                                      child: Text('Permanente'),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    setState(
                                      () => _loanType = value ?? 'Interno',
                                    );
                                  },
                                ),
                              ];

                              if (stackFields) {
                                return Column(
                                  children: [
                                    fields.first,
                                    const SizedBox(height: 12),
                                    fields.last,
                                  ],
                                );
                              }

                              return Row(
                                children: [
                                  Expanded(child: fields.first),
                                  const SizedBox(width: 12),
                                  Expanded(child: fields.last),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            label: 'Ubicacion',
                            hint: 'Area o ubicacion fisica',
                            controller: _locationController,
                            prefixIcon: Icons.location_on_outlined,
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            label: 'Departamento',
                            hint: 'Departamento solicitante',
                            controller: _departmentController,
                            prefixIcon: Icons.account_tree_outlined,
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            label: 'Puesto',
                            hint: 'Puesto del usuario',
                            controller: _positionController,
                            prefixIcon: Icons.work_outline,
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            label: 'Sede',
                            hint: 'Hotel, planta o edificio',
                            controller: _siteController,
                            prefixIcon: Icons.apartment_outlined,
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            label: 'Empresa',
                            hint: 'Empresa o razon social',
                            controller: _companyController,
                            prefixIcon: Icons.business_center_outlined,
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            label: 'Aprobado por',
                            hint: 'Nombre de quien autoriza',
                            controller: _approvedByController,
                            prefixIcon: Icons.verified_user_outlined,
                          ),
                          const SizedBox(height: 16),
                          InkWell(
                            onTap: _pickReturnDate,
                            borderRadius: BorderRadius.circular(14),
                            child: IgnorePointer(
                              child: CustomTextField(
                                label: 'Fecha de devolucion',
                                hint: 'Selecciona una fecha',
                                controller: _returnDateController,
                                prefixIcon: Icons.date_range_outlined,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            label: 'Observaciones',
                            hint:
                                'Condiciones, accesorios o comentarios del resguardo',
                            controller: _observationsController,
                            prefixIcon: Icons.sticky_note_2_outlined,
                            lines: 4,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Activos a resguardar',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Text(
                                '${_selectedAssetKeys.length} seleccionados',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            label: 'Buscar activo',
                            hint: 'Nombre, serie, inventario o usuario',
                            controller: _assetSearchController,
                            prefixIcon: Icons.search,
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 16),
                          if (_selectedAssets.isNotEmpty)
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _selectedAssets
                                  .map(
                                    (asset) => Chip(
                                      label: Text(
                                        '${asset.typeLabel}: ${asset.name}',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      onDeleted: () {
                                        setState(() {
                                          _selectedAssetKeys.remove(
                                            asset.assetKey,
                                          );
                                        });
                                      },
                                    ),
                                  )
                                  .toList(),
                            ),
                          if (_selectedAssets.isNotEmpty)
                            const SizedBox(height: 12),
                          SizedBox(
                            height: 320,
                            child: filteredAssets.isEmpty
                                ? const Center(
                                    child: Text(
                                      'No hay activos con esa busqueda.',
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: filteredAssets.length,
                                    separatorBuilder: (_, _) =>
                                        const Divider(height: 1),
                                    itemBuilder: (context, index) {
                                      final asset = filteredAssets[index];
                                      final selected = _selectedAssetKeys
                                          .contains(asset.assetKey);
                                      return CheckboxListTile(
                                        value: selected,
                                        controlAffinity:
                                            ListTileControlAffinity.leading,
                                        title: Text(asset.name),
                                        subtitle: Text(
                                          [
                                                asset.typeLabel,
                                                asset.inventoryNumber,
                                                asset.serial,
                                                asset.ownerName,
                                              ]
                                              .where((item) => item.isNotEmpty)
                                              .join(' | '),
                                        ),
                                        onChanged: (value) {
                                          setState(() {
                                            if (value == true) {
                                              _selectedAssetKeys.add(
                                                asset.assetKey,
                                              );
                                            } else {
                                              _selectedAssetKeys.remove(
                                                asset.assetKey,
                                              );
                                            }
                                          });
                                        },
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    CustomButton(
                      label: 'Crear resguardo',
                      onPressed: _submitting ? () {} : _submit,
                      isLoading: _submitting,
                      icon: Icons.save_outlined,
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}
