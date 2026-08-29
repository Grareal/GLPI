import 'dart:async';
import 'package:flutter/material.dart';
import '../models/legacy_models.dart';
import '../services/legacy_api_service.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class LegacyResguardosScreen extends StatefulWidget {
  const LegacyResguardosScreen({super.key});

  @override
  State<LegacyResguardosScreen> createState() => _LegacyResguardosScreenState();
}

class _LegacyResguardosScreenState extends State<LegacyResguardosScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  List<LegacyResguardo> _items = const [];
  int _page = 1;
  bool _hasMore = true;
  String _currentQuery = '';
  Timer? _debounce;
  List<LegacyResguardoDetalle> _detalle = const [];
  bool _loadingDetalle = false;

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
      final results = await LegacyApiService.instance.getResguardos(
        page: 1,
        folio: _currentQuery.isNotEmpty ? _currentQuery : null,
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
      final results = await LegacyApiService.instance.getResguardos(
        page: _page + 1,
        folio: _currentQuery.isNotEmpty ? _currentQuery : null,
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

  Future<void> _loadDetalle(String folio) async {
    setState(() {
      _loadingDetalle = true;
      _detalle = const [];
    });
    try {
      final detalle = await LegacyApiService.instance.getResguardoDetalle(
        folio,
      );
      if (!mounted) return;
      setState(() {
        _detalle = detalle;
        _loadingDetalle = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _detalle = const [];
        _loadingDetalle = false;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al cargar detalle: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _showDetails(LegacyResguardo resguardo) {
    _loadDetalle(resguardo.folioResguardo);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Resguardo ${resguardo.folioResguardo}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _detailRow('Folio', resguardo.folioResguardo),
                  _detailRow(
                    'Empresa',
                    resguardo.empresaPlaza.isNotEmpty
                        ? '${resguardo.claveEmpresa} - ${resguardo.empresaPlaza}'
                        : resguardo.claveEmpresa,
                  ),
                  _detailRow(
                    'Empleado',
                    resguardo.nombreEmpleado.isNotEmpty
                        ? '${resguardo.claveEmpleado} - ${resguardo.nombreEmpleado}'
                        : resguardo.claveEmpleado,
                  ),
                  _detailRow('Departamento', resguardo.departamento),
                  _detailRow('Puesto', resguardo.puesto),
                  _detailRow('Fecha Resguardo', resguardo.fechaResguardo),
                  _detailRow('Tipo Movimiento', resguardo.tipoMovimiento),
                  _detailRow('Estatus', resguardo.estatus),
                  _detailRow('Fecha Devolucion', resguardo.fechaDevolucion),
                  if (resguardo.voBo.isNotEmpty)
                    _detailRow('Vo.Bo.', resguardo.voBo),
                  if (resguardo.observaciones.isNotEmpty)
                    _detailRow('Observaciones', resguardo.observaciones),
                  if (resguardo.userAlta.isNotEmpty)
                    _detailRow('Usuario Alta', resguardo.userAlta),
                  if (resguardo.fechaAlta.isNotEmpty)
                    _detailRow('Fecha Alta', resguardo.fechaAlta),
                  if (resguardo.tieneArchivo) _detailRow('Archivo', 'Si'),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    'Detalle (${_detalle.length} articulos)',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_loadingDetalle)
                    const Center(child: CircularProgressIndicator())
                  else if (_detalle.isEmpty)
                    const Text('Sin detalle disponible')
                  else
                    ..._detalle.map(
                      (d) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              d.descripcion,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Serie: ${d.noSerie.isNotEmpty ? d.noSerie : "N/D"} | Cant: ${d.cantidad} | Estatus: ${d.estatus}',
                            ),
                            if (d.noInterno.isNotEmpty)
                              Text('No. Interno: ${d.noInterno}'),
                            if (d.ubicacion.isNotEmpty)
                              Text('Ubicacion: ${d.ubicacion}'),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(child: Text(value.isEmpty ? '-' : value)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Resguardos Legacy')),
      body: AnimatedBackground(
        child: RefreshIndicator(
          onRefresh: _load,
          child: AppPageList(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            children: [
              const AppHeroHeader(
                title: 'Resguardos ICS',
                subtitle: 'Consulta resguardos del sistema legacy.',
                icon: Icons.receipt_long_outlined,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Buscar por folio',
                hint: 'Ingrese el folio del resguardo',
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
                  message: 'No se encontraron resguardos.',
                )
              else ...[
                Text(
                  '${_items.length} resguardos',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                ..._items.map(
                  (r) => Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: InkWell(
                      onTap: () => _showDetails(r),
                      borderRadius: BorderRadius.circular(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  r.folioResguardo,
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
                                  color: r.estatus == 'ACTIVO'
                                      ? AppColors.success.withValues(
                                          alpha: 0.15,
                                        )
                                      : AppColors.warning.withValues(
                                          alpha: 0.15,
                                        ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  r.estatus,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: r.estatus == 'ACTIVO'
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
                                label: 'Empleado',
                                value: r.nombreEmpleado.isNotEmpty
                                    ? r.nombreEmpleado
                                    : r.claveEmpleado,
                              ),
                              _Badge(label: 'Fecha', value: r.fechaResguardo),
                              _Badge(label: 'Tipo', value: r.tipoMovimiento),
                              if (r.departamento.isNotEmpty)
                                _Badge(label: 'Depto', value: r.departamento),
                            ],
                          ),
                        ],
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
                        '${_items.length} resguardos cargados',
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
