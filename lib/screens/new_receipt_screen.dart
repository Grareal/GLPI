import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

import '../services/index.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class NewReceiptScreen extends StatefulWidget {
  const NewReceiptScreen({super.key});

  @override
  State<NewReceiptScreen> createState() => _NewReceiptScreenState();
}

class _NewReceiptScreenState extends State<NewReceiptScreen> {
  late TextEditingController _companyController;
  late TextEditingController _employeeNumberController;
  late TextEditingController _folioController;
  late TextEditingController _nameController;
  late TextEditingController _positionController;
  late TextEditingController _departmentController;
  late TextEditingController _divisionController;
  late TextEditingController _employeeEmailController;
  late TextEditingController _receiptDateController;
  late TextEditingController _returnDateController;
  late TextEditingController _fileController;
  late TextEditingController _observationsController;

  String _movementType = 'Asignacion';
  String _loanType = 'Interno';
  String _location = 'CAMPO DE GOLF';
  String _approvedBy = 'VICTOR HERNANDEZ URBAN';
  String _site = 'Nuevo Vallarta Nayarit';
  bool _isLoading = false;
  Uint8List? _responsibleSignature;
  Uint8List? _preparedSignature;
  Uint8List? _approvalSignature;

  final ReceiptPdfService _receiptPdfService = ReceiptPdfService();
  final ReceiptEmailService _receiptEmailService = ReceiptEmailService();
  final ReceiptNotificationConfig _notificationConfig =
      const ReceiptNotificationConfig();

  final List<Map<String, String>> _detailRows = [
    {
      'cantidad': '1',
      'descripcion': 'Laptop Dell Latitude',
      'serie': 'DL5440-88921',
      'interno': 'INT-1001',
      'estatus': 'Activo',
      'ubicacion': 'Campo de Golf',
      'devolucion': 'Pendiente',
      'observaciones': 'Equipo de trabajo',
    },
  ];

  @override
  void initState() {
    super.initState();
    _companyController = TextEditingController();
    _employeeNumberController = TextEditingController();
    _folioController = TextEditingController();
    _nameController = TextEditingController();
    _positionController = TextEditingController();
    _departmentController = TextEditingController();
    _divisionController = TextEditingController();
    _employeeEmailController = TextEditingController();
    _receiptDateController = TextEditingController(text: '2026-04-06');
    _returnDateController = TextEditingController();
    _fileController = TextEditingController();
    _observationsController = TextEditingController();
  }

