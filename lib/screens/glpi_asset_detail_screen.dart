import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/glpi_models.dart';
import '../services/asset_qr_service.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_inventory_repository.dart';
import '../services/glpi_lookup_repository.dart';
import '../services/receipt_history_repository.dart';
import '../widgets/receipt_history_list.dart';
import '../widgets/app_components.dart';

class GlpiAssetDetailScreen extends StatefulWidget {
  const GlpiAssetDetailScreen({
    super.key,
    required this.asset,
    this.historyLoader,
    this.detailLoader,
  });

  final InventoryAsset asset;
  final ReceiptHistoryLoader? historyLoader;
  final Future<InventoryAsset> Function()? detailLoader;

  @override
  State<GlpiAssetDetailScreen> createState() => _GlpiAssetDetailScreenState();
}

class _GlpiAssetDetailScreenState extends State<GlpiAssetDetailScreen> {
  late InventoryAsset _asset = widget.asset;
  bool _refreshing = true;
  String? _refreshError;

  bool get _canManage {
    final session = GlpiApiService.instance.session.value;
    return session?.canManageAssets == true || session?.isSuperAdmin == true;
  }

  @override
  void initState() {
    super.initState();
    _refreshDetail();
  }

  Future<void> _refreshDetail() async {
    setState(() {
      _refreshing = true;
      _refreshError = null;
    });
    try {
      final asset =
          await (widget.detailLoader?.call() ??
              GlpiInventoryRepository.instance.fetchAssetDetail(
                widget.asset.itemType,
                widget.asset.id,
                fallback: _asset,
              ));
      if (!mounted) return;
      setState(() => _asset = asset);
    } catch (error) {
      if (!mounted) return;
      setState(() => _refreshError = error.toString());
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _editClassification() async {
    final values = await Future.wait([
      GlpiLookupRepository.instance.fetchLocations(),
      GlpiLookupRepository.instance.fetchStates(),
    ]);
    if (!mounted) return;
    final locations = values[0];
    final states = values[1];
    var locationId = _asset.locationId ?? 0;
    var stateId = _asset.statusId ?? 0;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Estado y ubicacion'),
          content: SizedBox(
            width: 430,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: locations.any((item) => item.id == locationId)
                      ? locationId
                      : 0,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Ubicacion'),
                  items: <DropdownMenuItem<int>>[
                    const DropdownMenuItem(value: 0, child: Text('Sin cambio')),
                    ...locations.map(
                      (item) => DropdownMenuItem(
                        value: item.id,
                        child: Text(item.name),
                      ),
                    ),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => locationId = value ?? 0),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  initialValue: states.any((item) => item.id == stateId)
                      ? stateId
                      : 0,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Estado'),
                  items: <DropdownMenuItem<int>>[
                    const DropdownMenuItem(value: 0, child: Text('Sin cambio')),
                    ...states.map(
                      (item) => DropdownMenuItem(
                        value: item.id,
                        child: Text(item.name),
                      ),
                    ),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => stateId = value ?? 0),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;
    try {
      await GlpiInventoryRepository.instance.updateAssetClassification(
        itemType: _asset.itemType,
        id: _asset.id,
        locationId: locationId == 0 ? null : locationId,
        statusId: stateId == 0 ? null : stateId,
      );
      await _refreshDetail();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Activo actualizado en GLPI.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(appUserSafeError(error.toString()))),
      );
    }
  }

  Future<void> _showQr() async {
    const service = AssetQrService();
    final payload = service.encode(itemType: _asset.itemType, id: _asset.id);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('QR del activo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            QrImageView(data: payload, size: 230),
            Text(
              _asset.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('Inventario: ${_asset.inventoryNumber}'),
            Text('Tipo: ${_asset.typeLabel}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final bytes = await service.buildLabelPdf(_asset);
              await Printing.sharePdf(
                bytes: bytes,
                filename: 'qr_${_asset.itemType}_${_asset.id}.pdf',
              );
            },
            child: const Text('Compartir / exportar'),
          ),
          FilledButton(
            onPressed: () async {
              final bytes = await service.buildLabelPdf(_asset);
              await Printing.layoutPdf(onLayout: (_) async => bytes);
            },
            child: const Text('Imprimir'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asset = _asset;
    return Scaffold(
      appBar: AppBar(
        title: Text(asset.name),
        actions: [
          IconButton(
            onPressed: _refreshing ? null : _refreshDetail,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar detalle',
          ),
        ],
      ),
      body: AppPageList(
        padding: const EdgeInsets.all(16),
        children: [
          if (_refreshing) const LinearProgressIndicator(minHeight: 2),
          if (_refreshError != null)
            MaterialBanner(
              content: const Text(
                'Se muestran datos guardados. No fue posible actualizar en este momento.',
              ),
              actions: [
                TextButton(
                  onPressed: _refreshDetail,
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionHeader(
                    title: 'Información general',
                    subtitle:
                        'Identificación, clasificación y asignación actual',
                    icon: Icons.inventory_2_outlined,
                  ),
                  const SizedBox(height: 16),
                  _DetailRow(label: 'Nombre', value: asset.name),
                  _DetailRow(label: 'Tipo', value: asset.typeLabel),
                  _DetailRow(label: 'Inventario', value: asset.inventoryNumber),
                  _DetailRow(label: 'Serie', value: asset.serial),
                  _DetailRow(label: 'Modelo', value: asset.model),
                  _DetailRow(label: 'Marca', value: asset.manufacturer),
                  _DetailRow(label: 'Estado', value: asset.status),
                  _DetailRow(label: 'Ubicacion', value: asset.location),
                  _DetailRow(label: 'Asignado a', value: asset.ownerName),
                  _DetailRow(label: 'Entidad', value: asset.entity),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _showQr,
                        icon: const Icon(Icons.qr_code_2),
                        label: const Text('Visualizar QR'),
                      ),
                      if (_canManage && asset.supportsClassificationUpdate)
                        FilledButton.tonalIcon(
                          onPressed: _editClassification,
                          icon: const Icon(Icons.edit_location_alt_outlined),
                          label: const Text('Estado / ubicacion'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Historial de resguardos',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          ReceiptHistoryList(
            assetPerspective: true,
            loader:
                widget.historyLoader ??
                (page) => ReceiptHistoryRepository.instance.forAsset(
                  itemType: asset.itemType,
                  assetId: asset.id,
                  page: page,
                ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return AppDetailRow(label: label, value: value);
  }
}
