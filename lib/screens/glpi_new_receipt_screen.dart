import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

import '../models/glpi_models.dart';
import '../models/legacy_models.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_inventory_repository.dart';
import '../services/glpi_tickets_repository.dart';
import '../services/glpi_users_repository.dart';
import '../services/legacy_api_service.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';
import '../services/receipt_pdf_service.dart';
import '../services/receipt_email_service.dart';
import '../services/receipt_notification_config.dart';

class GlpiNewReceiptScreen extends StatefulWidget {
  const GlpiNewReceiptScreen({super.key});

  @override
  State<GlpiNewReceiptScreen> createState() => _GlpiNewReceiptScreenState();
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
  final Set<String> _selectedAssetKeys = <String>{};
  String _movementType = 'Asignacion';
  String _loanType = 'Interno';

  // Legacy employee lookup state
  List<LegacyEmpresa> _empresas = [];
  TextEditingController? _empresaController;
  String? _selectedEmpresaClave;
  String? _selectedEmpresaNombre;
  LegacyEmpleado? _foundEmpleado;
  bool _searchingEmpleado = false;
  bool _hasSearchedEmpleado = false;
  int? _glpiUserId;
  String _glpiUserName = '';

  bool get _canManage {
    final session = GlpiApiService.instance.session.value;
    return session?.canManageReceipts == true || session?.isSuperAdmin == true;
  }

