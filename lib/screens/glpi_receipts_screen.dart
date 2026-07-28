import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_tickets_repository.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';
import '../routes/app_routes.dart';

class GlpiReceiptsScreen extends StatefulWidget {
  const GlpiReceiptsScreen({super.key});

  @override
  State<GlpiReceiptsScreen> createState() => _GlpiReceiptsScreenState();
}

class _GlpiReceiptsScreenState extends State<GlpiReceiptsScreen> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  bool _loading = false;
  String? _error;
  List<ResguardoRecord> _resguardos = const [];
  bool _hasSearched = false;

  bool get _canManage {
    final session = GlpiApiService.instance.session.value;
    return session?.canManageReceipts == true || session?.isSuperAdmin == true;
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchListener);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchListener);
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchListener() {
    if (_hasSearched) {
      setState(() {});
      return;
    }
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (!_hasSearched && _searchController.text.trim().isNotEmpty) {
        _loadResguardos();
      }
    });
  }

  Future<void> _loadResguardos() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final records = await GlpiTicketsRepository.instance.fetchResguardos(
        forceRefresh: true,
      );
      if (!mounted) return;
      setState(() {
        _resguardos = records;
        _loading = false;
        _hasSearched = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
        _hasSearched = true;
      });
    }
  }

  List<ResguardoRecord> get _filteredResguardos {
    final query = _searchController.text.toLowerCase().trim();
    if (query.isEmpty) return _resguardos;
    return _resguardos.where((record) {
      final assetsText = record.assetLinks
          .map(
            (asset) => '${asset.name} ${asset.inventoryNumber} ${asset.serial}',
          )
          .join(' ')
          .toLowerCase();
      return record.code.toLowerCase().contains(query) ||
          record.ticket.requester.toLowerCase().contains(query) ||
          record.ticket.title.toLowerCase().contains(query) ||
          assetsText.contains(query);
    }).toList();
  }

  Future<void> _editResguardo(ResguardoRecord record) async {
    if (!_canManage) return;

    final movementController = TextEditingController(text: record.movementType);
    final loanController = TextEditingController(text: record.loanType);
    final locationController = TextEditingController(text: record.location);
    final departmentController = TextEditingController(text: record.department);
    final positionController = TextEditingController(text: record.position);
    final siteController = TextEditingController(text: record.site);
    final companyController = TextEditingController(text: record.company);
    final approvedByController = TextEditingController(text: record.approvedBy);
    final returnDateController = TextEditingController(text: record.returnDate);
    final observationsController = TextEditingController(
      text: record.observations,
    );

    final didSave = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        var saving = false;
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Editar ${record.code}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: saving
                              ? null
                              : () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    CustomTextField(
                      label: 'Tipo de movimiento',
                      hint: 'Asignacion, prestamo o reasignacion',
                      controller: movementController,
                      prefixIcon: Icons.swap_horiz_outlined,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Tipo de prestamo',
                      hint: 'Interno, temporal o permanente',
                      controller: loanController,
                      prefixIcon: Icons.category_outlined,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Ubicacion',
                      hint: 'Ubicacion',
                      controller: locationController,
                      prefixIcon: Icons.location_on_outlined,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Departamento',
                      hint: 'Departamento',
                      controller: departmentController,
                      prefixIcon: Icons.account_tree_outlined,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Puesto',
                      hint: 'Puesto',
                      controller: positionController,
                      prefixIcon: Icons.work_outline,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Sede',
                      hint: 'Sede',
                      controller: siteController,
                      prefixIcon: Icons.apartment_outlined,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Empresa',
                      hint: 'Empresa',
                      controller: companyController,
                      prefixIcon: Icons.business_center_outlined,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Aprobado por',
                      hint: 'Nombre del autorizador',
                      controller: approvedByController,
                      prefixIcon: Icons.verified_user_outlined,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Fecha de devolucion',
                      hint: 'YYYY-MM-DD',
                      controller: returnDateController,
                      prefixIcon: Icons.date_range_outlined,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Observaciones',
                      hint: 'Observaciones del resguardo',
                      controller: observationsController,
                      prefixIcon: Icons.sticky_note_2_outlined,
                      lines: 4,
                    ),
                    const SizedBox(height: 20),
                    if (record.signatureStatus == SignatureStatus.pending) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.primaryBlue.withValues(alpha: 0.1),
                          ),
                        ),
                        child: Column(
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  color: AppColors.primaryBlue,
                                  size: 20,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Este resguardo no tiene firma digital. Puedes adjuntar un documento escaneado aquí.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pop(
                                  context,
                                ); // Cerrar sheet para abrir selector
                                _uploadSignatureDocument(record);
                              },
                              icon: const Icon(Icons.upload_file),
                              label: const Text('Adjuntar documento firmado'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    CustomButton(
                      label: 'Guardar cambios',
                      onPressed: saving
                          ? () {}
                          : () async {
                              setSheetState(() => saving = true);
                              try {
                                await GlpiTicketsRepository.instance
                                    .updateResguardo(
                                      record: record,
                                      movementType: movementController.text,
                                      loanType: loanController.text,
                                      location: locationController.text,
                                      department: departmentController.text,
                                      position: positionController.text,
                                      site: siteController.text,
                                      company: companyController.text,
                                      approvedBy: approvedByController.text,
                                      returnDate: returnDateController.text,
                                      observations: observationsController.text,
                                      signatureStatus: record.signatureStatus,
                                      receiptStatus: record.receiptStatus,
                                    );
                                if (!context.mounted) return;
                                Navigator.pop(context, true);
                              } catch (error) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(error.toString()),
                                    backgroundColor: AppColors.error,
                                  ),
                                );
                                setSheetState(() => saving = false);
                              }
                            },
                      isLoading: saving,
                      icon: Icons.save_outlined,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (didSave == true) {
      await _loadResguardos();
    }
  }

  Future<void> _deleteResguardo(ResguardoRecord record) async {
    if (!_canManage) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar resguardo'),
        content: Text('Se eliminara el resguardo ${record.code}.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Eliminar',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await GlpiTicketsRepository.instance.deleteTicket(record.ticket.id);
      if (!mounted) return;
      await _loadResguardos();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Resguardo eliminado correctamente.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _uploadSignatureDocument(ResguardoRecord record) async {
    if (!_canManage) return;

    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    final bytes =
        file.bytes ?? (kIsWeb ? null : await File(file.path!).readAsBytes());

    if (bytes == null) return;

    // Validar tamano (ej: limite 5MB sugerido)
    if (bytes.lengthInBytes > 5 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'El archivo excede el limite de 5MB. Por favor elige otro.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    // Obtener ID del usuario, intentando recuperarlo del modelo robustecido o fallando con gracia
    final userId = record.ticket.requesterId;

    if (userId == null || userId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se pudo identificar el ID del usuario en GLPI. El resguardo puede estar huerfano.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      // Subir archivo a GLPI
      await GlpiApiService.instance.uploadDocument(
        itemType: 'Ticket',
        itemId: record.ticket.id,
        filename: file.name,
        bytes: bytes,
      );

      // Actualizar estatus del ticket
      await GlpiTicketsRepository.instance.updateResguardo(
        record: record,
        movementType: record.movementType,
        loanType: record.loanType,
        location: record.location,
        department: record.department,
        position: record.position,
        site: record.site,
        company: record.company,
        approvedBy: record.approvedBy,
        returnDate: record.returnDate,
        observations: record.observations,
        signatureStatus: SignatureStatus.signed, // Estatus cambia a firmado
        receiptStatus: ReceiptStatus.signedDocumentUploaded,
      );

      if (!mounted) return;
      await _loadResguardos();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Documento firmado adjunto y estatus actualizado.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al subir documento: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _scanReceiptQr() async {
    final value = await showQrScannerDialog(
      context,
      title: 'Escanear resguardo',
      subtitle: 'Escanea el QR impreso en el PDF del resguardo.',
    );
    if (value == null || value.trim().isEmpty || !mounted) return;
    final code = value.trim();

    if (!_hasSearched) {
      await _loadResguardos();
    }

    if (!mounted) return;
    final match = _resguardos
        .where((record) => record.code.toLowerCase() == code.toLowerCase())
        .cast<ResguardoRecord?>()
        .firstWhere((record) => record != null, orElse: () => null);
    if (match != null) {
      Navigator.of(
        context,
      ).pushNamed(AppRoutes.receiptDetail, arguments: match);
      return;
    }
    setState(() => _searchController.text = code);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('No se abrio directo; se filtro por $code.'),
        backgroundColor: AppColors.warning,
      ),
    );
  }

  Future<void> _returnResguardo(ResguardoRecord record) async {
    if (!_canManage || record.isReturned) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Registrar devolucion'),
        content: Text(
          'Se quitaran ${record.assetLinks.length} activo(s) del usuario ${record.ticket.requester} y el resguardo quedara como devuelto.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Registrar devolucion'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _loading = true);
    try {
      await GlpiTicketsRepository.instance.returnResguardo(record);
      if (!mounted) return;
      await _loadResguardos();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Devolucion registrada y activos liberados.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error'), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredResguardos;
    final session = GlpiApiService.instance.session.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resguardos'),
        actions: [
          IconButton(
            onPressed: _loadResguardos,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: _canManage
          ? FloatingActionButton.extended(
              onPressed: () async {
                final created = await Navigator.of(
                  context,
                ).pushNamed('/new_receipt');
                if (created == true) {
                  await _loadResguardos();
                }
              },
              icon: const Icon(Icons.note_add_outlined),
              label: const Text('Nuevo'),
            )
          : null,
      body: AnimatedBackground(
        child: RefreshIndicator(
          onRefresh: _loadResguardos,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const AppHeroHeader(
                title: 'Resguardos por usuario',
                subtitle:
                    'Consulta y busca resguardos por codigo, nombre del usuario o activos vinculados.',
                icon: Icons.assignment_ind_outlined,
              ),
              if (_hasSearched) ...[
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    AppHeaderBadge(
                      icon: Icons.assignment_outlined,
                      label: '${_resguardos.length} resguardos',
                    ),
                    AppHeaderBadge(
                      icon: Icons.warning_amber_outlined,
                      label:
                          '${_resguardos.where((item) => item.isOverdue).length} vencidos',
                    ),
                    AppHeaderBadge(
                      icon: Icons.event_available_outlined,
                      label:
                          '${_resguardos.where((item) => item.isDueSoon).length} por vencer',
                    ),
                    AppHeaderBadge(
                      icon: Icons.domain_outlined,
                      label: session?.activeEntityName ?? 'Sin entidad',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              _ResguardoNotice(canManage: _canManage),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Buscar resguardo',
                hint:
                    'Codigo, usuario, nombre del activo o numero de inventario',
                controller: _searchController,
                prefixIcon: Icons.search,
                suffixIcon: Icons.qr_code_scanner,
                onSuffixIconPressed: _scanReceiptQr,
              ),
              const SizedBox(height: 16),
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_error != null)
                _ReceiptEmptyState(
                  icon: Icons.error_outline,
                  color: AppColors.error,
                  title: 'No fue posible cargar resguardos',
                  message: _error!,
                )
              else if (!_hasSearched)
                _ReceiptEmptyState(
                  icon: Icons.search_outlined,
                  color: AppColors.primaryBlue,
                  title: 'Busca resguardos',
                  message: !_canManage
                      ? 'Usa el buscador o presiona el icono de refrescar para cargar resguardos.'
                      : 'Usa el buscador, presiona el icono de refrescar o crea un resguardo nuevo.',
                )
              else if (filtered.isEmpty)
                const _ReceiptEmptyState(
                  icon: Icons.search_off_outlined,
                  color: AppColors.primaryBlue,
                  title: 'Sin resultados',
                  message: 'No encontramos resguardos con esa busqueda.',
                )
              else
                ...filtered.map(
                  (record) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ReceiptCard(
                      record: record,
                      canManage: _canManage,
                      onEdit: () => _editResguardo(record),
                      onDelete: () => _deleteResguardo(record),
                      onUploadSignature: () => _uploadSignatureDocument(record),
                      onReturn: () => _returnResguardo(record),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReceiptCard extends StatelessWidget {
  const _ReceiptCard({
    required this.record,
    required this.canManage,
    required this.onEdit,
    required this.onDelete,
    required this.onUploadSignature,
    required this.onReturn,
  });

  final ResguardoRecord record;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onUploadSignature;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.of(
          context,
        ).pushNamed(AppRoutes.receiptDetail, arguments: record);
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.code,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(record.ticket.requester),
                    ],
                  ),
                ),
                if (canManage)
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') onEdit();
                      if (value == 'delete') onDelete();
                      if (value == 'upload') onUploadSignature();
                      if (value == 'return') onReturn();
                    },
                    itemBuilder: (context) => [
                      if (record.signatureStatus == SignatureStatus.pending)
                        const PopupMenuItem(
                          value: 'upload',
                          child: Text(
                            'Adjuntar doc. firmado',
                            style: TextStyle(color: AppColors.primaryBlue),
                          ),
                        ),
                      if (!record.isReturned)
                        const PopupMenuItem(
                          value: 'return',
                          child: Text('Registrar devolucion'),
                        ),
                      const PopupMenuItem(value: 'edit', child: Text('Editar')),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Eliminar'),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: record.signatureStatus == SignatureStatus.signed
                        ? AppColors.success.withValues(alpha: 0.15)
                        : AppColors.warning.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        record.signatureStatus == SignatureStatus.signed
                            ? Icons.check_circle_outline
                            : Icons.pending_actions_outlined,
                        size: 16,
                        color: record.signatureStatus == SignatureStatus.signed
                            ? AppColors.success
                            : AppColors.warning,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        record.signatureStatus == SignatureStatus.signed
                            ? 'Firmado'
                            : 'Firma pendiente',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color:
                              record.signatureStatus == SignatureStatus.signed
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _statusColor(record).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    record.isOverdue
                        ? 'Vencido'
                        : record.isDueSoon
                        ? 'Por vencer'
                        : record.receiptStatus.label,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _statusColor(record),
                    ),
                  ),
                ),
                _ReceiptBadge(label: 'Movimiento', value: record.movementType),
                _ReceiptBadge(label: 'Prestamo', value: record.loanType),
                _ReceiptBadge(
                  label: 'Ubicacion',
                  value: record.location.isEmpty ? 'N/D' : record.location,
                ),
                _ReceiptBadge(
                  label: 'Empresa',
                  value: record.company.isEmpty ? 'N/D' : record.company,
                ),
                _ReceiptBadge(
                  label: 'Fecha',
                  value: record.ticket.date.isEmpty
                      ? 'N/D'
                      : record.ticket.date,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Activos:',
              style: TextStyle(
                color: Theme.of(context).textTheme.bodySmall?.color,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: record.assetLinks
                  .map(
                    (asset) => Chip(
                      label: Text(
                        asset.inventoryNumber.isNotEmpty
                            ? '${asset.typeLabel}: ${asset.name} (${asset.inventoryNumber})'
                            : '${asset.typeLabel}: ${asset.name}',
                      ),
                    ),
                  )
                  .toList(),
            ),
            if (record.observations.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(record.observations),
            ],
          ],
        ),
      ),
    );
  }
}

Color _statusColor(ResguardoRecord record) {
  if (record.receiptStatus == ReceiptStatus.returned) return AppColors.success;
  if (record.receiptStatus == ReceiptStatus.cancelled) return AppColors.error;
  if (record.isOverdue) return AppColors.error;
  if (record.isDueSoon) return AppColors.warning;
  if (record.receiptStatus == ReceiptStatus.pendingSignature) {
    return AppColors.warning;
  }
  return AppColors.primaryBlue;
}

class _ReceiptBadge extends StatelessWidget {
  const _ReceiptBadge({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text('$label: $value'),
    );
  }
}

class _ResguardoNotice extends StatelessWidget {
  const _ResguardoNotice({required this.canManage});

  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final color = canManage ? AppColors.success : AppColors.warning;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            canManage
                ? Icons.assignment_turned_in_outlined
                : Icons.visibility_outlined,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              canManage
                  ? 'Tu perfil puede crear, editar y borrar resguardos, ademas de reasignar activos a usuarios.'
                  : 'Tu perfil puede consultar resguardos y buscar movimientos, pero no administrarlos.',
              style: TextStyle(color: color, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptEmptyState extends StatelessWidget {
  const _ReceiptEmptyState({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 40),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
