import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import '../models/glpi_models.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_tickets_repository.dart';
import '../services/receipt_document_integrity_service.dart';
import '../services/receipt_email_service.dart';
import '../services/receipt_notification_config.dart';
import '../themes/app_colors.dart';
import '../themes/app_tokens.dart';
import '../widgets/index.dart';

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
  bool _loadingDetail = false;
  List<Map<String, dynamic>> _associatedDocs = [];
  String? _error;
  late ResguardoRecord _record;
  final ReceiptEmailService _emailService = ReceiptEmailService();
  final ReceiptNotificationConfig _notificationConfig =
      const ReceiptNotificationConfig();

  @override
  void initState() {
    super.initState();
    _record = widget.record;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() => _loadingDetail = true);
    try {
      final fresh = await GlpiTicketsRepository.instance.fetchResguardoDetail(
        widget.record.ticket.id,
        fallback: widget.record,
      );
      if (!mounted) return;
      setState(() {
        _record = fresh;
        _loadingDetail = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingDetail = false);
    }
    await _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    setState(() {
      _loadingDocs = true;
      _error = null;
    });

    try {
      final ticketDocs = await GlpiApiService.instance.getChildItems(
        itemType: 'Ticket',
        id: _record.ticket.id,
        relation: 'Document_Item',
        expandDropdowns: false,
      );
      final List<Map<String, dynamic>> associated = [];
      for (final link in ticketDocs) {
        final documentId = int.tryParse('${link['documents_id']}');
        if (documentId == null || documentId <= 0) continue;
        Map<String, dynamic> metadata = const {};
        try {
          metadata = await GlpiApiService.instance.getItem(
            'Document',
            documentId,
          );
        } catch (_) {}
        associated.add({
          'documents_id': documentId,
          'name': metadata['name'] ?? 'Documento $documentId',
          'filename': metadata['filename'] ?? metadata['name'],
        });
      }

      if (associated.isEmpty) {
        final results = await GlpiApiService.instance.searchItemsByCriteria(
          'Document',
          fieldId: 1,
          value: _record.code,
        );
        for (final doc in results) {
          final documentId = int.tryParse('${doc['id'] ?? doc['2']}');
          if (documentId == null || documentId <= 0) continue;
          final metadata = await GlpiApiService.instance.getItem(
            'Document',
            documentId,
          );
          associated.add({
            'documents_id': documentId,
            'name': metadata['name'] ?? doc['1'],
            'filename': metadata['filename'] ?? metadata['name'] ?? doc['1'],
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
    final documentId = int.tryParse('${doc['documents_id']}');
    if (documentId == null || documentId <= 0) return;
    setState(() => _workingPdf = true);
    try {
      final bytes = await GlpiApiService.instance.downloadDocumentBytes(
        documentId,
      );
      final filename = doc['filename']?.toString().trim().isNotEmpty == true
          ? doc['filename'].toString().trim()
          : 'resguardo_${_record.code}.pdf';
      await Printing.sharePdf(bytes: bytes, filename: filename);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appUserSafeError(error.toString())),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _workingPdf = false);
    }
  }

  Future<(VerifiedReceiptDocument, String)> _loadOriginalSignedPdf() async {
    if (_associatedDocs.isEmpty) await _loadDocuments();
    if (_associatedDocs.isEmpty) {
      throw const ReceiptDocumentIntegrityException(
        'No existe un Document asociado al Ticket. No se regenerara un PDF sin firmas.',
      );
    }

    final code = _record.code.toLowerCase();
    final sorted = List<Map<String, dynamic>>.from(_associatedDocs)
      ..sort((left, right) {
        bool isPreferred(Map<String, dynamic> value) {
          final text = value.values.join(' ').toLowerCase();
          return text.contains('firmad') || text.contains(code);
        }

        return (isPreferred(right) ? 1 : 0) - (isPreferred(left) ? 1 : 0);
      });
    final documentId = int.tryParse(sorted.first['documents_id'].toString());
    if (documentId == null || documentId <= 0) {
      throw const ReceiptDocumentIntegrityException(
        'La asociacion Document_Item no contiene un Document valido.',
      );
    }

    final metadata = await GlpiApiService.instance.getItem(
      'Document',
      documentId,
    );
    final expectedSha256 = ReceiptDocumentIntegrityService.findSha256([
      _record.ticket.description,
      ...metadata.values,
    ]);
    final service = ReceiptDocumentIntegrityService(
      download: GlpiApiService.instance.downloadDocumentBytes,
    );
    final verified = await service.downloadVerified(
      documentId: documentId,
      expectedSha256: expectedSha256,
    );
    final filename =
        [
              metadata['filename'],
              sorted.first['filename'],
              'resguardo_${_record.code}_firmado.pdf',
            ]
            .map((value) => value?.toString().trim() ?? '')
            .firstWhere((value) => value.isNotEmpty);
    return (verified, filename);
  }

  Future<String?> _loadRequesterEmail() async {
    final requesterId = _record.ticket.requesterId;
    if (requesterId == null || requesterId == 0) return null;
    final user = await GlpiApiService.instance.getItem('User', requesterId);
    final email = (user['email'] ?? user['email1'] ?? '').toString().trim();
    return email.isEmpty ? null : email;
  }

  Future<void> _sharePdf() async {
    setState(() => _workingPdf = true);
    try {
      final original = await _loadOriginalSignedPdf();
      await Printing.sharePdf(bytes: original.$1.bytes, filename: original.$2);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appUserSafeError(error.toString())),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _workingPdf = false);
    }
  }

  Future<void> _resendEmail() async {
    setState(() => _workingPdf = true);
    try {
      final original = await _loadOriginalSignedPdf();
      final bytes = original.$1.bytes;
      final employeeEmail = await _loadRequesterEmail();
      final to = _notificationConfig.buildToRecipients(
        employeeEmail: employeeEmail,
      );
      final cc = _notificationConfig.buildCcRecipients();

      if (kIsWeb) {
        await Printing.sharePdf(bytes: bytes, filename: original.$2);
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
      final pdfFile = File('${dir.path}/${original.$2}');
      await pdfFile.writeAsBytes(bytes, flush: true);
      await _emailService.sendReceiptEmail(
        pdfFile: pdfFile,
        to: to,
        cc: cc,
        subject: 'Reenvio de resguardo ${_record.code}',
        body:
            'Se reenvia el resguardo ${_record.code}.\n\nUsuario: ${_record.ticket.requester}\nActivos: ${_record.assetLinks.length}\nEstatus: ${_record.receiptStatus.label}',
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
        SnackBar(
          content: Text(appUserSafeError(error.toString())),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _workingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final record = _record;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de Resguardo'),
        actions: [
          IconButton(
            onPressed: _workingPdf ? null : _sharePdf,
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: 'Compartir PDF firmado original',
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
          child: AppResponsiveContent(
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
      ),
    );
  }

  Widget _buildHeader(ResguardoRecord record) {
    return AppCard(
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
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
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
        borderRadius: AppRadius.mediumBorder,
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
              color: Theme.of(context).colorScheme.onSurfaceVariant,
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
    return AppDetailRow(label: label, value: value);
  }

  Widget _buildAssetsSection(ResguardoRecord record) {
    return AppSectionCard(
      title: 'Activos Vinculados',
      icon: Icons.inventory_2_outlined,
      child: _loadingDetail
          ? const Center(child: CircularProgressIndicator())
          : record.assetLinks.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Este resguardo no tiene activos vinculados en GLPI.',
              ),
            )
          : Column(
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
            AppStatusChip(
              label: appUserSafeError(_error),
              icon: Icons.error_outline,
              tone: AppStatusTone.error,
            )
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
                leading: const Icon(
                  Icons.picture_as_pdf,
                  color: AppColors.error,
                ),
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
              color: Theme.of(context).colorScheme.onSurfaceVariant,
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
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionHeader(title: title, icon: icon),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
