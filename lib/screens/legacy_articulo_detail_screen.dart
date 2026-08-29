import 'package:flutter/material.dart';
import '../models/glpi_models.dart';
import '../models/legacy_models.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_inventory_repository.dart';
import '../services/legacy_api_service.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class LegacyArticuloDetailScreen extends StatefulWidget {
  final LegacyArticulo articulo;
  const LegacyArticuloDetailScreen({super.key, required this.articulo});

  @override
  State<LegacyArticuloDetailScreen> createState() =>
      _LegacyArticuloDetailScreenState();
}

class _LegacyArticuloDetailScreenState
    extends State<LegacyArticuloDetailScreen> {
  bool _migrating = false;
  bool _alreadyExists = false;
  bool _checkingExisting = true;
  InventoryAsset? _existingAsset;
  LegacyResguardo? _resguardo;

  @override
  void initState() {
    super.initState();
    _checkExisting();
    _loadResguardo();
  }

  Future<void> _checkExisting() async {
    try {
      final session = GlpiApiService.instance.session.value;
      if (session != null && widget.articulo.noSerie.isNotEmpty) {
        final results = await GlpiInventoryRepository.instance.queryAssets(
          query: widget.articulo.noSerie,
          limit: 5,
        );
        if (results.any((a) => a.serial == widget.articulo.noSerie)) {
          _existingAsset = results.firstWhere(
            (a) => a.serial == widget.articulo.noSerie,
          );
          _alreadyExists = true;
        }
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() => _checkingExisting = false);
  }

  Future<void> _loadResguardo() async {
    if (widget.articulo.folioResguardoActivo == null) return;
    try {
      final r = await LegacyApiService.instance.getResguardoByFolio(
        widget.articulo.folioResguardoActivo!,
      );
      if (!mounted) return;
      setState(() => _resguardo = r);
    } catch (_) {}
  }

  Future<void> _migrateToGlpi() async {
    setState(() => _migrating = true);
    try {
      final session = GlpiApiService.instance.session.value;
      if (session == null) {
        throw Exception('Debe iniciar sesion en GLPI primero.');
      }

      final a = widget.articulo;
      await GlpiInventoryRepository.instance.createAsset(
        name: a.noSerie.isNotEmpty ? a.noSerie : a.descripcion,
        serial: a.noSerie,
        inventoryNumber: a.noInterno.isNotEmpty
            ? a.noInterno
            : '${a.idArticulo}',
        comment:
            'Migrado de ICS_System (Art #${a.idArticulo})\n'
            'Descripcion: ${a.descripcion}\n'
            'Marca: ${a.marca}\nModelo: ${a.modelo}\n'
            'Familia: ${a.familia} / ${a.subFamilia}\n'
            'Empresa: ${a.empresa}\nProveedor: ${a.proveedor}\n'
            'Factura: ${a.noFactura}\nPrecio: ${a.precio} ${a.moneda}\n'
            'FinGarantia: ${a.finGarantia}\nObservaciones: ${a.observaciones}\n'
            'FolioResguardoActivo: ${a.folioResguardoActivo ?? "Ninguno"}',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Articulo migrado a GLPI exitosamente.'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al migrar: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _migrating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.articulo;
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle Articulo Legacy')),
      body: AnimatedBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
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
                        Expanded(
                          child: Text(
                            a.descripcion.isNotEmpty ? a.descripcion : 'S/D',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: a.estatus == 'ACTIVO'
                                ? AppColors.success.withValues(alpha: 0.15)
                                : AppColors.warning.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            a.estatus,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: a.estatus == 'ACTIVO'
                                  ? AppColors.success
                                  : AppColors.warning,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    _row('ID Articulo', '${a.idArticulo}'),
                    _row('No. Serie', a.noSerie),
                    _row('No. Interno', a.noInterno),
                    _row('Marca', a.marca),
                    _row('Modelo', a.modelo),
                    _row('Familia', '${a.familia} / ${a.subFamilia}'),
                    _row('Empresa', a.empresa),
                    _row('Proveedor', a.proveedor),
                    _row('No. Factura', a.noFactura),
                    _row('Precio', '${a.precio} ${a.moneda}'),
                    _row('Fin Garantia', a.finGarantia),
                    _row('Fecha Alta', a.fechaAlta),
                    if (a.fechaBaja.isNotEmpty) _row('Fecha Baja', a.fechaBaja),
                    _row('Observaciones', a.observaciones),
                    if (a.folioResguardoActivo != null) ...[
                      const Divider(),
                      _row('Resguardo Activo', a.folioResguardoActivo!),
                      if (_resguardo != null) ...[
                        _row(
                          'Empleado',
                          '${_resguardo!.claveEmpleado} - ${_resguardo!.nombreEmpleado}',
                        ),
                        _row('Fecha Resguardo', _resguardo!.fechaResguardo),
                      ],
                    ],
                    const SizedBox(height: 24),
                    if (_checkingExisting)
                      const Center(child: CircularProgressIndicator())
                    else if (_alreadyExists)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle,
                              color: AppColors.success,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Este articulo ya existe en GLPI (${_existingAsset?.name ?? a.noSerie})',
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      CustomButton(
                        label: 'Migrar a GLPI',
                        onPressed: _migrateToGlpi,
                        isLoading: _migrating,
                        icon: Icons.cloud_upload_outlined,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isNotEmpty ? value : '-',
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
