import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:uuid/uuid.dart';

import '../models/glpi_models.dart';
import '../models/legacy_models.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_inventory_repository.dart';
import '../services/glpi_offline_repository.dart';
import '../services/glpi_tickets_repository.dart';
import '../services/glpi_users_repository.dart';
import '../services/colaborador_api_service.dart';
import '../themes/app_colors.dart';
import '../themes/app_tokens.dart';
import '../widgets/index.dart';
import '../services/receipt_pdf_service.dart';
import '../services/receipt_email_service.dart';
import '../services/receipt_folio_generator.dart';
import '../services/receipt_local_artifact_store.dart';
import '../services/receipt_notification_config.dart';
import '../services/receipt_sync_models.dart';
import '../services/offline_reference_models.dart';
import '../services/asset_qr_service.dart';

class GlpiNewReceiptScreen extends StatefulWidget {
  const GlpiNewReceiptScreen({super.key, this.initialScannedCode});

  final String? initialScannedCode;

  @override
  State<GlpiNewReceiptScreen> createState() => _GlpiNewReceiptScreenState();
}

class _GlpiUserPickerDialog extends StatefulWidget {
  const _GlpiUserPickerDialog();

  @override
  State<_GlpiUserPickerDialog> createState() => _GlpiUserPickerDialogState();
}

