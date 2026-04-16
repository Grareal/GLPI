import 'package:flutter/material.dart';
import '../models/glpi_models.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_tickets_repository.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';
import 'package:url_launcher/url_launcher.dart';

class GlpiReceiptDetailScreen extends StatefulWidget {
  const GlpiReceiptDetailScreen({super.key, required this.record});

  final ResguardoRecord record;

  @override
  State<GlpiReceiptDetailScreen> createState() => _GlpiReceiptDetailScreenState();
}

class _GlpiReceiptDetailScreenState extends State<GlpiReceiptDetailScreen> {
  bool _loadingDocs = false;
  List<Map<String, dynamic>> _associatedDocs = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    if (widget.record.ticket.requesterId == null) return;

    setState(() {
      _loadingDocs = true;
      _error = null;
    });

    try {
      // Realizamos una busqueda GLOBAL en GLPI para documentos que contengan el CODIGO en el nombre (fieldId 1)
      final results = await GlpiApiService.instance.searchItemsByCriteria(
        'Document',
        fieldId: 1, // fieldId 1 es generalmente "Name/Nombre" en GLPI
        value: widget.record.code,
      );

      final List<Map<String, dynamic>> associated = [];
      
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
          associated.add({
            'documents_id': doc['id'] ?? doc['2'], // '2' suele ser el ID interno en algunos resultados de busqueda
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
    final url = Uri.parse('$serverUrl/front/document.send.php?docid=$docId');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir el documento')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de Resguardo'),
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
            child: const Icon(Icons.assignment_outlined, color: AppColors.primaryBlue, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.code,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Text(
                  record.ticket.requester,
                  style: TextStyle(color: Colors.grey[600], fontSize: 16),
                ),
              ],
            ),
          ),
          _buildStatusBadge(record.signatureStatus),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(SignatureStatus status) {
    final isSigned = status == SignatureStatus.signed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isSigned ? AppColors.success.withValues(alpha: 0.1) : AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        isSigned ? 'FIRMADO' : 'PENDIENTE',
        style: TextStyle(
          color: isSigned ? AppColors.success : AppColors.warning,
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
          const Divider(height: 32),
          Text(
            'Observaciones:',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700]),
          ),
          const SizedBox(height: 8),
          Text(record.observations.isEmpty ? 'Sin observaciones' : record.observations),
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
            leading: const Icon(Icons.devices_other, color: AppColors.primaryBlue),
            title: Text(asset.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('SN: ${asset.serial} | Inv: ${asset.inventoryNumber}'),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDocumentsSection() {
    return AppSectionCard(
      title: 'Documentos en GLPI (Usuario)',
      icon: Icons.folder_shared_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_loadingDocs)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
          else if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.error))
          else if (_associatedDocs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text('No se encontraron documentos firmados asociados a este resguardo en el perfil del usuario.'),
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
                  icon: const Icon(Icons.download_for_offline_outlined, color: AppColors.primaryBlue),
                  onPressed: () => _openDocument(doc),
                ),
              );
            }),
          const SizedBox(height: 12),
          Text(
            'Nota: Los documentos se almacenan directamente en el historial del usuario para mayor capacidad.',
            style: TextStyle(fontSize: 12, color: Colors.grey[500], fontStyle: FontStyle.italic),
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
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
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