  @override
  void dispose() {
    _companyController.dispose();
    _employeeNumberController.dispose();
    _folioController.dispose();
    _nameController.dispose();
    _positionController.dispose();
    _departmentController.dispose();
    _divisionController.dispose();
    _employeeEmailController.dispose();
    _receiptDateController.dispose();
    _returnDateController.dispose();
    _fileController.dispose();
    _observationsController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();

    if (_folioController.text.trim().isEmpty ||
        _nameController.text.trim().isEmpty ||
        _detailRows.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Completa al menos folio, nombre del colaborador y un articulo.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final pdfBytes = await _receiptPdfService.generateReceiptPdf(
        receiptData: _buildReceiptData(),
        detailRows: _detailRows,
        responsibleSignature: _responsibleSignature,
        elaboratedSignature: _preparedSignature,
        approvedSignature: _approvalSignature,
      );

      final toRecipients = _notificationConfig.buildToRecipients(
        employeeEmail: _employeeEmailController.text,
      );
      final ccRecipients = _notificationConfig.buildCcRecipients();

      if (kIsWeb) {
        await Printing.sharePdf(bytes: pdfBytes, filename: 'resguardo_${_folioController.text.trim()}.pdf');
      
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Resguardo generado y descargado correctamente. El envio de correos no esta disponible en web.'),
            backgroundColor: AppColors.success,
          ),
        );
      } else {
        final dir = await getApplicationDocumentsDirectory();
        final pdfFile = File('${dir.path}/resguardo_${_folioController.text.trim()}.pdf');
        await pdfFile.writeAsBytes(pdfBytes, flush: true);

        _fileController.text = pdfFile.path;

        await _receiptEmailService.sendReceiptEmail(
          pdfFile: pdfFile,
          to: toRecipients,
          cc: ccRecipients,
          subject: 'Resguardo ${_folioController.text.trim()}',
          body: _buildEmailBody(),
        );

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Resguardo generado y correo enviado a ${toRecipients.length} destinatario(s).',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No fue posible generar o enviar el resguardo: $error'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Map<String, String> _buildReceiptData() {
    return {
      'company': _companyController.text.trim(),
      'employeeNumber': _employeeNumberController.text.trim(),
      'folio': _folioController.text.trim(),
      'employeeName': _nameController.text.trim(),
      'position': _positionController.text.trim(),
      'department': _departmentController.text.trim(),
      'division': _divisionController.text.trim(),
      'receiptDate': _receiptDateController.text.trim(),
      'returnDate': _returnDateController.text.trim(),
      'movementType': _movementType,
      'loanType': _loanType,
      'site': _site,
      'approvedBy': _approvedBy,
      'preparedBy': 'Departamento de T.I.',
      'observations': _observationsController.text.trim(),
    };
  }

  String _buildEmailBody() {
    final employeeEmail = _employeeEmailController.text.trim();
    final employeeLine = employeeEmail.isEmpty
        ? 'El colaborador no cuenta con correo empresarial registrado.'
        : 'Correo del colaborador: $employeeEmail';

    return [
      'Se adjunta el PDF del resguardo ${_folioController.text.trim()}.',
      '',
      'Colaborador: ${_nameController.text.trim()}',
      'Numero de empleado: ${_employeeNumberController.text.trim()}',
      employeeLine,
      'Tipo de movimiento: $_movementType',
      'Tipo de prestamo: $_loanType',
    ].join('\n');
  }

  Future<void> _captureSignature(_SignatureSlot slot) async {
    final bytes = await showSignaturePadDialog(
      context,
      title: slot.title,
      subtitle: 'Firma directamente en la pantalla para insertarla en el PDF.',
    );

    if (!mounted || bytes == null) return;

    setState(() {
      if (slot == _SignatureSlot.responsible) {
        _responsibleSignature = bytes;
      } else if (slot == _SignatureSlot.prepared) {
        _preparedSignature = bytes;
      } else {
        _approvalSignature = bytes;
      }
    });
  }

  void _clearSignatures() {
    setState(() {
      _responsibleSignature = null;
      _preparedSignature = null;
      _approvalSignature = null;
    });
  }

  Future<void> _scanArticleQr(TextEditingController controller) async {
    final scannedValue = await showQrScannerDialog(
      context,
      title: 'Escanear articulo',
      subtitle: 'Escanea el QR del equipo para capturar su numero de serie.',
    );

    if (!mounted || scannedValue == null || scannedValue.isEmpty) return;

    controller.text = scannedValue;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('QR capturado: $scannedValue'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  void _addArticleFromSearch({
    required String descripcion,
    required String noSerie,
    required String noInterno,
  }) {
    setState(() {
      _detailRows.insert(0, {
        'cantidad': '1',
        'descripcion': descripcion,
        'serie': noSerie,
        'interno': noInterno,
        'estatus': 'Activo',
        'ubicacion': _location,
        'devolucion': _returnDateController.text.isEmpty
            ? 'Pendiente'
            : _returnDateController.text,
        'observaciones': _observationsController.text.isEmpty
            ? 'Articulo agregado desde la busqueda.'
            : _observationsController.text,
      });
    });
  }

  Future<void> _showEditArticleModal(int index) async {
    final item = _detailRows[index];
    final cantidadController = TextEditingController(
      text: item['cantidad'] ?? '',
    );
    final descripcionController = TextEditingController(
      text: item['descripcion'] ?? '',
    );
    final serieController = TextEditingController(text: item['serie'] ?? '');
    final internoController = TextEditingController(
      text: item['interno'] ?? '',
    );
    final ubicacionController = TextEditingController(
      text: item['ubicacion'] ?? '',
    );
    final devolucionController = TextEditingController(
      text: item['devolucion'] ?? '',
    );
    final observacionesController = TextEditingController(
      text: item['observaciones'] ?? '',
    );

    final updatedItem = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720, maxHeight: 700),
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
                              'Editar articulo resguardado',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Ajusta la informacion del articulo agregado al resguardo.',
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
                          label: 'Cantidad',
                          hint: 'Cantidad',
                          controller: cantidadController,
                          prefixIcon: Icons.format_list_numbered,
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'Descripcion',
                          hint: 'Descripcion',
                          controller: descripcionController,
                          prefixIcon: Icons.inventory_2_outlined,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'No. Serie',
                          hint: 'No. Serie',
                          controller: serieController,
                          prefixIcon: Icons.qr_code_2_outlined,
                          suffixIcon: Icons.camera_alt_outlined,
                          onSuffixIconPressed: () {
                            _scanArticleQr(serieController);
                          },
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
                          label: 'Ubicacion',
                          hint: 'Ubicacion',
                          controller: ubicacionController,
                          prefixIcon: Icons.place_outlined,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'Fecha Devolucion',
                          hint: 'Fecha Devolucion',
                          controller: devolucionController,
                          prefixIcon: Icons.event_outlined,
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
                              'cantidad': cantidadController.text,
                              'descripcion': descripcionController.text,
                              'serie': serieController.text,
                              'interno': internoController.text,
                              'estatus': item['estatus'] ?? 'Activo',
                              'ubicacion': ubicacionController.text,
                              'devolucion': devolucionController.text,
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

    if (!mounted || updatedItem == null) return;

    setState(() {
      _detailRows[index] = updatedItem;
    });
  }

  Future<void> _showArticleSearchModal() async {
    final searchController = TextEditingController();
    String selectedCriteria = 'No. Serie';

    final selectedItem = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.all(20),
              child: Container(
                constraints: const BoxConstraints(
                  maxWidth: 760,
                  maxHeight: 620,
                ),
                decoration: BoxDecoration(
                  color:
                      Theme.of(context).dialogTheme.backgroundColor ??
                      Theme.of(context).cardColor,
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
                              Icons.search_rounded,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Busqueda de articulos',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Busca articulos disponibles para agregarlos al resguardo.',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.88),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(context),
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
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? const Color(0xFF111826)
                                    : Colors.grey[100],
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.primaryBlue.withValues(
                                    alpha: 0.08,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).cardColor,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        'Busqueda de articulo',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      child: Text(
                                        'Selecciona un articulo',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Colors.grey[500],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? const Color(0xFF111826)
                                    : Colors.grey[50],
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: AppColors.primaryBlue.withValues(
                                    alpha: 0.08,
                                  ),
                                ),
                              ),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final stacked = constraints.maxWidth < 560;
                                  if (stacked) {
                                    return Column(
                                      children: [
                                        _SelectField(
                                          label: 'Criterio de busqueda',
                                          value: selectedCriteria,
                                          icon: Icons.filter_alt_outlined,
                                          items: const [
                                            'No. Serie',
                                            'Descripcion',
                                            'No. Interno',
                                          ],
                                          onChanged: (value) {
                                            if (value != null) {
                                              setModalState(() {
                                                selectedCriteria = value;
                                              });
                                            }
                                          },
                                        ),
                                        const SizedBox(height: 16),
                                        _ActionField(
                                          label: 'Buscar articulo',
                                          hint: 'Articulo',
                                          controller: searchController,
                                          prefixIcon:
                                              Icons.inventory_2_outlined,
                                          iconButton: Icons.search,
                                          trailingIcon:
                                              selectedCriteria == 'No. Serie'
                                              ? Icons.camera_alt_outlined
                                              : null,
                                          onTrailingIconPressed:
                                              selectedCriteria == 'No. Serie'
                                              ? () {
                                                  _scanArticleQr(
                                                    searchController,
                                                  );
                                                }
                                              : null,
                                          onIconPressed: () {},
                                        ),
                                      ],
                                    );
                                  }

                                  return Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: _SelectField(
                                          label: 'Criterio de busqueda',
                                          value: selectedCriteria,
                                          icon: Icons.filter_alt_outlined,
                                          items: const [
                                            'No. Serie',
                                            'Descripcion',
                                            'No. Interno',
                                          ],
                                          onChanged: (value) {
                                            if (value != null) {
                                              setModalState(() {
                                                selectedCriteria = value;
                                              });
                                            }
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        flex: 2,
                                        child: _ActionField(
                                          label: 'Buscar articulo',
                                          hint: 'Articulo',
                                          controller: searchController,
                                          prefixIcon:
                                              Icons.inventory_2_outlined,
                                          iconButton: Icons.search,
                                          trailingIcon:
                                              selectedCriteria == 'No. Serie'
                                              ? Icons.camera_alt_outlined
                                              : null,
                                          onTrailingIconPressed:
                                              selectedCriteria == 'No. Serie'
                                              ? () {
                                                  _scanArticleQr(
                                                    searchController,
                                                  );
                                                }
                                              : null,
                                          onIconPressed: () {},
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 18),
                            Container(
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: AppColors.primaryBlue.withValues(
                                    alpha: 0.08,
                                  ),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color:
                                          Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? const Color(0xFF121A27)
                                          : Colors.grey[50],
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(18),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Resultados',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                              color: Theme.of(
                                                context,
                                              ).textTheme.titleLarge?.color,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '1 articulo encontrado',
                                          style: TextStyle(
                                            color: Theme.of(
                                              context,
                                            ).textTheme.bodyMedium?.color,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SingleChildScrollView(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      8,
                                      16,
                                      16,
                                    ),
                                    child: Column(
                                      children: [
                                        _ArticleSearchResultCard(
                                          descripcion: 'Laptop Dell Latitude',
                                          marca: 'Dell',
                                          modelo: '5440',
                                          noSerie: 'DL5440-88921',
                                          noInterno: 'INT-1001',
                                          razonSocial: 'Empresa A',
                                          noFactura: 'FAC-3321',
                                          ordenCompra: 'OC-1042',
                                          onExtract: () {
                                            Navigator.pop(context, {
                                              'descripcion':
                                                  'Laptop Dell Latitude',
                                              'noSerie': 'DL5440-88921',
                                              'noInterno': 'INT-1001',
                                            });
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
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
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Salir'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (!mounted || selectedItem == null) return;

    _addArticleFromSearch(
      descripcion: selectedItem['descripcion'] ?? '',
      noSerie: selectedItem['noSerie'] ?? '',
      noInterno: selectedItem['noInterno'] ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo Resguardo')),
      body: AnimatedBackground(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTopBanner(),
              const SizedBox(height: 16),
              _buildBadgeRow(),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: Theme.of(context).brightness == Brightness.dark
                            ? 0.24
                            : 0.12,
                      ),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionTitle(
                      title: 'Datos de resguardo',
                      subtitle:
                          'Relaciona empresa, empleado y folio para generar el documento.',
                      icon: Icons.assignment_outlined,
                    ),
                    const SizedBox(height: 18),
                    _buildResponsiveFields(
                      children: [
                        _ActionField(
                          label: 'Empresa',
                          hint: 'Empresa',
                          controller: _companyController,
                          prefixIcon: Icons.domain,
                          buttonLabel: 'Nuevo',
                          onButtonPressed: () {},
                        ),
                        _ActionField(
                          label: 'No. Empleado',
                          hint: 'No. Empleado',
                          controller: _employeeNumberController,
                          prefixIcon: Icons.badge_outlined,
                          iconButton: Icons.search,
                          onIconPressed: () {},
                        ),
                        _ActionField(
                          label: 'Folio Resguardo',
                          hint: 'Folio Resguardo',
                          controller: _folioController,
                          prefixIcon: Icons.receipt_long_outlined,
                          iconButton: Icons.search,
                          trailingIcon: Icons.keyboard_arrow_down,
                          onIconPressed: () {},
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Divider(height: 1),
                    const SizedBox(height: 24),
                    _SectionTitle(
                      title: 'Informacion del colaborador',
                      subtitle:
                          'Captura el detalle general del usuario y las condiciones del prestamo.',
                      icon: Icons.person_outline_rounded,
                    ),
                    const SizedBox(height: 18),
                    _buildResponsiveFields(
                      children: [
                        CustomTextField(
                          label: 'Nombre',
                          hint: 'Nombre Empleado',
                          controller: _nameController,
                          prefixIcon: Icons.person,
                        ),
                        CustomTextField(
                          label: 'Puesto',
                          hint: 'Puesto',
                          controller: _positionController,
                          prefixIcon: Icons.work_outline,
                        ),
                        CustomTextField(
                          label: 'Departamento',
                          hint: 'Departamento',
                          controller: _departmentController,
                          prefixIcon: Icons.apartment,
                        ),
                        CustomTextField(
                          label: 'Division',
                          hint: 'Division',
                          controller: _divisionController,
                          prefixIcon: Icons.account_tree_outlined,
                        ),
                        CustomTextField(
                          label: 'Correo Empresa',
                          hint: 'correo@empresa.com',
                          controller: _employeeEmailController,
                          prefixIcon: Icons.alternate_email_outlined,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        _ActionField(
                          label: 'Fecha Resguardo',
                          hint: 'Fecha Resguardo',
                          controller: _receiptDateController,
                          prefixIcon: Icons.event_outlined,
                          iconButton: Icons.calendar_month_outlined,
                          onIconPressed: () {},
                        ),
                        _SelectField(
                          label: 'Tipo Movimiento',
                          value: _movementType,
                          icon: Icons.sync_alt_outlined,
                          items: const ['Asignacion', 'Prestamo', 'Devolucion'],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _movementType = value);
                            }
                          },
                        ),
                        _ActionField(
                          label: 'Fecha Devolucion',
                          hint: 'Fecha Devolucion',
                          controller: _returnDateController,
                          prefixIcon: Icons.event_busy_outlined,
                          iconButton: Icons.calendar_month_outlined,
                          onIconPressed: () {},
                        ),
                        _SelectField(
                          label: 'Tipo Prestamo',
                          value: _loanType,
                          icon: Icons.swap_horiz_outlined,
                          items: const ['Interno', 'Temporal', 'Externo'],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _loanType = value);
                            }
                          },
                        ),
                        _SelectField(
                          label: 'Ubicacion',
                          value: _location,
                          icon: Icons.place_outlined,
                          items: const [
                            'CAMPO DE GOLF',
                            'OFICINA CENTRAL',
                            'ALMACEN',
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _location = value);
                            }
                          },
                        ),
                        CustomTextField(
                          label: 'Observaciones Resguardo',
                          hint: 'Observaciones Resguardo',
                          controller: _observationsController,
                          prefixIcon: Icons.sticky_note_2_outlined,
                          lines: 3,
                        ),
                        Column(
                          children: [
                            _SelectField(
                              label: 'Vo.Bo',
                              value: _approvedBy,
                              icon: Icons.verified_user_outlined,
                              items: const [
                                'VICTOR HERNANDEZ URBAN',
                                'JOSE DIAZ',
                                'MARIA LOPEZ',
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _approvedBy = value);
                                }
                              },
                            ),
                            const SizedBox(height: 16),
                            _SelectField(
                              label: 'Plaza',
                              value: _site,
                              icon: Icons.location_city_outlined,
                              items: const [
                                'Nuevo Vallarta Nayarit',
                                'Puerto Vallarta',
                                'Guadalajara',
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _site = value);
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.primaryBlue.withValues(alpha: 0.14)
                            : AppColors.primaryBlue.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppColors.primaryBlue.withValues(alpha: 0.24)
                              : AppColors.primaryBlue.withValues(alpha: 0.12),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.info_outline,
                              color: AppColors.primaryBlue,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Usa esta pantalla para generar el resguardo y despues agregar el detalle de articulos asignados.',
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).textTheme.bodyMedium?.color,
                                fontSize: 12,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _SectionTitle(
                      title: 'Firmas digitales',
                      subtitle:
                          'Captura las firmas en pantalla y se insertaran en el PDF final.',
                      icon: Icons.draw_outlined,
                    ),
                    const SizedBox(height: 18),
                    _buildSignatureSection(),
                    const SizedBox(height: 24),
                    _SectionTitle(
                      title: 'Detalle del resguardo',
                      subtitle:
                          'Aqui puedes visualizar los articulos agregados al documento.',
                      icon: Icons.inventory_2_outlined,
                    ),
                    const SizedBox(height: 18),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final stacked = constraints.maxWidth < 430;
                        if (stacked) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              CustomButton(
                                label: 'Buscar y anadir articulo',
                                onPressed: _showArticleSearchModal,
                                icon: Icons.add_box_outlined,
                                borderRadius: 14,
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () {},
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  side: BorderSide(
                                    color: AppColors.primaryBlue.withValues(
                                      alpha: 0.22,
                                    ),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.cleaning_services_outlined,
                                ),
                                label: const Text('Limpiar'),
                              ),
                            ],
                          );
                        }

                        return Row(
                          children: [
                            Expanded(
                              child: CustomButton(
                                label: 'Buscar y anadir articulo',
                                onPressed: _showArticleSearchModal,
                                icon: Icons.add_box_outlined,
                                borderRadius: 14,
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 130,
                              child: OutlinedButton.icon(
                                onPressed: () {},
                                icon: const Icon(
                                  Icons.cleaning_services_outlined,
                                ),
                                label: const Text('Limpiar'),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    ..._detailRows.asMap().entries.map(
                      (entry) => _ReceiptDetailCard(
                        item: entry.value,
                        onEdit: () => _showEditArticleModal(entry.key),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _ActionField(
                      label: 'Archivo Resguardo',
                      hint: 'Archivo Resguardo',
                      controller: _fileController,
                      prefixIcon: Icons.attach_file,
                      buttonLabel: 'Examinar',
                      onButtonPressed: () {},
                    ),
                    const SizedBox(height: 20),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final stacked = constraints.maxWidth < 560;
                        if (stacked) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              OutlinedButton(
                                onPressed: _isLoading
                                    ? null
                                    : () => Navigator.pop(context),
                                child: const Text('Cancelar resguardo'),
                              ),
                              const SizedBox(height: 12),
                              CustomButton(
                                label: 'Generar resguardo',
                                onPressed: _handleSubmit,
                                isLoading: _isLoading,
                                icon: Icons.save_outlined,
                                borderRadius: 14,
                              ),
                            ],
                          );
                        }

                        return Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _isLoading
                                    ? null
                                    : () => Navigator.pop(context),
                                child: const Text('Cancelar resguardo'),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              flex: 2,
                              child: CustomButton(
                                label: 'Generar resguardo',
                                onPressed: _handleSubmit,
                                isLoading: _isLoading,
                                icon: Icons.save_outlined,
                                borderRadius: 14,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBanner() {
    return const AppHeroHeader(
      title: 'Generacion de resguardo',
      subtitle:
          'Captura todos los datos del documento, el colaborador y los articulos asignados.',
      icon: Icons.assignment_turned_in_outlined,
    );
  }

  Widget _buildBadgeRow() {
    return const AppHeaderBadgeWrap(
      children: [
        AppHeaderBadge(icon: Icons.domain_outlined, label: 'Empresa'),
        AppHeaderBadge(icon: Icons.badge_outlined, label: 'Empleado'),
        AppHeaderBadge(icon: Icons.inventory_2_outlined, label: 'Articulos'),
      ],
    );
  }

  Widget _buildResponsiveFields({required List<Widget> children}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 980
            ? 3
            : constraints.maxWidth > 640
            ? 2
            : 1;
        final width = _fieldWidth(constraints.maxWidth, columns);
        return Wrap(
          spacing: 18,
          runSpacing: 16,
          children: children.map((child) {
            return SizedBox(width: width, child: child);
          }).toList(),
        );
      },
    );
  }

  double _fieldWidth(double maxWidth, int columns) {
    if (columns == 1) return maxWidth;
    if (columns == 2) return (maxWidth - 18) / 2;
    return (maxWidth - 36) / 3;
  }

  Widget _buildSignatureSection() {
    return Column(
      children: [
        _buildResponsiveFields(
          children: [
            _SignatureCaptureCard(
              title: 'Responsable',
              subtitle: 'Firma del colaborador que recibe el equipo.',
              hasSignature: _responsibleSignature != null,
              onTap: () => _captureSignature(_SignatureSlot.responsible),
            ),
            _SignatureCaptureCard(
              title: 'Elaboro',
              subtitle: 'Firma del area que emite el resguardo.',
              hasSignature: _preparedSignature != null,
              onTap: () => _captureSignature(_SignatureSlot.prepared),
            ),
            _SignatureCaptureCard(
              title: 'Vo.Bo.',
              subtitle: 'Autorizacion del responsable del area.',
              hasSignature: _approvalSignature != null,
              onTap: () => _captureSignature(_SignatureSlot.approval),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerRight,
          child: OutlinedButton.icon(
            onPressed: _clearSignatures,
            icon: const Icon(Icons.restart_alt_outlined),
            label: const Text('Limpiar firmas'),
          ),
        ),
      ],
    );
  }
}

enum _SignatureSlot {
  responsible('Firma del responsable'),
  prepared('Firma de quien elabora'),
  approval('Firma de Vo.Bo.');

  const _SignatureSlot(this.title);

  final String title;
}

class _SignatureCaptureCard extends StatelessWidget {
  const _SignatureCaptureCard({
    required this.title,
    required this.subtitle,
    required this.hasSignature,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool hasSignature;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = hasSignature ? AppColors.success : AppColors.primaryBlue;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF121A27) : Colors.grey[50],
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withValues(alpha: 0.28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.draw_outlined, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).textTheme.titleMedium?.color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).textTheme.bodyMedium?.color,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              hasSignature ? 'Firma capturada' : 'Pendiente de capturar',
              style: TextStyle(color: accent, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onTap,
              icon: const Icon(Icons.border_color_outlined),
              label: Text(hasSignature ? 'Volver a firmar' : 'Capturar firma'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const _SectionTitle({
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
                ? AppColors.primaryBlue.withValues(alpha: 0.18)
                : AppColors.primaryBlue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: AppColors.primaryBlue, size: 22),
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

class _ActionField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final IconData prefixIcon;
  final String? buttonLabel;
  final VoidCallback? onButtonPressed;
  final IconData? iconButton;
  final IconData? trailingIcon;
  final VoidCallback? onIconPressed;
  final VoidCallback? onTrailingIconPressed;

  const _ActionField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.prefixIcon,
    this.buttonLabel,
    this.onButtonPressed,
    this.iconButton,
    this.trailingIcon,
    this.onIconPressed,
    this.onTrailingIconPressed,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF111826) : AppColors.lightGray,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              if (buttonLabel != null)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ElevatedButton(
                    onPressed: onButtonPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(buttonLabel!),
                  ),
                ),
              Expanded(
                child: TextField(
                  controller: controller,
                  decoration: InputDecoration(
                    hintText: hint,
                    prefixIcon: Icon(prefixIcon, color: AppColors.primaryBlue),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                  ),
                ),
              ),
              if (iconButton != null)
                IconButton(
                  onPressed: onIconPressed,
                  icon: Icon(iconButton, color: AppColors.primaryBlue),
                ),
              if (trailingIcon != null)
                IconButton(
                  onPressed: onTrailingIconPressed ?? onIconPressed,
                  icon: Icon(trailingIcon, color: AppColors.primaryBlue),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SelectField extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  const _SelectField({
    required this.label,
    required this.value,
    required this.icon,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          onChanged: onChanged,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: AppColors.primaryBlue),
          ),
          items: items.map((item) {
            return DropdownMenuItem<String>(value: item, child: Text(item));
          }).toList(),
        ),
      ],
    );
  }
}

class _ReceiptDetailCard extends StatelessWidget {
  final Map<String, String> item;
  final VoidCallback onEdit;

  const _ReceiptDetailCard({required this.item, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['descripcion'] ?? '',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).textTheme.titleLarge?.color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Serie: ${item['serie'] ?? ''}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).textTheme.bodyMedium?.color,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  item['estatus'] ?? '',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.success,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _MetaPill(label: 'Cant.', value: item['cantidad'] ?? ''),
              _MetaPill(label: 'No. Interno', value: item['interno'] ?? ''),
              _MetaPill(label: 'Ubicacion', value: item['ubicacion'] ?? ''),
              _MetaPill(label: 'Devolucion', value: item['devolucion'] ?? ''),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item['observaciones'] ?? '',
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).textTheme.bodyMedium?.color,
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Editar articulo'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArticleSearchResultCard extends StatelessWidget {
  final String descripcion;
  final String marca;
  final String modelo;
  final String noSerie;
  final String noInterno;
  final String razonSocial;
  final String noFactura;
  final String ordenCompra;
  final VoidCallback onExtract;

  const _ArticleSearchResultCard({
    required this.descripcion,
    required this.marca,
    required this.modelo,
    required this.noSerie,
    required this.noInterno,
    required this.razonSocial,
    required this.noFactura,
    required this.ordenCompra,
    required this.onExtract,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      descripcion,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).textTheme.titleLarge?.color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$marca · Modelo $modelo',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).textTheme.bodySmall?.color,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: onExtract,
                icon: const Icon(Icons.download_done_outlined),
                label: const Text('Extraer datos'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _MetaPill(label: 'No. Serie', value: noSerie),
              _MetaPill(label: 'No. Interno', value: noInterno),
              _MetaPill(label: 'Razon Social', value: razonSocial),
              _MetaPill(label: 'No. Factura', value: noFactura),
              _MetaPill(label: 'Orden Compra', value: ordenCompra),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final String label;
  final String value;

  const _MetaPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF171C24) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primaryBlue.withValues(alpha: 0.08),
        ),
      ),
      child: RichText(
        text: TextSpan(
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).textTheme.bodyMedium?.color,
          ),
          children: [
            TextSpan(
              text: '$label: ',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}