class _GlpiUserPickerDialogState extends State<_GlpiUserPickerDialog> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<GlpiUserRecord> _results = const [];
  bool _loading = false;
  String? _error;
  int _generation = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _search);
  }

  Future<void> _search() async {
    final query = _controller.text.trim();
    final generation = ++_generation;
    if (query.length < 2) {
      setState(() {
        _results = const [];
        _loading = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await GlpiUsersRepository.instance.searchUsers(
        query,
        limit: 20,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Responsable GLPI'),
      content: SizedBox(
        width: 560,
        height: 430,
        child: Column(
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              onChanged: _onChanged,
              decoration: const InputDecoration(
                labelText: 'Nombre, login, correo, entidad o ubicacion',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            if (_loading) const LinearProgressIndicator(minHeight: 2),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(appUserSafeError(_error)),
              ),
            Expanded(
              child: _results.isEmpty
                  ? Center(
                      child: Text(
                        _controller.text.trim().length < 2
                            ? 'Escribe al menos 2 caracteres.'
                            : _loading
                            ? 'Buscando...'
                            : 'Sin coincidencias.',
                      ),
                    )
                  : ListView.builder(
                      itemCount: _results.length,
                      itemBuilder: (context, index) {
                        final user = _results[index];
                        return Material(
                          type: MaterialType.transparency,
                          child: ListTile(
                            title: Text(user.displayName),
                            subtitle: Text(
                              [
                                user.login,
                                user.email,
                                user.entity,
                                user.location,
                              ].where((value) => value.isNotEmpty).join(' · '),
                            ),
                            onTap: () => Navigator.pop(context, user),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}

class _GlpiNewReceiptScreenState extends State<GlpiNewReceiptScreen> {
  final _assetSearchController = TextEditingController();
  final _employeeClaveController = TextEditingController();
  final _locationController = TextEditingController();
  final _departmentController = TextEditingController();
  final _positionController = TextEditingController();
  final _siteController = TextEditingController();
  final _companyController = TextEditingController();
  final _approvedByController = TextEditingController();
  final _returnDateController = TextEditingController();
  final _observationsController = TextEditingController();
  Timer? _searchDebounce;

  final ReceiptPdfService _pdfService = ReceiptPdfService();
  final ReceiptEmailService _emailService = ReceiptEmailService();
  final ReceiptNotificationConfig _notificationConfig =
      const ReceiptNotificationConfig();

  bool _submitting = false;
  List<InventoryAsset> _assets = const [];
  final Map<String, InventoryAsset> _selectedAssetsByKey =
      <String, InventoryAsset>{};
  String _movementType = 'Asignacion';
  String _loanType = 'Interno';

  // Legacy employee lookup state
  List<LegacyEmpresa> _empresas = [];
  bool _loadingEmpresas = false;
  String? _empresasError;
  TextEditingController? _empresaController;
  String? _selectedEmpresaClave;
  String? _selectedEmpresaNombre;
  LegacyEmpleado? _foundEmpleado;
  bool _searchingEmpleado = false;
  bool _hasSearchedEmpleado = false;
  int? _glpiUserId;
  String _glpiUserName = '';
  String _glpiUserEmail = '';
  ManualUserCapture? _manualUser;
  final Map<String, ManualAssetCapture> _manualAssetsByKey = {};
  GlpiUserRecord? _technician;

  bool get _canManage {
    final session = GlpiApiService.instance.session.value;
    return session?.canManageReceipts == true || session?.isSuperAdmin == true;
  }

  String _empresaOptionLabel(LegacyEmpresa empresa) {
    final description = empresa.empresaPlaza.isNotEmpty
        ? empresa.empresaPlaza
        : empresa.nombre;
    return '${empresa.claveEmpresa} · $description';
  }

  @override
  void initState() {
    super.initState();
    _assetSearchController.addListener(_onSearchListener);
    _onSearchChanged();
    _loadEmpresas();
    final session = GlpiApiService.instance.session.value;
    if (session != null) {
      _approvedByController.text = session.displayName;
      unawaited(_loadTechnician(session));
    }
    final initialCode = widget.initialScannedCode;
    if (initialCode != null && initialCode.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _captureManualAsset(prefilledCode: initialCode);
      });
    }
  }

  Future<void> _loadTechnician(GlpiSession session) async {
    final userId = session.userId;
    if (userId == null || userId <= 0) return;
    final fallback = GlpiUserRecord.fromMap(<String, dynamic>{
      'id': userId,
      'name': session.loginName,
      'completename': session.displayName,
      'profiles_id_dropdown': session.profileName,
      'entities_id_dropdown': session.activeEntityName,
      'is_active': 1,
    });
    try {
      final detail = await GlpiUsersRepository.instance.fetchUserDetail(
        userId,
        fallback: fallback,
      );
      if (!mounted) return;
      setState(() {
        _technician = detail;
        if (_approvedByController.text.trim().isEmpty) {
          _approvedByController.text = detail.displayName;
        }
      });
    } catch (_) {
      if (mounted) setState(() => _technician = fallback);
    }
  }

  @override
  void dispose() {
    _assetSearchController.removeListener(_onSearchListener);
    _searchDebounce?.cancel();
    _assetSearchController.dispose();
    _employeeClaveController.dispose();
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

  void _onSearchListener() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(
      const Duration(milliseconds: 300),
      _onSearchChanged,
    );
  }

  Future<void> _onSearchChanged() async {
    final query = _assetSearchController.text.trim();
    if (query.isEmpty) {
      final fresh = await GlpiInventoryRepository.instance.queryAssets(
        limit: 200,
      );
      if (!mounted) return;
      setState(() => _assets = fresh);
      return;
    }
    final results = await GlpiInventoryRepository.instance.queryAssets(
      query: query,
      limit: 50,
    );
    if (!mounted) return;
    setState(() => _assets = results);
  }

  Future<void> _loadEmpresas() async {
    if (_loadingEmpresas) return;
    setState(() {
      _loadingEmpresas = true;
      _empresasError = null;
    });
    try {
      final empresas = await ColaboradorApiService.instance.getEmpresas();
      if (!mounted) return;
      setState(() {
        _empresas = empresas;
        _loadingEmpresas = false;
        _empresasError = empresas.isEmpty
            ? 'GLPI no devolvio empresas disponibles.'
            : null;
      });
    } on ColaboradorApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingEmpresas = false;
        _empresasError = error.message;
      });
    }
  }

  Future<void> _searchEmpleado() async {
    var empresa = _selectedEmpresaClave;
    final clave = _employeeClaveController.text.trim();

    if (empresa == null || empresa.isEmpty) {
      final typed = _empresaController?.text.trim() ?? '';
      if (typed.isNotEmpty && _empresas.isNotEmpty) {
        final match = _empresas.cast<LegacyEmpresa?>().firstWhere(
          (e) =>
              e!.claveEmpresa.toLowerCase() == typed.toLowerCase() ||
              e.nombre.toLowerCase().contains(typed.toLowerCase()) ||
              e.empresaPlaza.toLowerCase().contains(typed.toLowerCase()),
          orElse: () => null,
        );
        if (match != null) {
          empresa = match.claveEmpresa;
          _selectedEmpresaClave = match.claveEmpresa;
          _selectedEmpresaNombre = match.empresaPlaza.isNotEmpty
              ? match.empresaPlaza
              : match.nombre;
        }
      }
    }

    if (empresa == null || empresa.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona o escribe una empresa valida.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    if (clave.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ingresa la clave del empleado.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _searchingEmpleado = true;
      _hasSearchedEmpleado = true;
      _foundEmpleado = null;
      _glpiUserId = null;
      _glpiUserName = '';
      _glpiUserEmail = '';
    });

    try {
      LegacyEmpleado? empleado = await ColaboradorApiService.instance
          .getEmpleado(empresa, clave);
      if (!mounted) return;

      // Try with/without leading zeros
      if (empleado == null && clave.length > 1) {
        final altClave = clave.startsWith('0') ? clave.substring(1) : '0$clave';
        empleado = await ColaboradorApiService.instance.getEmpleado(
          empresa,
          altClave,
        );
      }

      if (!mounted) return;

      if (empleado == null) {
        setState(() => _searchingEmpleado = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Empleado no encontrado. Verifica la clave o empresa.',
            ),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      _locationController.text = empleado.departamento;
      _departmentController.text = empleado.departamento;
      _positionController.text = empleado.puesto;
      _siteController.text = empleado.division;
      _companyController.text = _selectedEmpresaNombre ?? empresa;

      setState(() {
        _foundEmpleado = empleado;
        _searchingEmpleado = false;
      });

      await _matchGlpiUser(empleado);
    } catch (e) {
      if (!mounted) return;
      setState(() => _searchingEmpleado = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al buscar empleado: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _matchGlpiUser(LegacyEmpleado empleado) async {
    try {
      final queries = <String>{
        empleado.nombre.trim(),
        _employeeClaveController.text.trim(),
      }.where((value) => value.isNotEmpty);
      final pages = await Future.wait(
        queries.map(
          (query) => GlpiUsersRepository.instance.searchUsers(query, limit: 20),
        ),
      );
      final usersById = <int, GlpiUserRecord>{
        for (final users in pages)
          for (final user in users) user.id: user,
      };
      final users = usersById.values;
      final nameParts = empleado.nombre.toLowerCase().split(' ');
      final empClave = _employeeClaveController.text.trim();

      GlpiUserRecord? match;
      for (final user in users) {
        final displayLower = user.displayName.toLowerCase();
        final allMatch = nameParts.every((part) => displayLower.contains(part));
        final empMatch =
            user.employeeNumber.isNotEmpty && empClave == user.employeeNumber;
        if (allMatch || empMatch) {
          match = user;
          break;
        }
      }

      if (match != null && mounted) {
        final m = match;
        setState(() {
          _glpiUserId = m.id;
          _glpiUserName = m.displayName;
          _glpiUserEmail = m.email;
        });
        return;
      }

      if (!mounted) return;
      final created = await ColaboradorApiService.instance.ensureGlpiUser(
        empleado.claveEmpresa,
        empleado.claveEmpleado,
      );
      if (!mounted) return;
      setState(() {
        _glpiUserId = created.id;
        _glpiUserName = created.displayName;
        _glpiUserEmail = '';
      });
      if (created.created) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Colaborador registrado automaticamente en GLPI como ${created.login}.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'No fue posible registrar al colaborador en GLPI: $error',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _selectGlpiUser() async {
    final selected = await showDialog<GlpiUserRecord>(
      context: context,
      builder: (context) => const _GlpiUserPickerDialog(),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _foundEmpleado = null;
      _hasSearchedEmpleado = false;
      _manualUser = null;
      _glpiUserId = selected.id;
      _glpiUserName = selected.displayName;
      _glpiUserEmail = selected.email;
      _employeeClaveController.text = selected.employeeNumber;
      _locationController.text = selected.location;
      _departmentController.text = selected.department;
      _positionController.text = selected.title;
      _companyController.text = selected.company;
    });
  }

  List<InventoryAsset> get _filteredAssets {
    final query = _assetSearchController.text.toLowerCase().trim();
    final allAssets = _assets;
    if (query.isEmpty) return allAssets.take(100).toList();
    return allAssets.where((asset) {
      return asset.name.toLowerCase().contains(query) ||
          asset.serial.toLowerCase().contains(query) ||
          asset.inventoryNumber.toLowerCase().contains(query) ||
          asset.ownerName.toLowerCase().contains(query);
    }).toList();
  }

  List<InventoryAsset> get _selectedAssets =>
      _selectedAssetsByKey.values.toList(growable: false);

  Future<void> _pickReturnDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = await showDatePicker(
      context: context,
      initialDate: today.add(const Duration(days: 30)),
      firstDate: today,
      lastDate: DateTime(today.year + 5, today.month, today.day),
    );
    if (selected == null) return;

    setState(() {
      _returnDateController.text =
          '${selected.year}-${selected.month.toString().padLeft(2, '0')}-${selected.day.toString().padLeft(2, '0')}';
    });
  }

  Future<void> _scanAssetQr() async {
    final scannedValue = await showQrScannerDialog(
      context,
      title: 'Escanear activo',
      subtitle:
          'Escanea QR del equipo para auto-seleccionarlo (serie/inventario).',
    );
    if (scannedValue == null || scannedValue.isEmpty || !mounted) return;

    final matches = await _findAssetsForCode(scannedValue);
    if (!mounted) return;

    if (matches.isEmpty) {
      final register = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('QR no encontrado'),
          content: Text(
            'No existe un activo para “$scannedValue”. Puedes conservarlo '
            'localmente para validarlo cuando GLPI esté disponible.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Registrar manualmente'),
            ),
          ],
        ),
      );
      if (register == true && mounted) {
        await _captureManualAsset(prefilledCode: scannedValue);
      }
      return;
    }

    final alreadyAssigned = matches
        .where((a) => a.ownerId != null && a.ownerId != 0)
        .toList();
    if (alreadyAssigned.isNotEmpty) {
      final owners = alreadyAssigned
          .map((a) => '${a.name} (${a.ownerName})')
          .join(', ');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Activo(s) ya asignados: $owners. Retorne el equipo primero si desea reasignarlo.',
          ),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() {
      for (final match in matches) {
        _selectedAssetsByKey[match.assetKey] = match;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Auto-seleccionados ${matches.length} activo(s)'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<List<InventoryAsset>> _findAssetsForCode(String scannedValue) async {
    final reference = const AssetQrService().decode(scannedValue);
    if (reference != null) {
      try {
        final raw = await GlpiApiService.instance.getItem(
          reference.itemType,
          reference.id,
        );
        return [
          InventoryAsset.fromMap({
            ...raw,
            '_appItemType': reference.itemType,
          }, itemType: reference.itemType),
        ];
      } on Object {
        return const [];
      }
    }
    final candidates = await GlpiInventoryRepository.instance.queryAssets(
      query: scannedValue,
      limit: 50,
    );
    final normalized = scannedValue.toLowerCase();
    return candidates
        .where(
          (asset) =>
              asset.serial.toLowerCase() == normalized ||
              asset.inventoryNumber.toLowerCase() == normalized,
        )
        .toList(growable: false);
  }

  Future<void> _scanMultipleAssets() async {
    final codes = await showMultiQrScannerDialog(context);
    if (codes == null || codes.isEmpty || !mounted) return;
    final found = <InventoryAsset>[];
    final missing = <String>[];
    for (var offset = 0; offset < codes.length; offset += 4) {
      final chunk = codes.skip(offset).take(4).toList();
      final results = await Future.wait(chunk.map(_findAssetsForCode));
      for (var index = 0; index < chunk.length; index++) {
        if (results[index].isEmpty) {
          missing.add(chunk[index]);
        } else {
          found.addAll(results[index]);
        }
      }
    }
    if (!mounted) return;
    setState(() {
      for (final asset in found) {
        _selectedAssetsByKey.putIfAbsent(asset.assetKey, () => asset);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${found.length} activos encontrados; ${missing.length} pendientes.',
        ),
        backgroundColor: missing.isEmpty
            ? AppColors.success
            : AppColors.warning,
      ),
    );
    if (missing.isNotEmpty &&
        GlpiOfflineRepository.instance.isOfflineMode.value &&
        mounted) {
      await _captureManualAsset(prefilledCode: missing.first);
    }
  }

  Future<void> _captureManualUser() async {
    if (!GlpiOfflineRepository.instance.isOfflineMode.value) return;
    final name = TextEditingController(text: _manualUser?.name ?? '');
    final employee = TextEditingController(
      text: _manualUser?.employeeNumber ?? _employeeClaveController.text,
    );
    final email = TextEditingController(text: _manualUser?.email ?? '');
    final location = TextEditingController(
      text: _manualUser?.location ?? _locationController.text,
    );
    final entity = TextEditingController(
      text: _manualUser?.entity ?? _companyController.text,
    );
    final notes = TextEditingController(text: _manualUser?.observations ?? '');
    final result = await showDialog<ManualUserCapture>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Usuario manual offline'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Nombre *'),
              ),
              TextField(
                controller: employee,
                decoration: const InputDecoration(
                  labelText: 'Número de colaborador *',
                ),
              ),
              TextField(
                controller: email,
                decoration: const InputDecoration(labelText: 'Correo'),
              ),
              TextField(
                controller: location,
                decoration: const InputDecoration(labelText: 'Ubicación'),
              ),
              TextField(
                controller: entity,
                decoration: const InputDecoration(labelText: 'Entidad'),
              ),
              TextField(
                controller: notes,
                decoration: const InputDecoration(labelText: 'Observaciones'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (name.text.trim().isEmpty || employee.text.trim().isEmpty) {
                return;
              }
              Navigator.pop(
                context,
                ManualUserCapture(
                  name: name.text.trim(),
                  employeeNumber: employee.text.trim(),
                  email: email.text.trim(),
                  location: location.text.trim(),
                  entity: entity.text.trim(),
                  observations: notes.text.trim(),
                ),
              );
            },
            child: const Text('Conservar localmente'),
          ),
        ],
      ),
    );
    for (final controller in [name, employee, email, location, entity, notes]) {
      controller.dispose();
    }
    if (result == null || !mounted) return;
    setState(() {
      _manualUser = result;
      _foundEmpleado = null;
      _glpiUserId = 0;
      _glpiUserName = result.name;
      _glpiUserEmail = result.email;
      _employeeClaveController.text = result.employeeNumber;
      _locationController.text = result.location;
      _companyController.text = result.entity;
    });
  }

  Future<void> _captureManualAsset({String prefilledCode = ''}) async {
    if (!GlpiOfflineRepository.instance.isOfflineMode.value) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Activa el modo offline para conservar una captura manual.',
          ),
        ),
      );
      return;
    }
    final inventory = TextEditingController(text: prefilledCode);
    final serial = TextEditingController();
    final type = TextEditingController(text: 'Computer');
    final manufacturer = TextEditingController();
    final model = TextEditingController();
    final location = TextEditingController(text: _locationController.text);
    final notes = TextEditingController();
    final capture = await showDialog<ManualAssetCapture>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Activo manual offline'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: inventory,
                decoration: const InputDecoration(
                  labelText: 'Código inventario *',
                ),
              ),
              TextField(
                controller: serial,
                decoration: const InputDecoration(labelText: 'Serie'),
              ),
              TextField(
                controller: type,
                decoration: const InputDecoration(labelText: 'Tipo *'),
              ),
              TextField(
                controller: manufacturer,
                decoration: const InputDecoration(
                  labelText: 'Marca / fabricante',
                ),
              ),
              TextField(
                controller: model,
                decoration: const InputDecoration(labelText: 'Modelo'),
              ),
              TextField(
                controller: location,
                decoration: const InputDecoration(labelText: 'Ubicación'),
              ),
              TextField(
                controller: notes,
                decoration: const InputDecoration(labelText: 'Observaciones'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (inventory.text.trim().isEmpty || type.text.trim().isEmpty) {
                return;
              }
              Navigator.pop(
                context,
                ManualAssetCapture(
                  inventoryNumber: inventory.text.trim(),
                  serial: serial.text.trim(),
                  type: type.text.trim(),
                  manufacturer: manufacturer.text.trim(),
                  model: model.text.trim(),
                  location: location.text.trim(),
                  observations: notes.text.trim(),
                ),
              );
            },
            child: const Text('Conservar localmente'),
          ),
        ],
      ),
    );
    for (final controller in [
      inventory,
      serial,
      type,
      manufacturer,
      model,
      location,
      notes,
    ]) {
      controller.dispose();
    }
    if (capture == null || !mounted) return;
    final localId = -DateTime.now().microsecondsSinceEpoch;
    final asset = InventoryAsset(
      id: localId,
      itemType: capture.type,
      typeLabel: capture.type,
      name: capture.inventoryNumber,
      serial: capture.serial,
      inventoryNumber: capture.inventoryNumber,
      status: 'Pendiente de validación',
      statusId: null,
      entity: '',
      location: capture.location,
      locationId: null,
      manufacturer: capture.manufacturer,
      manufacturerId: null,
      model: capture.model,
      modelId: null,
      ownerName: 'Sin asignar',
      ownerId: null,
      comment: capture.observations,
      raw: capture.toJson(),
    );
    setState(() {
      _selectedAssetsByKey[asset.assetKey] = asset;
      _manualAssetsByKey[asset.assetKey] = capture;
    });
  }

  Future<void> _submit() async {
    if (!_canManage) return;

    if (_foundEmpleado == null && _manualUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Busca y selecciona un empleado primero.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_glpiUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'GLPI no pudo crear o relacionar el usuario de catalogo. Revisa los permisos del perfil y vuelve a buscarlo.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_selectedAssetsByKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona al menos un activo para el resguardo.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final signNow = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Capturar firmas digitales?'),
        content: const Text(
          'Puedes firmar digitalmente en este momento, o bien omitir el paso y dejar el resguardo con estatus "Firma pendiente" para subir el documento escaneado después.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false), // Skip
            child: const Text('Omitir por ahora'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true), // Sign
            child: const Text('Firmar ahora'),
          ),
        ],
      ),
    );

    if (signNow == null || !mounted) return;

    Uint8List? responsibleSignature;
    Uint8List? elaboratedSignature;
    Uint8List? approvedSignature;

    final requesterName = _glpiUserName.isNotEmpty
        ? _glpiUserName
        : _foundEmpleado!.nombre;

    if (signNow) {
      responsibleSignature = await showSignaturePadDialog(
        context,
        title: 'Firma del responsable',
        subtitle: 'Firma de $requesterName',
      );
      if (responsibleSignature == null || !mounted) return;

      elaboratedSignature = await showSignaturePadDialog(
        context,
        title: 'Firma de quien elabora',
        subtitle: 'T.I. / Entrega',
      );
      if (elaboratedSignature == null || !mounted) return;

      approvedSignature = await showSignaturePadDialog(
        context,
        title: 'Vo.Bo. Departamento',
        subtitle: _approvedByController.text.isNotEmpty
            ? 'Autorizado por ${_approvedByController.text}'
            : 'Firma del aprobador',
      );
      if (approvedSignature == null || !mounted) return;
    }

    setState(() => _submitting = true);
    try {
      final capturedAt = DateTime.now();
      final localUuid = const Uuid().v4();
      final code = ReceiptFolioGenerator.generate();
      late Map<String, dynamic> result;

      Future<Map<String, dynamic>> createReceipt(
        ReceiptSyncDocument? document,
      ) {
        return GlpiTicketsRepository.instance.createResguardo(
          requesterUserId: _glpiUserId!,
          requesterName: requesterName,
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
          signatureStatus: signNow
              ? SignatureStatus.signed
              : SignatureStatus.pending,
          localUuid: localUuid,
          code: code,
          fieldTimestamp: capturedAt,
          document: document,
          manualUser: _manualUser,
          manualAssetsByKey: _manualAssetsByKey,
          syncInBackground: true,
        );
      }

      // Build receipt data and details
      final receiptDate = capturedAt.toIso8601String().split('T')[0];
      final activeSession = GlpiApiService.instance.session.value;
      final Map<String, String> receiptData = {
        'folio': code.toString(),
        'employeeName': requesterName,
        'employeeNumber': _employeeClaveController.text,
        'position': _positionController.text,
        'department': _departmentController.text,
        'receiptDate': receiptDate,
        'returnDate': _returnDateController.text,
        'movementType': _movementType,
        'loanType': _loanType,
        'site': _siteController.text,
        'company': _companyController.text,
        'approvedBy': _approvedByController.text,
        'preparedBy':
            _technician?.displayName ?? activeSession?.displayName ?? 'T.I.',
        'technicianLogin': _technician?.login ?? activeSession?.loginName ?? '',
        'technicianProfile':
            _technician?.profileName ?? activeSession?.profileName ?? '',
        'technicianEntity':
            _technician?.entity ?? activeSession?.activeEntityName ?? '',
        'observations': _observationsController.text,
      };

      final detailRows = _selectedAssets
          .map<Map<String, String>>(
            (asset) => {
              'cantidad': '1',
              'descripcion': '${asset.typeLabel} ${asset.name}',
              'serie': asset.serial,
              'interno': asset.inventoryNumber,
              'estatus': asset.status,
              'devolucion': _returnDateController.text.isEmpty
                  ? 'Pendiente'
                  : _returnDateController.text,
              'observaciones': asset.comment.isEmpty ? '' : asset.comment,
            },
          )
          .toList();
      if (signNow &&
          responsibleSignature != null &&
          elaboratedSignature != null &&
          approvedSignature != null) {
        // Generate PDF Bytes
        final pdfBytes = await _pdfService.generateReceiptPdf(
          receiptData: receiptData,
          detailRows: detailRows,
          responsibleSignature: responsibleSignature,
          elaboratedSignature: elaboratedSignature,
          approvedSignature: approvedSignature,
          qrPayload: code.toString(),
        );

        final document = await const ReceiptLocalArtifactStore().persist(
          localUuid: localUuid,
          filename: 'resguardo_${code}_firmado.pdf',
          pdfBytes: pdfBytes,
          signatures: {
            'responsable': responsibleSignature,
            'elabora': elaboratedSignature,
            'aprueba': approvedSignature,
          },
        );
        result = await createReceipt(document);
        final isSyncing = result['isSyncing'] == true;

        final to = _notificationConfig.buildToRecipients(
          employeeEmail: _glpiUserEmail,
        );
        final cc = _notificationConfig.buildCcRecipients();

        if (kIsWeb) {
          await Printing.sharePdf(
            bytes: pdfBytes,
            filename: 'resguardo_$code.pdf',
          );

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result['isOffline'] == true
                    ? 'Resguardo, firmas y PDF conservados offline.'
                    : isSyncing
                    ? 'Resguardo guardado localmente; GLPI se sincroniza en segundo plano.'
                    : 'PDF firmado almacenado en GLPI. El SMTP no esta disponible en web.',
              ),
              backgroundColor: result['isOffline'] == true
                  ? AppColors.warning
                  : AppColors.success,
            ),
          );
        } else if (result['isOffline'] != true && !isSyncing) {
          final pdfFile = File(document.localPath);

          var emailSent = false;
          String? emailError;
          try {
            await _emailService.sendReceiptEmail(
              pdfFile: pdfFile,
              to: to,
              cc: cc,
              subject: 'Resguardo $code - $requesterName',
              body:
                  'Adjunto el resguardo de activos asignados.\n\nUsuario: $requesterName\nActivos: ${_selectedAssets.length}\nFecha: $receiptDate',
            );
            emailSent = true;
            await GlpiOfflineRepository.instance.markReceiptEmailSent(
              localUuid,
            );
          } catch (error) {
            emailError = error.toString();
            debugPrint('No se pudo enviar el resguardo $code: $error');
          }

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                emailSent
                    ? 'Resguardo generado y correo enviado a ${to.length} destinatario(s).'
                    : 'Resguardo guardado. El correo no se envio: $emailError',
              ),
              backgroundColor: emailSent
                  ? AppColors.success
                  : AppColors.warning,
            ),
          );
        } else if (isSyncing) {
          unawaited(
            _sendEmailAfterSynchronization(
              localUuid: localUuid,
              pdfFile: File(document.localPath),
              to: to,
              cc: cc,
              code: code,
              requesterName: requesterName,
              receiptDate: receiptDate,
            ),
          );
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Resguardo y PDF guardados localmente. Puedes continuar; GLPI se sincroniza en segundo plano.',
              ),
              backgroundColor: AppColors.success,
            ),
          );
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Resguardo, firmas y PDF guardados localmente. Tras sincronizar, el correo quedara disponible para reenvio desde el detalle.',
              ),
              backgroundColor: AppColors.warning,
            ),
          );
        }
      } else {
        result = await createReceipt(null);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Resguardo creado con estatus: Firma pendiente.'),
            backgroundColor: AppColors.warning,
          ),
        );
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['isOffline'] == true
                ? 'Resguardo $code pendiente de sincronizacion.'
                : result['isSyncing'] == true
                ? 'Resguardo $code guardado localmente y sincronizando con GLPI.'
                : 'Resguardo $code creado y verificado correctamente.',
          ),
          backgroundColor: result['isOffline'] == true
              ? AppColors.warning
              : AppColors.success,
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appUserSafeError(error.toString())),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _sendEmailAfterSynchronization({
    required String localUuid,
    required File pdfFile,
    required List<String> to,
    required List<String> cc,
    required String code,
    required String requesterName,
    required String receiptDate,
  }) async {
    final synchronized = await GlpiOfflineRepository.instance.syncReceiptJob(
      localUuid,
      manualRetry: true,
    );
    if (synchronized.stage != ReceiptSyncStage.completed) return;
    try {
      await _emailService.sendReceiptEmail(
        pdfFile: pdfFile,
        to: to,
        cc: cc,
        subject: 'Resguardo $code - $requesterName',
        body:
            'Adjunto el resguardo de activos asignados.\n\nUsuario: $requesterName\nActivos: ${synchronized.assets.length}\nFecha: $receiptDate',
      );
      await GlpiOfflineRepository.instance.markReceiptEmailSent(localUuid);
    } catch (error) {
      debugPrint('No se pudo enviar el resguardo $code: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredAssets = _filteredAssets;
    final responsibleReady = _glpiUserId != null || _manualUser != null;
    final assetsReady = _selectedAssetsByKey.isNotEmpty;
    final dataReady =
        _movementType.isNotEmpty &&
        _loanType.isNotEmpty &&
        _locationController.text.trim().isNotEmpty;
    final completedSteps = <int>{
      if (responsibleReady) 0,
      if (assetsReady) 1,
      if (dataReady) 2,
    };
    final activeStep = !responsibleReady
        ? 0
        : !assetsReady
        ? 1
        : !dataReady
        ? 2
        : 3;

    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo resguardo')),
      body: AnimatedBackground(
        child: AppPageList(
          padding: const EdgeInsets.all(16),
          children: [
            const AppHeroHeader(
              title: 'Asignacion de activos',
              subtitle:
                  'Crea un resguardo y vincula los equipos seleccionados al usuario.',
              icon: Icons.assignment_outlined,
            ),
            const SizedBox(height: 16),
            _ReceiptStepOverview(
              activeStep: activeStep,
              completedSteps: completedSteps,
            ),
            const SizedBox(height: AppSpacing.md),
            if (!_canManage)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.10),
                  borderRadius: AppRadius.largeBorder,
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
                  borderRadius: AppRadius.largeBorder,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AppSectionHeader(
                      title: '1. Responsable',
                      subtitle:
                          'Selecciona a la persona que recibirá los activos.',
                      icon: Icons.person_outline,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Autocomplete<LegacyEmpresa>(
                      displayStringForOption: _empresaOptionLabel,
                      optionsBuilder: (TextEditingValue textEditingValue) {
                        if (textEditingValue.text.isEmpty) {
                          return _empresas;
                        }
                        final query = textEditingValue.text.toLowerCase();
                        return _empresas.where((empresa) {
                          return empresa.nombre.toLowerCase().contains(query) ||
                              empresa.empresaPlaza.toLowerCase().contains(
                                query,
                              ) ||
                              empresa.claveEmpresa.toLowerCase().contains(
                                query,
                              );
                        });
                      },
                      onSelected: (LegacyEmpresa selection) {
                        setState(() {
                          _selectedEmpresaClave = selection.claveEmpresa;
                          _selectedEmpresaNombre =
                              selection.empresaPlaza.isNotEmpty
                              ? selection.empresaPlaza
                              : selection.nombre;
                          _foundEmpleado = null;
                          _hasSearchedEmpleado = false;
                          _glpiUserId = null;
                          _glpiUserName = '';
                          _manualUser = null;
                        });
                      },
                      fieldViewBuilder:
                          (context, controller, focusNode, onFieldSubmitted) {
                            _empresaController = controller;
                            return CustomTextField(
                              label: 'Empresa',
                              hint: 'Buscar empresa',
                              controller: controller,
                              focusNode: focusNode,
                              prefixIcon: Icons.business_center_outlined,
                              onChanged: (value) {
                                final selectedKey = _selectedEmpresaClave;
                                final selected = _empresas
                                    .cast<LegacyEmpresa?>()
                                    .firstWhere(
                                      (item) =>
                                          item?.claveEmpresa == selectedKey,
                                      orElse: () => null,
                                    );
                                if (selected != null &&
                                    value != _empresaOptionLabel(selected)) {
                                  setState(() {
                                    _selectedEmpresaClave = null;
                                    _selectedEmpresaNombre = null;
                                    _foundEmpleado = null;
                                    _hasSearchedEmpleado = false;
                                  });
                                }
                              },
                            );
                          },
                    ),
                    if (_loadingEmpresas) ...[
                      const SizedBox(height: 8),
                      const LinearProgressIndicator(),
                    ],
                    if (_empresasError != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _empresasError!,
                              style: const TextStyle(color: AppColors.error),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _loadEmpresas,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: CustomTextField(
                            label: 'Clave empleado',
                            hint: 'Numero de nomina',
                            controller: _employeeClaveController,
                            prefixIcon: Icons.badge_outlined,
                            onChanged: (_) {
                              if (_hasSearchedEmpleado) {
                                setState(() {
                                  _foundEmpleado = null;
                                  _hasSearchedEmpleado = false;
                                  _glpiUserId = null;
                                  _glpiUserName = '';
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          height: 52,
                          child: _searchingEmpleado
                              ? const Center(child: CircularProgressIndicator())
                              : FilledButton.icon(
                                  onPressed: _searchEmpleado,
                                  icon: const Icon(Icons.search),
                                  label: const Text('Buscar'),
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: _selectGlpiUser,
                        icon: const Icon(Icons.manage_search_outlined),
                        label: const Text(
                          'Seleccionar responsable directamente de GLPI',
                        ),
                      ),
                    ),
                    if (_foundEmpleado != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.08),
                          borderRadius: AppRadius.mediumBorder,
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.person, color: AppColors.success),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _foundEmpleado!.nombre,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                  if (_foundEmpleado!.puesto.isNotEmpty)
                                    Text(
                                      _foundEmpleado!.puesto,
                                      style: TextStyle(
                                        color: Theme.of(
                                          context,
                                        ).textTheme.bodySmall?.color,
                                      ),
                                    ),
                                  if (_foundEmpleado!.departamento.isNotEmpty)
                                    Text(
                                      _foundEmpleado!.departamento,
                                      style: TextStyle(
                                        color: Theme.of(
                                          context,
                                        ).textTheme.bodySmall?.color,
                                      ),
                                    ),
                                  if (_foundEmpleado!.division.isNotEmpty)
                                    Text(
                                      'Division: ${_foundEmpleado!.division}',
                                    ),
                                  if (_foundEmpleado!.centroCosto.isNotEmpty)
                                    Text(
                                      'Centro de costo: ${_foundEmpleado!.centroCosto}',
                                    ),
                                ],
                              ),
                            ),
                            if (_glpiUserId != null)
                              const Icon(
                                Icons.check_circle,
                                color: AppColors.success,
                                size: 20,
                              ),
                          ],
                        ),
                      ),
                    ] else if (_glpiUserId != null) ...[
                      const SizedBox(height: 12),
                      Material(
                        type: MaterialType.transparency,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                          ),
                          leading: const Icon(
                            Icons.verified_user_outlined,
                            color: AppColors.success,
                          ),
                          title: Text(_glpiUserName),
                          subtitle: Text(
                            _glpiUserEmail.isEmpty
                                ? 'Responsable GLPI #$_glpiUserId'
                                : _glpiUserEmail,
                          ),
                          trailing: const Icon(
                            Icons.check_circle,
                            color: AppColors.success,
                          ),
                        ),
                      ),
                    ] else if (_hasSearchedEmpleado && !_searchingEmpleado) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.08),
                          borderRadius: AppRadius.mediumBorder,
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: AppColors.error,
                              size: 20,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Empleado no encontrado',
                                style: TextStyle(color: AppColors.error),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (GlpiOfflineRepository.instance.isOfflineMode.value) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _captureManualUser,
                        icon: const Icon(Icons.person_add_alt_outlined),
                        label: Text(
                          _manualUser == null
                              ? 'Capturar usuario manual para validar después'
                              : 'Editar usuario manual (pendiente de validación)',
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    const Divider(),
                    const SizedBox(height: AppSpacing.lg),
                    const AppSectionHeader(
                      title: '3. Datos del resguardo',
                      subtitle:
                          'Define movimiento, ubicación y condiciones de la asignación.',
                      icon: Icons.description_outlined,
                    ),
                    const SizedBox(height: AppSpacing.md),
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
                                () => _movementType = value ?? 'Asignacion',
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
                              setState(() => _loanType = value ?? 'Interno');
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
                      borderRadius: AppRadius.mediumBorder,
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
                  borderRadius: AppRadius.largeBorder,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSectionHeader(
                      title: '2. Activos',
                      subtitle:
                          'Busca, escanea y confirma los equipos que se asignarán.',
                      icon: Icons.inventory_2_outlined,
                      trailing: AppStatusChip(
                        label: '${_selectedAssetsByKey.length} seleccionados',
                        icon: Icons.checklist_outlined,
                        tone: _selectedAssetsByKey.isEmpty
                            ? AppStatusTone.neutral
                            : AppStatusTone.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: 'Buscar activo',
                      hint: 'Nombre, serie, inventario o usuario',
                      controller: _assetSearchController,
                      prefixIcon: Icons.search,
                      suffixIcon: Icons.qr_code_scanner,
                      onSuffixIconPressed: _scanAssetQr,
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: _scanMultipleAssets,
                        icon: const Icon(Icons.qr_code_scanner),
                        label: const Text('Escaneo múltiple continuo'),
                      ),
                    ),
                    if (GlpiOfflineRepository.instance.isOfflineMode.value)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _captureManualAsset,
                          icon: const Icon(Icons.add_box_outlined),
                          label: const Text(
                            'Capturar activo manual para validar después',
                          ),
                        ),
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
                                    _selectedAssetsByKey.remove(asset.assetKey);
                                    _manualAssetsByKey.remove(asset.assetKey);
                                  });
                                },
                              ),
                            )
                            .toList(),
                      ),
                    if (_selectedAssets.isNotEmpty) const SizedBox(height: 12),
                    SizedBox(
                      height: 320,
                      child: filteredAssets.isEmpty
                          ? const Center(
                              child: Text('No hay activos con esa busqueda.'),
                            )
                          : ListView.separated(
                              itemCount: filteredAssets.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final asset = filteredAssets[index];
                                final selected = _selectedAssetsByKey
                                    .containsKey(asset.assetKey);
                                final isAssigned =
                                    asset.ownerId != null && asset.ownerId != 0;
                                final subtitleLines = [
                                  asset.typeLabel,
                                  asset.inventoryNumber,
                                  asset.serial,
                                ].where((item) => item.isNotEmpty).toList();

                                return Material(
                                  type: MaterialType.transparency,
                                  child: CheckboxListTile(
                                    value: selected,
                                    enabled: !isAssigned,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    title: Text(
                                      asset.name,
                                      style: TextStyle(
                                        color: isAssigned
                                            ? Theme.of(
                                                context,
                                              ).colorScheme.onSurfaceVariant
                                            : null,
                                        decoration: isAssigned
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(subtitleLines.join(' | ')),
                                        if (isAssigned)
                                          Text(
                                            'Ya asignado a: ${asset.ownerName}',
                                            style: const TextStyle(
                                              color: AppColors.error,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                      ],
                                    ),
                                    onChanged: isAssigned
                                        ? null
                                        : (value) {
                                            setState(() {
                                              if (value == true) {
                                                _selectedAssetsByKey[asset
                                                        .assetKey] =
                                                    asset;
                                              } else {
                                                _selectedAssetsByKey.remove(
                                                  asset.assetKey,
                                                );
                                              }
                                            });
                                          },
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSectionHeader(
                      title: '4–6. Firmas, revisión y confirmación',
                      subtitle:
                          'Al continuar podrás capturar las tres firmas o dejar el documento pendiente. Después revisarás la confirmación y el estado de sincronización.',
                      icon: Icons.draw_outlined,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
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

class _ReceiptStepOverview extends StatelessWidget {
  const _ReceiptStepOverview({
    required this.activeStep,
    required this.completedSteps,
  });

  final int activeStep;
  final Set<int> completedSteps;

  static const _steps = [
    ('Responsable', Icons.person_outline),
    ('Activos', Icons.inventory_2_outlined),
    ('Datos', Icons.description_outlined),
    ('Firmas', Icons.draw_outlined),
    ('Revisión', Icons.fact_check_outlined),
    ('Confirmación', Icons.task_alt_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 720;
          final children = [
            for (var index = 0; index < _steps.length; index++)
              _ReceiptStepItem(
                number: index + 1,
                label: _steps[index].$1,
                icon: _steps[index].$2,
                completed: completedSteps.contains(index),
                active: index == activeStep,
              ),
          ];
          if (compact) {
            return Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: children,
            );
          }
          return Row(
            children: [
              for (var index = 0; index < children.length; index++) ...[
                Expanded(child: children[index]),
                if (index < children.length - 1)
                  Container(width: 20, height: 1, color: scheme.outlineVariant),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ReceiptStepItem extends StatelessWidget {
  const _ReceiptStepItem({
    required this.number,
    required this.label,
    required this.icon,
    required this.completed,
    required this.active,
  });

  final int number;
  final String label;
  final IconData icon;
  final bool completed;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = completed || active
        ? scheme.primary
        : scheme.onSurfaceVariant;
    return Semantics(
      label:
          'Paso $number: $label. ${completed
              ? 'Completado'
              : active
              ? 'Actual'
              : 'Pendiente'}',
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: active ? scheme.primaryContainer : Colors.transparent,
          borderRadius: AppRadius.smallBorder,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              completed ? Icons.check_circle_outline : icon,
              size: AppSizes.icon,
              color: color,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              '$number $label',
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
