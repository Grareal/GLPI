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
        _assets = assets.map((asset) => {
          'id': asset.id.toString(),
          'name': asset.name,
          'serial': asset.serial ?? '',
          'location': asset.location ?? '',
          'description': asset.description ?? '',
        }).toList();
        _status = 'Sincronizados ${_assets.length} assets';
      });
    } catch (e) {
      setState(() {
        _status = 'Error: $e';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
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
        title: const Text('Sync GLPI'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _testConnection,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.sync_alt, color: AppColors.primaryBlue),
                        const SizedBox(width: 8),
                        Text(
                          'Estado GLPI',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(_status, style: const TextStyle(fontSize: 16)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.sync),
                            label: const Text('Sync Assets'),
                            onPressed: _isLoading ? null : _loadAssets,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.clear),
                          label: const Text('Clear Config'),
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                          onPressed: _clearConfig,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _assets.isEmpty
                  ? const Center(child: Text('No assets - presiona Sync'))
                  : ListView.builder(
                      itemCount: _assets.length,
                      itemBuilder: (context, index) {
                        final asset = _assets[index];
                        return Card(
                          child: ListTile(
                            title: Text(asset['name']),
                            subtitle: Text('Serial: ${asset['serial']}'),
                            trailing: Text('#${asset['id']}'),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
