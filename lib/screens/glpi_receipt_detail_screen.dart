import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import '../models/glpi_models.dart';
import '../services/glpi_api_service.dart';
import '../services/receipt_email_service.dart';
import '../services/receipt_notification_config.dart';
import '../services/receipt_pdf_service.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';
import 'package:url_launcher/url_launcher.dart';

class GlpiReceiptDetailScreen extends StatefulWidget {
  const GlpiReceiptDetailScreen({super.key, required this.record});

  final ResguardoRecord record;

  @override
  State<GlpiReceiptDetailScreen> createState() =>
      _GlpiReceiptDetailScreenState();
}

class _GlpiReceiptDetailScreenState extends State<GlpiReceiptDetailScreen> {
  bool _loadingDocs = false;
  bool _workingPdf = false;
  List<Map<String, dynamic>> _associatedDocs = [];
  String? _error;
  final ReceiptPdfService _pdfService = ReceiptPdfService();
  final ReceiptEmailService _emailService = ReceiptEmailService();
  final ReceiptNotificationConfig _notificationConfig =
      const ReceiptNotificationConfig();

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    setState(() {
      _loadingDocs = true;
      _error = null;
    });

    try {
      final ticketDocs = await GlpiApiService.instance.getChildItems(
        itemType: 'Ticket',
        id: widget.record.ticket.id,
        relation: 'Document_Item',
      );

      // Realizamos una busqueda GLOBAL en GLPI para documentos que contengan el CODIGO en el nombre (fieldId 1)
      final results = await GlpiApiService.instance.searchItemsByCriteria(
        'Document',
        fieldId: 1, // fieldId 1 es generalmente "Name/Nombre" en GLPI
        value: widget.record.code,
      );

      final List<Map<String, dynamic>> associated = [];
      for (final link in ticketDocs) {
        associated.add({
          'documents_id': link['documents_id'] ?? link['id'],
          'name': link['documents_id_dropdown'] ?? link['name'],
          'filename': link['filename'] ?? link['documents_id_dropdown'],
        });
      }

      // Probar busqueda por archivo si no hay resultados por nombre
      if (results.isEmpty) {
        // En algunos GLPI el field 1 no es el nombre, o buscamos por el tag de archivo
        // Pero usualmente el nombre del documento guardado por la app tiene el CODIGO.
      }

      for (final doc in results) {
        // En la busqueda de GLPI los campos vienen con IDs numericos de field como llaves
        // El field 1 es el nombre, el field 2 es el link de descarga o nombre de archivo
        final name = (doc['1'] ?? doc['name'] ?? '').toString().toUpperCase();
        final code = widget.record.code.toUpperCase();

        if (name.contains(code)) {
          // Normalizamos el objeto para que sea compatible con _openDocument
          final docId = doc['id'] ?? doc['2'];
          if (associated.any(
            (item) => item['documents_id'].toString() == docId.toString(),
          )) {
            continue;
          }
          associated.add({
            'documents_id':
                docId, // '2' suele ser el ID interno en algunos resultados de busqueda
            'name': doc['1'] ?? doc['name'],
            'filename': doc['filename'] ?? doc['1'],
          });
        }
      }

      if (mounted) {
        setState(() {
          _associatedDocs = associated;
          _loadingDocs = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Error cargando documentos: $e';
          _loadingDocs = false;
        });
      }
    }
  }

  Future<void> _openDocument(Map<String, dynamic> doc) async {
    final docId = doc['documents_id'];
    if (docId == null) return;

    // Intentamos generar una URL de visualizacion directa si es posible o abrir en GLPI
    final session = GlpiApiService.instance.session.value;
    if (session == null) return;

    // Construir URL de GLPI para ver el documento si el API no provee descarga directa facil
    // En GLPI la ruta suele ser front/document.send.php?docid=X
    final serverUrl = GlpiApiService.instance.config.value.serverUrl;
    final baseUrl = serverUrl.replaceFirst(RegExp(r'/apirest\.php/?$'), '');
    final url = Uri.parse('$baseUrl/front/document.send.php?docid=$docId');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir el documento')),
      );
    }
  }

  Map<String, String> _receiptData() {
    final record = widget.record;
    return {
      'folio': record.code,
      'employeeName': record.ticket.requester,
      'employeeNumber': '',
      'position': record.position,
      'department': record.department,
      'receiptDate': record.ticket.date,
      'returnDate': record.returnDate,
      'movementType': record.movementType,
      'loanType': record.loanType,
      'site': record.site,
      'company': record.company,
      'approvedBy': record.approvedBy,
      'preparedBy': 'TI Inventory App',
      'observations':
          '${record.observations}\nEstatus: ${record.receiptStatus.label}',
    };
  }

  List<Map<String, String>> _detailRows() {
    return widget.record.assetLinks
        .map(
          (asset) => {
            'cantidad': '1',
            'descripcion': '${asset.typeLabel} ${asset.name}',
            'serie': asset.serial,
            'interno': asset.inventoryNumber,
            'estatus': widget.record.receiptStatus.label,
            'devolucion': widget.record.returnDate,
            'observaciones': '',
          },
        )
        .toList();
  }

  Future<Uint8List> _generatePdfBytes() {
    return _pdfService.generateReceiptPdf(
      receiptData: _receiptData(),
      detailRows: _detailRows(),
      qrPayload: widget.record.code,
    );
  }

  Future<String?> _loadRequesterEmail() async {
    final requesterId = widget.record.ticket.requesterId;
    if (requesterId == null || requesterId == 0) return null;
    final user = await GlpiApiService.instance.getItem('User', requesterId);
    final email = (user['email'] ?? user['email1'] ?? '').toString().trim();
    return email.isEmpty ? null : email;
  }

  Future<void> _sharePdf() async {
    setState(() => _workingPdf = true);
    try {
      final bytes = await _generatePdfBytes();
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'resguardo_${widget.record.code}.pdf',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _workingPdf = false);
    }
  }

  Future<void> _resendEmail() async {
    setState(() => _workingPdf = true);
    try {
      final bytes = await _generatePdfBytes();
      final employeeEmail = await _loadRequesterEmail();
      final to = _notificationConfig.buildToRecipients(
        employeeEmail: employeeEmail,
      );
      final cc = _notificationConfig.buildCcRecipients();

      if (kIsWeb) {
        await Printing.sharePdf(
          bytes: bytes,
          filename: 'resguardo_${widget.record.code}.pdf',
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'En web se genero el PDF; el SMTP no esta disponible.',
            ),
            backgroundColor: AppColors.warning,
          ),
        );
        return;
      }

      final dir = await getApplicationDocumentsDirectory();
      final pdfFile = File('${dir.path}/resguardo_${widget.record.code}.pdf');
      await pdfFile.writeAsBytes(bytes, flush: true);
      await _emailService.sendReceiptEmail(
        pdfFile: pdfFile,
        to: to,
        cc: cc,
        subject: 'Reenvio de resguardo ${widget.record.code}',
        body:
            'Se reenvia el resguardo ${widget.record.code}.\n\nUsuario: ${widget.record.ticket.requester}\nActivos: ${widget.record.assetLinks.length}\nEstatus: ${widget.record.receiptStatus.label}',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Correo reenviado a ${to.length} destinatario(s).'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _workingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de Resguardo'),
        actions: [
          IconButton(
            onPressed: _workingPdf ? null : _sharePdf,
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: 'Generar PDF',
          ),
          IconButton(
            onPressed: _workingPdf ? null : _resendEmail,
            icon: const Icon(Icons.forward_to_inbox_outlined),
            tooltip: 'Reenviar correo',
          ),
        ],
      ),
      body: AnimatedBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(record),
              const SizedBox(height: 24),
              _buildInfoSection(record),
              const SizedBox(height: 24),
              _buildAssetsSection(record),
              const SizedBox(height: 24),
              _buildDocumentsSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ResguardoRecord record) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.assignment_outlined,
              color: AppColors.primaryBlue,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.code,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  record.ticket.requester,
                  style: TextStyle(color: Colors.grey[600], fontSize: 16),
                ),
              ],
            ),
          ),
          _buildStatusBadge(record),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(ResguardoRecord record) {
    final isSigned = record.signatureStatus == SignatureStatus.signed;
    final color = record.isOverdue
        ? AppColors.error
        : record.isDueSoon
        ? AppColors.warning
        : isSigned
        ? AppColors.success
        : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        record.isOverdue
            ? 'VENCIDO'
            : record.isDueSoon
            ? 'POR VENCER'
            : record.receiptStatus.label.toUpperCase(),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildInfoSection(ResguardoRecord record) {
    return AppSectionCard(
      title: 'Informacion General',
      icon: Icons.info_outline,
      child: Column(
        children: [
          _buildDetailRow('Usuario', record.ticket.requester),
          _buildDetailRow('Movimiento', record.movementType),
          _buildDetailRow('Prestamo', record.loanType),
          _buildDetailRow('Sede', record.site),
          _buildDetailRow('Ubicacion', record.location),
          _buildDetailRow('Departamento', record.department),
          _buildDetailRow('Empresa', record.company),
          _buildDetailRow('Fecha Dev.', record.returnDate),
          _buildDetailRow('Estatus', record.receiptStatus.label),
          _buildDetailRow(
            'Firma',
            record.signatureStatus == SignatureStatus.signed
                ? 'Firmado'
                : 'Firma pendiente',
          ),
          const Divider(height: 32),
          Text(
            'Observaciones:',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            record.observations.isEmpty
                ? 'Sin observaciones'
                : record.observations,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600])),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssetsSection(ResguardoRecord record) {
    return AppSectionCard(
      title: 'Activos Vinculados',
      icon: Icons.inventory_2_outlined,
      child: Column(
        children: record.assetLinks.map((asset) {
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.devices_other,
              color: AppColors.primaryBlue,
            ),
            title: Text(
              asset.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'SN: ${asset.serial} | Inv: ${asset.inventoryNumber}',
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDocumentsSection() {
    return AppSectionCard(
      title: 'Documentos en GLPI',
      icon: Icons.folder_shared_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_loadingDocs)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.error))
          else if (_associatedDocs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'No se encontraron documentos firmados asociados a este resguardo.',
                ),
              ),
            )
          else
            ..._associatedDocs.map((doc) {
              final name = doc['filename'] ?? doc['name'] ?? 'Documento';
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
                title: Text(name),
                trailing: IconButton(
                  icon: const Icon(
                    Icons.download_for_offline_outlined,
                    color: AppColors.primaryBlue,
                  ),
                  onPressed: () => _openDocument(doc),
                ),
              );
            }),
          const SizedBox(height: 12),
          Text(
            'Nota: Los documentos nuevos se vinculan al ticket del resguardo.',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[500],
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

class AppSectionCard extends StatelessWidget {
  const AppSectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.primaryBlue),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
