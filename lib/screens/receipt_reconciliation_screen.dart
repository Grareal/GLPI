import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../services/glpi_inventory_repository.dart';
import '../services/glpi_offline_repository.dart';
import '../services/glpi_users_repository.dart';
import '../services/offline_reconciliation_service.dart';
import '../services/offline_reference_models.dart';
import '../services/receipt_sync_models.dart';
import '../widgets/app_components.dart';
import '../widgets/app_hero_header.dart';

class ReceiptReconciliationScreen extends StatefulWidget {
  const ReceiptReconciliationScreen({super.key, required this.localUuid});

  final String localUuid;

  @override
  State<ReceiptReconciliationScreen> createState() =>
      _ReceiptReconciliationScreenState();
}

class _ReceiptReconciliationScreenState
    extends State<ReceiptReconciliationScreen> {
  ReceiptSyncJob? _job;
  ReconciliationResult? _userResult;
  final Map<String, ReconciliationResult> _assetResults = {};
  int? _selectedUserId;
  final Map<String, int> _selectedAssetIds = {};
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _validate();
  }

  Future<void> _validate() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final job = await GlpiOfflineRepository.instance.loadReceiptJob(
        widget.localUuid,
      );
      if (job == null) throw StateError('El resguardo local ya no existe.');
      const service = OfflineReconciliationService();
      ReconciliationResult? userResult;
      if (job.manualUser != null) {
        final values = <GlpiUserRecord>[];
        for (final query in {
          job.manualUser!.employeeNumber,
          job.manualUser!.email,
          job.manualUser!.name,
        }.where((value) => value.trim().isNotEmpty)) {
          values.addAll(
            await GlpiUsersRepository.instance.searchUsers(query, limit: 20),
          );
        }
        final unique = <int, GlpiUserRecord>{
          for (final item in values) item.id: item,
        };
        userResult = service.reconcileUser(job.manualUser!, unique.values);
      }
      final assetResults = <String, ReconciliationResult>{};
      for (final asset in job.assets.where((item) => item.pendingValidation)) {
        final manual = asset.manualCapture!;
        final values = <InventoryAsset>[];
        for (final query in {
          manual.inventoryNumber,
          manual.serial,
        }.where((value) => value.trim().isNotEmpty)) {
          values.addAll(
            await GlpiInventoryRepository.instance.queryAssets(
              query: query,
              itemType: manual.type,
              limit: 20,
            ),
          );
        }
        final unique = <String, InventoryAsset>{
          for (final item in values) item.assetKey: item,
        };
        assetResults[asset.key] = service.reconcileAsset(manual, unique.values);
      }
      if (!mounted) return;
      setState(() {
        _job = job;
        _userResult = userResult;
        _assetResults
          ..clear()
          ..addAll(assetResults);
        if (userResult?.canLinkAutomatically == true) {
          _selectedUserId = userResult!.match!.id;
        }
        for (final entry in assetResults.entries) {
          if (entry.value.canLinkAutomatically) {
            _selectedAssetIds[entry.key] = entry.value.match!.id;
          }
        }
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _confirm() async {
    final job = _job;
    if (job == null || _selectedUserId == null) return;
    if (job.assets
        .where((item) => item.pendingValidation)
        .any((asset) => !_selectedAssetIds.containsKey(asset.key))) {
      return;
    }
    setState(() => _saving = true);
    try {
      await GlpiOfflineRepository.instance.resolveReceiptReferences(
        localUuid: job.localUuid,
        requesterUserId: _selectedUserId!,
        assetMatches: {
          for (final asset in job.assets.where(
            (item) => item.pendingValidation,
          ))
            asset.key: (
              itemType: asset.manualCapture!.type,
              id: _selectedAssetIds[asset.key]!,
            ),
        },
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = _job;
    return Scaffold(
      appBar: AppBar(title: const Text('Resolver conflicto offline')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && job == null
          ? AppResponsiveContent(
              child: AppStateView(
                icon: Icons.error_outline,
                title: 'No fue posible validar el resguardo',
                message: 'Revisa la conexión e inténtalo nuevamente.',
                actionLabel: 'Reintentar',
                onAction: _validate,
                tone: AppStatusTone.error,
              ),
            )
          : AppPageList(
              padding: const EdgeInsets.all(16),
              children: [
                const AppHeroHeader(
                  title: 'Resolver conflicto offline',
                  subtitle:
                      'Confirma las coincidencias antes de vincular datos locales con GLPI.',
                  icon: Icons.rule_folder_outlined,
                ),
                const SizedBox(height: 16),
                Text(
                  'Resguardo ${job!.code}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text('Capturado: ${job.fieldTimestamp.toLocal()}'),
                const SizedBox(height: 16),
                if (job.manualUser != null)
                  _ResolutionCard(
                    title: 'Usuario capturado: ${job.manualUser!.name}',
                    result: _userResult!,
                    selectedId: _selectedUserId,
                    onSelected: (id) => setState(() => _selectedUserId = id),
                  ),
                for (final asset in job.assets.where(
                  (item) => item.pendingValidation,
                ))
                  _ResolutionCard(
                    title:
                        'Activo capturado: ${asset.manualCapture!.inventoryNumber}',
                    subtitle: 'Serie: ${asset.manualCapture!.serial}',
                    result: _assetResults[asset.key]!,
                    selectedId: _selectedAssetIds[asset.key],
                    onSelected: (id) =>
                        setState(() => _selectedAssetIds[asset.key] = id),
                  ),
                if (_error != null)
                  const AppStatusChip(
                    label: 'No fue posible completar la validación.',
                    icon: Icons.error_outline,
                    tone: AppStatusTone.error,
                  ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _validate,
                  icon: const Icon(Icons.verified_outlined),
                  label: const Text('Volver a validar'),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _saving ? null : _confirm,
                  icon: const Icon(Icons.link),
                  label: Text(_saving ? 'Guardando…' : 'Confirmar vínculos'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar sin sobrescribir'),
                ),
              ],
            ),
    );
  }
}

class _ResolutionCard extends StatelessWidget {
  const _ResolutionCard({
    required this.title,
    required this.result,
    required this.selectedId,
    required this.onSelected,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final ReconciliationResult result;
  final int? selectedId;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final candidates = <int, ReconciliationCandidate>{
      if (result.match != null) result.match!.id: result.match!,
      for (final item in result.candidates) item.id: item,
    }.values.toList(growable: false);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            if (subtitle != null) Text(subtitle!),
            const SizedBox(height: 6),
            Text(result.message.isEmpty ? result.status.name : result.message),
            if (result.status == ReconciliationStatus.conflict)
              const Text(
                'Los valores actuales de GLPI son incompatibles; no se sobrescribirá automáticamente.',
              ),
            if (candidates.isNotEmpty)
              DropdownButtonFormField<int>(
                initialValue: selectedId,
                decoration: const InputDecoration(
                  labelText: 'Seleccionar coincidencia confirmada',
                ),
                items: candidates
                    .map(
                      (candidate) => DropdownMenuItem<int>(
                        value: candidate.id,
                        child: Text(
                          '${candidate.label} · ${candidate.matchedBy} · #${candidate.id}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) onSelected(value);
                },
              ),
            if (result.status == ReconciliationStatus.notFound)
              const Text(
                'Sin coincidencias. Corrige la captura o selecciona otro registro después.',
              ),
          ],
        ),
      ),
    );
  }
}
