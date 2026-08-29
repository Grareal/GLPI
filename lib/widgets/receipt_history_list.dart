import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../routes/app_routes.dart';
import '../services/receipt_history_repository.dart';
import '../themes/app_colors.dart';
import 'app_components.dart';

typedef ReceiptHistoryLoader = Future<ReceiptHistoryPage> Function(int page);

class ReceiptHistoryList extends StatefulWidget {
  const ReceiptHistoryList({
    super.key,
    required this.loader,
    this.assetPerspective = false,
  });

  final ReceiptHistoryLoader loader;
  final bool assetPerspective;

  @override
  State<ReceiptHistoryList> createState() => _ReceiptHistoryListState();
}

class _ReceiptHistoryListState extends State<ReceiptHistoryList> {
  final List<ResguardoRecord> _items = [];
  int _page = 0;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({required bool reset}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _page = 0;
      });
    } else {
      if (_loadingMore || !_hasMore) return;
      setState(() => _loadingMore = true);
    }
    try {
      final targetPage = reset ? 0 : _page + 1;
      final result = await widget.loader(targetPage);
      if (!mounted) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(result.items);
        _page = targetPage;
        _hasMore = result.hasMore;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        final text = error.toString();
        _error = text.length <= 180 ? text : '${text.substring(0, 180)}…';
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const AppSkeletonList(itemCount: 3);
    }
    if (_error != null && _items.isEmpty) {
      return _HistoryMessage(
        icon: Icons.cloud_off_outlined,
        title: 'No se pudo cargar el historial',
        message: appUserSafeError(
          _error,
          fallback: 'Revisa la conexión e inténtalo nuevamente.',
        ),
        actionLabel: 'Reintentar',
        onAction: () => _load(reset: true),
      );
    }
    if (_items.isEmpty) {
      return const _HistoryMessage(
        icon: Icons.history_toggle_off_outlined,
        title: 'Sin resguardos',
        message:
            'No existen resguardos relacionados por ID en GLPI o en la caché local.',
      );
    }

    return Column(
      children: [
        for (final record in _items)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _ReceiptHistoryCard(
              record: record,
              assetPerspective: widget.assetPerspective,
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              appUserSafeError(_error),
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        if (_hasMore)
          OutlinedButton.icon(
            onPressed: _loadingMore ? null : () => _load(reset: false),
            icon: _loadingMore
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.expand_more),
            label: const Text('Cargar más'),
          ),
      ],
    );
  }
}

class _ReceiptHistoryCard extends StatelessWidget {
  const _ReceiptHistoryCard({
    required this.record,
    required this.assetPerspective,
  });

  final ResguardoRecord record;
  final bool assetPerspective;

  @override
  Widget build(BuildContext context) {
    final cancelled = record.receiptStatus == ReceiptStatus.cancelled;
    final assets = record.assetLinks.isEmpty
        ? 'Consultar detalle'
        : record.assetLinks.map((item) => item.name).join(', ');
    return AppCard(
      onTap: () => Navigator.of(
        context,
      ).pushNamed(AppRoutes.receiptDetail, arguments: record),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  record.code,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              AppStatusChip(
                label: record.receiptStatus.label,
                icon: cancelled
                    ? Icons.cancel_outlined
                    : Icons.cloud_done_outlined,
                tone: cancelled ? AppStatusTone.error : AppStatusTone.success,
              ),
            ],
          ),
          Text(
            'Fecha: ${record.ticket.date.isEmpty ? 'N/D' : record.ticket.date}',
          ),
          Text(
            assetPerspective
                ? 'Responsable: ${record.ticket.requester}'
                : 'Activos: $assets',
          ),
          Text(
            'Ubicación: ${record.location.isEmpty ? 'N/D' : record.location}',
          ),
          Text(
            'Técnico: ${record.approvedBy.isEmpty ? 'N/D' : record.approvedBy}',
          ),
          const SizedBox(height: 8),
          const Row(
            children: [
              Icon(Icons.cloud_done_outlined, size: 17),
              SizedBox(width: 6),
              Text('Sincronizado'),
              Spacer(),
              Icon(Icons.picture_as_pdf_outlined, size: 18),
              SizedBox(width: 4),
              Text('Abrir / PDF'),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoryMessage extends StatelessWidget {
  const _HistoryMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return AppStateView(
      icon: icon,
      title: title,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      tone: title.startsWith('No se pudo')
          ? AppStatusTone.error
          : AppStatusTone.neutral,
    );
  }
}
