import 'package:flutter/material.dart';
import '../models/legacy_models.dart';
import '../services/legacy_api_service.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class LegacyEmployeeScreen extends StatefulWidget {
  const LegacyEmployeeScreen({super.key});

  @override
  State<LegacyEmployeeScreen> createState() => _LegacyEmployeeScreenState();
}

class _LegacyEmployeeScreenState extends State<LegacyEmployeeScreen> {
  final _empresaController = TextEditingController();
  final _empleadoController = TextEditingController();
  bool _loading = false;
  LegacyEmpleado? _empleado;
  String? _error;

  @override
  void dispose() {
    _empresaController.dispose();
    _empleadoController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final empresa = _empresaController.text.trim();
    final empleado = _empleadoController.text.trim();
    if (empresa.isEmpty || empleado.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ingrese empresa y clave de empleado.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }
    setState(() {
      _loading = true;
      _empleado = null;
      _error = null;
    });
    try {
      final result = await LegacyApiService.instance.getEmpleado(
        empresa,
        empleado,
      );
      if (!mounted) return;
      if (result != null) {
        setState(() {
          _empleado = result;
          _loading = false;
        });
      } else {
        setState(() {
          _error = 'Empleado no encontrado.';
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Empleados Legacy')),
      body: AnimatedBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const AppHeroHeader(
                title: 'Consulta de Empleados',
                subtitle:
                    'Busca empleados en el sistema legacy por empresa y clave.',
                icon: Icons.group_outlined,
              ),
              const SizedBox(height: 20),
              CustomTextField(
                label: 'Clave de empresa',
                hint: 'Ej: EMP001',
                controller: _empresaController,
                prefixIcon: Icons.business_outlined,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Clave de empleado',
                hint: 'Ej: E001',
                controller: _empleadoController,
                prefixIcon: Icons.badge_outlined,
              ),
              const SizedBox(height: 20),
              CustomButton(
                label: 'Buscar empleado',
                onPressed: _search,
                isLoading: _loading,
                icon: Icons.search,
              ),
              const SizedBox(height: 20),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (_error != null)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: AppColors.error),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _error!,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ),
                    ],
                  ),
                )
              else if (_empleado != null)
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
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue.withValues(
                                alpha: 0.15,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.person,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _empleado!.nombre,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  _empleado!.puesto,
                                  style: TextStyle(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      _row('Empresa', _empleado!.claveEmpresa),
                      _row('Clave Empleado', _empleado!.claveEmpleado),
                      _row('Departamento', _empleado!.departamento),
                      _row('Division', _empleado!.division),
                      _row('Centro Costo', _empleado!.centroCosto),
                      _row('Indicador', _empleado!.indicador),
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
          Expanded(child: Text(value.isNotEmpty ? value : '-')),
        ],
      ),
    );
  }
}
