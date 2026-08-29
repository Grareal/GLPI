import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/index.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class GlpiSyncScreen extends StatefulWidget {
  const GlpiSyncScreen({super.key});

  @override
  State<GlpiSyncScreen> createState() => _GlpiSyncScreenState();
}

class _GlpiSyncScreenState extends State<GlpiSyncScreen> {
  final GlpiService _glpiService = GlpiService();
  List<Map<String, dynamic>> _assets = [];
  bool _isLoading = false;
  String _status = 'Listo';

  @override
  void initState() {
    super.initState();
    _loadAssets();
  }

  Future<void> _loadAssets() async {
    setState(() {
      _isLoading = true;
      _status = 'Cargando assets de GLPI...';
    });

    try {
      await _glpiService.init();
      final assets = await _glpiService.getAssets();
      setState(() {
        _assets = assets
            .map(
              (asset) => {
                'id': asset.id.toString(),
                'name': asset.name,
                'serial': asset.serial ?? '',
                'location': asset.location ?? '',
                'description': asset.description ?? '',
              },
            )
            .toList();
        _status = 'Sincronizados ${_assets.length} assets';
      });
    } catch (_) {
      setState(() {
        _status = 'No fue posible conectar con GLPI';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No fue posible sincronizar los activos.'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _testConnection() async {
    setState(() => _isLoading = true);
    await _loadAssets();
    setState(() => _isLoading = false);
  }

  Future<void> _clearConfig() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    setState(() {
      _assets = [];
      _status = 'Config borrada';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sincronización'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _testConnection,
          ),
        ],
      ),
      body: AppPageList(
        children: [
          const AppHeroHeader(
            title: 'Centro de sincronización',
            subtitle:
                'Consulta la conectividad y actualiza los activos de GLPI.',
            icon: Icons.sync_outlined,
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSectionHeader(
                  title: 'Estado GLPI',
                  icon: Icons.cloud_outlined,
                  trailing: AppStatusChip(
                    label: _isLoading
                        ? 'Sincronizando'
                        : _status.startsWith('No fue')
                        ? 'Error'
                        : 'Sincronizado',
                    icon: _isLoading
                        ? Icons.sync_outlined
                        : _status.startsWith('No fue')
                        ? Icons.error_outline
                        : Icons.cloud_done_outlined,
                    tone: _isLoading
                        ? AppStatusTone.primary
                        : _status.startsWith('No fue')
                        ? AppStatusTone.error
                        : AppStatusTone.success,
                  ),
                ),
                const SizedBox(height: 16),
                Text(_status),
                if (_isLoading) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      icon: const Icon(Icons.sync),
                      label: const Text('Sincronizar activos'),
                      onPressed: _isLoading ? null : _loadAssets,
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Borrar configuración'),
                      onPressed: _clearConfig,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_assets.isEmpty && !_isLoading)
            const AppStateView(
              icon: Icons.cloud_queue_outlined,
              title: 'Sin activos sincronizados',
              message: 'Usa “Sincronizar activos” para cargar el inventario.',
            )
          else
            for (final asset in _assets)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.inventory_2_outlined),
                    title: Text(asset['name']),
                    subtitle: Text('Serie: ${asset['serial']}'),
                    trailing: Text('#${asset['id']}'),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