  @override
  void initState() {
    super.initState();
    _assetSearchController.addListener(_onSearchListener);
    _loadEmpresas();
    final session = GlpiApiService.instance.session.value;
    if (session != null) {
      _approvedByController.text = session.displayName;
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
    _searchDebounce = Timer(const Duration(milliseconds: 200), _onSearchChanged);
  }

  Future<void> _onSearchChanged() async {
    final query = _assetSearchController.text.trim();
    if (query.isEmpty) {
      final fresh = await GlpiInventoryRepository.instance.queryAssets(limit: 200);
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
    if (_empresas.isNotEmpty) return;
    try {
      final empresas = await LegacyApiService.instance.getEmpresas();
      if (!mounted) return;
      setState(() => _empresas = empresas);
    } catch (_) {}
  }

  Future<void> _searchEmpleado() async {
    var empresa = _selectedEmpresaClave;
    final clave = _employeeClaveController.text.trim();

    if (empresa == null || empresa.isEmpty) {
      final typed = _empresaController?.text.trim() ?? '';
      if (typed.isNotEmpty && _empresas.isNotEmpty) {
        final match = _empresas.cast<LegacyEmpresa?>().firstWhere(
          (e) =>
              e!.claveEmpresa == typed ||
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
    });

    try {
      LegacyEmpleado? empleado =
          await LegacyApiService.instance.getEmpleado(empresa, clave);
      if (!mounted) return;

      // Try with/without leading zeros
      if (empleado == null && clave.length > 1) {
        final altClave = clave.startsWith('0') ? clave.substring(1) : '0$clave';
        empleado =
            await LegacyApiService.instance.getEmpleado(empresa, altClave);
      }

      if (!mounted) return;

      if (empleado == null) {
        setState(() => _searchingEmpleado = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Empleado no encontrado. Verifica la clave o empresa.'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      _locationController.text = empleado.departamento;
      _departmentController.text = empleado.departamento;
      _positionController.text = empleado.puesto;
      _siteController.text = '';
      _companyController.text =
          _selectedEmpresaNombre ?? empresa;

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
      final users = await GlpiUsersRepository.instance.fetchUsers();
      final nameParts = empleado.nombre.toLowerCase().split(' ');
      final empClave =
          _employeeClaveController.text.trim();

      GlpiUserRecord? match;
      for (final user in users) {
        final displayLower = user.displayName.toLowerCase();
        final allMatch = nameParts
            .every((part) => displayLower.contains(part));
        final empMatch = user.employeeNumber.isNotEmpty &&
            empClave == user.employeeNumber;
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
        });
      }
    } catch (_) {}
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

  List<InventoryAsset> get _selectedAssets => _assets
      .where((asset) => _selectedAssetKeys.contains(asset.assetKey))
      .toList();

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

    final matches = _assets
        .where(
          (asset) =>
              asset.serial.toLowerCase() == scannedValue.toLowerCase() ||
              asset.inventoryNumber.toLowerCase() == scannedValue.toLowerCase(),
        )
        .toList();

    if (matches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se encontro activo con QR: $scannedValue'),
          backgroundColor: AppColors.error,
        ),
      );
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
        _selectedAssetKeys.add(match.assetKey);
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Auto-seleccionados ${matches.length} activo(s)'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _submit() async {
    if (!_canManage) return;

    if (_foundEmpleado == null) {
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
            'El empleado no existe en GLPI. Registralo primero en el catalogo de usuarios.',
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
      final result = await GlpiTicketsRepository.instance.createResguardo(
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
      );

      final code = result['code'];

      // Build receipt data and details
      final receiptDate = DateTime.now().toIso8601String().split('T')[0];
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
        'preparedBy': 'TI Inventory App',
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

        // Upload PDF to GLPI to centralize the digitally signed document immediately
        try {
          if (result['isOffline'] == true) {
            throw const GlpiApiException(
              'El resguardo offline subira documentos al sincronizarse manualmente.',
            );
          }
          await GlpiApiService.instance.uploadDocument(
            itemType: 'Ticket',
            itemId: int.tryParse(result['ticketId'].toString()) ?? _glpiUserId!,
            filename: 'resguardo_${code}_firmado.pdf',
            bytes: pdfBytes,
          );
        } catch (e) {
          debugPrint('Error uploading signed PDF to GLPI: $e');
        }

        final to = _notificationConfig.buildToRecipients(
          employeeEmail: '',
        );
        final cc = _notificationConfig.buildCcRecipients();

        if (kIsWeb) {
          await Printing.sharePdf(
            bytes: pdfBytes,
            filename: 'resguardo_$code.pdf',
          );

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Resguardo generado y descargado correctamente. El envio de correos no esta disponible en web.',
              ),
              backgroundColor: AppColors.success,
            ),
          );
        } else {
          final dir = await getApplicationDocumentsDirectory();
          final pdfFile = File('${dir.path}/resguardo_$code.pdf');
          await pdfFile.writeAsBytes(pdfBytes, flush: true);

          await _emailService.sendReceiptEmail(
            pdfFile: pdfFile,
            to: to,
            cc: cc,
            subject: 'Resguardo $code - $requesterName',
            body:
                'Adjunto el resguardo de activos asignados.\n\nUsuario: $requesterName\nActivos: ${_selectedAssets.length}\nFecha: $receiptDate',
          );

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Resguardo generado y correo enviado a ${to.length} destinatario(s).',
              ),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Resguardo creado con estatus: Firma pendiente.'),
            backgroundColor: AppColors.warning,
          ),
        );
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Resguardo creado y activos asignados correctamente.'),
          backgroundColor: AppColors.success,
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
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
        child: ListView(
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
                    Autocomplete<LegacyEmpresa>(
                      displayStringForOption: (option) =>
                          option.empresaPlaza.isNotEmpty ? option.empresaPlaza : option.nombre,
                      optionsBuilder: (TextEditingValue textEditingValue) {
                        if (textEditingValue.text.isEmpty) {
                          return _empresas;
                        }
                        final query = textEditingValue.text.toLowerCase();
                        return _empresas.where((empresa) {
                          return empresa.nombre.toLowerCase().contains(query) ||
                              empresa.empresaPlaza.toLowerCase().contains(query) ||
                              empresa.claveEmpresa.toLowerCase().contains(query);
                        });
                      },
                      onSelected: (LegacyEmpresa selection) {
                        setState(() {
                          _selectedEmpresaClave = selection.claveEmpresa;
                          _selectedEmpresaNombre = selection.empresaPlaza.isNotEmpty
                              ? selection.empresaPlaza
                              : selection.nombre;
                          _foundEmpleado = null;
                          _hasSearchedEmpleado = false;
                          _glpiUserId = null;
                          _glpiUserName = '';
                        });
                      },
                      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                        _empresaController = controller;
                        return CustomTextField(
                          label: 'Empresa',
                          hint: 'Buscar empresa',
                          controller: controller,
                          focusNode: focusNode,
                          prefixIcon: Icons.business_center_outlined,
                        );
                      },
                    ),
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
                    if (_foundEmpleado != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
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
                                        color: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.color,
                                      ),
                                    ),
                                  if (_foundEmpleado!.departamento.isNotEmpty)
                                    Text(
                                      _foundEmpleado!.departamento,
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.color,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (_glpiUserId != null)
                              const Icon(Icons.check_circle,
                                  color: AppColors.success, size: 20),
                          ],
                        ),
                      ),
                    ] else if (_hasSearchedEmpleado && !_searchingEmpleado) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.error_outline,
                                color: AppColors.error, size: 20),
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
                            suffixIcon: Icons.qr_code_scanner,
                            onSuffixIconPressed: _scanAssetQr,
                            onChanged: (_) => _onSearchChanged(),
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
                                      final isAssigned =
                                          asset.ownerId != null &&
                                          asset.ownerId != 0;
                                      final subtitleLines =
                                          [
                                                asset.typeLabel,
                                                asset.inventoryNumber,
                                                asset.serial,
                                              ]
                                              .where((item) => item.isNotEmpty)
                                              .toList();

                                      return CheckboxListTile(
                                        value: selected,
                                        enabled: !isAssigned,
                                        controlAffinity:
                                            ListTileControlAffinity.leading,
                                        title: Text(
                                          asset.name,
                                          style: TextStyle(
                                            color: isAssigned
                                                ? Colors.grey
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
