import 'dart:async';
import 'package:flutter/material.dart';
import '../models/legacy_models.dart';
import '../routes/app_routes.dart';
import '../services/legacy_api_service.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class LegacyInventoryScreen extends StatefulWidget {
  const LegacyInventoryScreen({super.key});

  @override
  State<LegacyInventoryScreen> createState() => _LegacyInventoryScreenState();
}

class _LegacyInventoryScreenState extends State<LegacyInventoryScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  List<LegacyArticulo> _items = const [];
  int _page = 1;
  bool _hasMore = true;
  String _currentQuery = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_loadingMore &&
        _hasMore &&
        !_loading) {
      _loadMore();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _page = 1;
      _hasMore = true;
      _error = null;
    });
    try {
      final q = _currentQuery.isNotEmpty ? _currentQuery : null;
      final results = await LegacyApiService.instance.getArticulos(
        page: 1,
        descripcion: q,
        noSerie: q,
        noInterno: q,
      );
      if (!mounted) return;
      setState(() {
        _items = results;
        _loading = false;
        _hasMore = results.length >= 50;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final q = _currentQuery.isNotEmpty ? _currentQuery : null;
      final results = await LegacyApiService.instance.getArticulos(
        page: _page + 1,
        descripcion: q,
        noSerie: q,
        noInterno: q,
      );
      if (!mounted) return;
      setState(() {
        _page++;
        _items = [..._items, ...results];
        _hasMore = results.length >= 50;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      final query = value.trim();
      if (_currentQuery != query) {
        _currentQuery = query;
        await _load();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Articulos Legacy')),
      body: AnimatedBackground(
        child: RefreshIndicator(
          onRefresh: _load,
          child: AppPageList(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            children: [
              const AppHeroHeader(
                title: 'Inventario ICS',
                subtitle: 'Busca articulos del sistema legacy.',
                icon: Icons.inventory_2_outlined,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Buscar articulo',
                hint: 'Descripcion, serie o No. interno',
                controller: _searchController,
                prefixIcon: Icons.search,
                onChanged: _onSearchChanged,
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
                _EmptyState(
                  icon: Icons.error_outline,
                  color: AppColors.error,
                  title: 'Error',
                  message: _error!,
                )
              else if (_items.isEmpty)
                const _EmptyState(
                  icon: Icons.search_off_outlined,
                  color: AppColors.primaryBlue,
                  title: 'Sin resultados',
                  message: 'No se encontraron articulos.',
                )
              else ...[
                Text(
                  '${_items.length} artículos',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                ..._items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ArticleCard(
                      item: item,
                      onTap: () => Navigator.of(context).pushNamed(
                        AppRoutes.legacyArticuloDetail,
                        arguments: item,
                      ),
                    ),
                  ),
                ),
                if (_loadingMore)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                if (!_hasMore && _items.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: Text(
                        '${_items.length} artículos cargados',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ArticleCard extends StatelessWidget {
  final LegacyArticulo item;
  final VoidCallback onTap;
  const _ArticleCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.descripcion.isNotEmpty ? item.descripcion : 'S/D',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: item.estatus == 'ACTIVO'
                        ? AppColors.success.withValues(alpha: 0.15)
                        : AppColors.warning.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    item.estatus,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: item.estatus == 'ACTIVO'
                          ? AppColors.success
                          : AppColors.warning,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Badge(
                  label: 'Serie',
                  value: item.noSerie.isNotEmpty ? item.noSerie : 'N/D',
                ),
                _Badge(
                  label: 'Marca',
                  value: item.marca.isNotEmpty ? item.marca : 'N/D',
                ),
                _Badge(
                  label: 'Modelo',
                  value: item.modelo.isNotEmpty ? item.modelo : 'N/D',
                ),
                _Badge(
                  label: 'No. Interno',
                  value: item.noInterno.isNotEmpty ? item.noInterno : 'N/D',
                ),
                if (item.folioResguardoActivo != null)
                  _Badge(label: 'Resguardo', value: item.folioResguardoActivo!),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final String value;
  const _Badge({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text('$label: $value', style: const TextStyle(fontSize: 12)),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String message;
  const _EmptyState({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
  });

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
