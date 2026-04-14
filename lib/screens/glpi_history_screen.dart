import 'dart:async';

import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_history_repository.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class GlpiHistoryScreen extends StatefulWidget {
  const GlpiHistoryScreen({super.key});

  @override
  State<GlpiHistoryScreen> createState() => _GlpiHistoryScreenState();
}

class _GlpiHistoryScreenState extends State<GlpiHistoryScreen> {
  final _searchController = TextEditingController();
  Timer? _pollTimer;

  bool _loading = true;
  String? _error;
  List<HistoryRecord> _records = const [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _pollTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (mounted) {
        _loadHistory(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final items = await GlpiHistoryRepository.instance.fetchHistory();
      if (!mounted) return;
      setState(() {
        _records = items;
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

  List<HistoryRecord> get _filteredRecords {
    final query = _searchController.text.toLowerCase().trim();
    if (query.isEmpty) return _records;
    return _records.where((item) {
      return item.label.toLowerCase().contains(query) ||
          item.description.toLowerCase().contains(query) ||
          item.itemType.toLowerCase().contains(query) ||
          item.userName.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final session = GlpiApiService.instance.session.value;
    final filtered = _filteredRecords;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial'),
        actions: [
          IconButton(
            onPressed: () => _loadHistory(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AnimatedBackground(
        child: RefreshIndicator(
          onRefresh: _loadHistory,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const AppHeroHeader(
                title: 'Bitacora de movimientos',
                subtitle:
                    'Monitorea cambios recientes en usuarios, activos, tickets y resguardos con autoactualizacion.',
                icon: Icons.history_toggle_off_outlined,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  AppHeaderBadge(
                    icon: Icons.history_outlined,
                    label: '${_records.length} eventos',
                  ),
                  AppHeaderBadge(
                    icon: Icons.sync_outlined,
                    label: 'Actualizacion cada 12s',
                  ),
                  AppHeaderBadge(
                    icon: Icons.domain_outlined,
                    label: session?.activeEntityName ?? 'Sin entidad',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Buscar movimiento',
                hint: 'Usuario, accion, descripcion o tipo de item',
                controller: _searchController,
                prefixIcon: Icons.search,
                onChanged: (_) => setState(() {}),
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
                _HistoryStateBox(
                  icon: Icons.error_outline,
                  color: AppColors.error,
                  title: 'No fue posible cargar el historial',
                  message: _error!,
                )
              else if (filtered.isEmpty)
                const _HistoryStateBox(
                  icon: Icons.search_off_outlined,
                  color: AppColors.primaryBlue,
                  title: 'Sin movimientos visibles',
                  message: 'No encontramos eventos con esa busqueda.',
                )
              else
                ...filtered.map(
                  (record) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _HistoryCard(record: record),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.record});

  final HistoryRecord record;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            record.label,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(record.description, style: const TextStyle(height: 1.45)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HistoryBadge(
                label: 'Tipo',
                value: record.itemType.isEmpty ? 'N/D' : record.itemType,
              ),
              _HistoryBadge(
                label: 'ID',
                value: record.itemId?.toString() ?? 'N/D',
              ),
              _HistoryBadge(label: 'Responsable', value: record.userName),
              _HistoryBadge(
                label: 'Fecha',
                value: record.date.isEmpty ? 'N/D' : record.date,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoryBadge extends StatelessWidget {
  const _HistoryBadge({required this.label, required this.value});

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

class _HistoryStateBox extends StatelessWidget {
  const _HistoryStateBox({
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
