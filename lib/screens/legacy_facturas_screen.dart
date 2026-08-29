import 'dart:async';
import 'package:flutter/material.dart';
import '../models/legacy_models.dart';
import '../services/legacy_api_service.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class LegacyFacturasScreen extends StatefulWidget {
  const LegacyFacturasScreen({super.key});

  @override
  State<LegacyFacturasScreen> createState() => _LegacyFacturasScreenState();
}

class _LegacyFacturasScreenState extends State<LegacyFacturasScreen> {
  final _searchController = TextEditingController();
  bool _loading = true;
  String? _error;
  List<LegacyFactura> _facturas = const [];
  String _currentQuery = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final q = _currentQuery.isNotEmpty ? _currentQuery : null;
      final results = await LegacyApiService.instance.getFacturas(noFactura: q);
      if (!mounted) return;
      setState(() {
        _facturas = results;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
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
      appBar: AppBar(title: const Text('Facturas Legacy')),
      body: AnimatedBackground(
        child: RefreshIndicator(
          onRefresh: _load,
          child: AppPageList(
            padding: const EdgeInsets.all(16),
            children: [
              const AppHeroHeader(
                title: 'Facturas ICS',
                subtitle: 'Busca facturas por No. Factura.',
                icon: Icons.receipt_outlined,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Buscar factura',
                hint: 'No. de factura',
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
              else if (_facturas.isEmpty)
                const _EmptyState(
                  icon: Icons.search_off_outlined,
                  color: AppColors.primaryBlue,
                  title: 'Sin facturas',
                  message: 'No se encontraron facturas.',
                )
              else ...[
                Text(
                  '${_facturas.length} facturas',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                ..._facturas.map(
                  (f) => Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                f.noFactura,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (f.tieneFacturaArchivo)
                              const Icon(
                                Icons.description,
                                color: AppColors.success,
                                size: 18,
                              ),
                            if (f.tieneXMLArchivo)
                              const Icon(
                                Icons.code,
                                color: AppColors.primaryBlue,
                                size: 18,
                              ),
                            if (f.tieneOCArchivo)
                              const Icon(
                                Icons.shopping_cart,
                                color: AppColors.warning,
                                size: 18,
                              ),
                          ],
                        ),
                        const Divider(height: 20),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _Badge(
                              label: 'Proveedor',
                              value: f.razonSocial.isNotEmpty
                                  ? f.razonSocial
                                  : 'N/D',
                            ),
                            _Badge(
                              label: 'Fecha',
                              value: f.fechaFactura.isNotEmpty
                                  ? f.fechaFactura
                                  : 'N/D',
                            ),
                            _Badge(
                              label: 'OC',
                              value: f.ordenCompra.isNotEmpty
                                  ? f.ordenCompra
                                  : 'N/D',
                            ),
                            _Badge(
                              label: 'Empresa',
                              value: f.empresaPlaza.isNotEmpty
                                  ? f.empresaPlaza
                                  : 'N/D',
                            ),
                          ],
                        ),
                      ],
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
