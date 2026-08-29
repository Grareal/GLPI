import 'package:flutter/material.dart';
import '../routes/app_routes.dart';
import '../services/legacy_api_service.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class LegacyHomeScreen extends StatefulWidget {
  const LegacyHomeScreen({super.key});

  @override
  State<LegacyHomeScreen> createState() => _LegacyHomeScreenState();
}

class _LegacyHomeScreenState extends State<LegacyHomeScreen> {
  bool _loading = true;
  bool _connected = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkConnection();
  }

  Future<void> _checkConnection() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final service = LegacyApiService.instance;
      await service.getFamilias();
      if (!mounted) return;
      setState(() {
        _connected = true;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _connected = false;
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _navigateTo(String route) {
    Navigator.of(context).pushNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ICS System Legacy')),
      body: AnimatedBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: AppResponsiveContent(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: AppHeroHeader(
                      title: 'Datos Legacy',
                      subtitle:
                          'Consulta el inventario historico del sistema ICS.',
                      icon: Icons.cloud_outlined,
                    ),
                  ),
                  if (_loading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (!_connected) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.cloud_off,
                              color: AppColors.error,
                              size: 40,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No se pudo conectar con el servidor ICS.',
                              style: TextStyle(color: AppColors.error),
                              textAlign: TextAlign.center,
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                _error!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            CustomButton(
                              label: 'Reintentar',
                              onPressed: _checkConnection,
                              icon: Icons.refresh,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  color: AppColors.success,
                                  size: 16,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Conectado',
                                  style: TextStyle(
                                    color: AppColors.success,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 16,
                            children: [
                              AnimatedMenuItem(
                                title: 'Articulos',
                                subtitle: 'Inventario historico',
                                icon: Icons.inventory_2,
                                iconColor: Colors.white,
                                backgroundColor: const Color(0xFF1D3557),
                                onTap: () =>
                                    _navigateTo(AppRoutes.legacyInventory),
                              ),
                              AnimatedMenuItem(
                                title: 'Resguardos',
                                subtitle: 'Asignaciones anteriores',
                                icon: Icons.receipt_long,
                                iconColor: Colors.white,
                                backgroundColor: const Color(0xFF2C3E50),
                                onTap: () =>
                                    _navigateTo(AppRoutes.legacyResguardos),
                              ),
                              AnimatedMenuItem(
                                title: 'Empleados',
                                subtitle: 'Catalogo de personal',
                                icon: Icons.group,
                                iconColor: Colors.white,
                                backgroundColor: const Color(0xFF3D5A80),
                                onTap: () =>
                                    _navigateTo(AppRoutes.legacyEmployee),
                              ),
                              AnimatedMenuItem(
                                title: 'Facturas',
                                subtitle: 'Comprobantes historicos',
                                icon: Icons.receipt,
                                iconColor: Colors.white,
                                backgroundColor: const Color(0xFF5E7B8C),
                                onTap: () =>
                                    _navigateTo(AppRoutes.legacyFacturas),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
