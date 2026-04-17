import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../routes/app_routes.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_auth_service.dart';
import '../services/performance_service.dart';
import '../services/theme_service.dart';
import '../services/glpi_offline_repository.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class GlpiSettingsScreen extends StatefulWidget {
  const GlpiSettingsScreen({super.key});

  @override
  State<GlpiSettingsScreen> createState() => _GlpiSettingsScreenState();
}

class _GlpiSettingsScreenState extends State<GlpiSettingsScreen> {
  late final TextEditingController _serverController;
  late final TextEditingController _userTokenController;
  late final TextEditingController _appTokenController;
  late final TextEditingController _aliasController;

  bool _saving = false;
  bool _loadingEntities = false;
  bool _hideUserToken = true;
  bool _hideAppToken = true;
  List<Map<String, dynamic>> _entities = const [];
  int? _selectedEntityId;

  @override
  void initState() {
    super.initState();
    final config = GlpiApiService.instance.config.value;
    _serverController = TextEditingController(text: config.serverUrl);
    _userTokenController = TextEditingController(text: config.userToken);
    _appTokenController = TextEditingController(text: config.appToken);
    _aliasController = TextEditingController(text: config.alias);
    _selectedEntityId =
        GlpiApiService.instance.session.value?.activeEntityId ??
        config.entityId;
    _loadEntities();
  }

  @override
  void dispose() {
    _serverController.dispose();
    _userTokenController.dispose();
    _appTokenController.dispose();
    _aliasController.dispose();
    super.dispose();
  }

  Future<void> _loadEntities() async {
    if (_loadingEntities) return;
    setState(() => _loadingEntities = true);
    try {
      final items = await GlpiApiService.instance.getAvailableEntities();
      if (!mounted) return;
      setState(() {
        _entities = items;
        // Si no hay entidad seleccionada pero solo hay una disponible, la sugerimos.
        if (_selectedEntityId == null && items.length == 1) {
          _selectedEntityId = int.tryParse(items.first['id'].toString());
        }
      });
      if (items.isNotEmpty && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Se encontraron ${items.length} entidades.'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error cargando entidades: $error'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loadingEntities = false);
      }
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final currentSession = GlpiApiService.instance.session.value;
    final nextConfig = GlpiApiService.instance.config.value.copyWith(
      serverUrl: _serverController.text.trim(),
      userToken: _userTokenController.text.trim(),
      appToken: _appTokenController.text.trim(),
      alias: _aliasController.text.trim().isEmpty
          ? GlpiApiService.instance.config.value.alias
          : _aliasController.text.trim(),
      entityId: _selectedEntityId,
      clearEntityId: _selectedEntityId == null,
    );

    try {
      await GlpiApiService.instance.saveConfig(nextConfig);

      if (currentSession != null) {
        if (currentSession.isBootstrap) {
          await GlpiApiService.instance.connectAsBootstrapAdmin(
            serverUrl: nextConfig.serverUrl,
          );
        } else if (currentSession.authMode == GlpiAuthMode.serviceToken) {
          await GlpiApiService.instance.connectWithServiceToken(
            nextConfig: nextConfig,
          );
        } else if (_selectedEntityId != null &&
            _selectedEntityId != currentSession.activeEntityId) {
          await GlpiApiService.instance.switchEntity(_selectedEntityId!);
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            currentSession?.authMode == GlpiAuthMode.credentials
                ? 'Configuracion guardada. Algunos cambios se aplicaran por completo en el siguiente inicio de sesion.'
                : 'Configuracion guardada correctamente.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      await _loadEntities();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _signOut() async {
    await GlpiAuthService.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final session = GlpiApiService.instance.session.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Configuracion')),
      body: AnimatedBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppHeroHeader(
              title: 'Configuracion general',
              subtitle:
                  'Sesion actual: ${session?.displayName ?? 'Sin sesion'} (${session?.roleLabel ?? 'N/D'}).',
              icon: Icons.settings_outlined,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  _ReadOnlyLine(
                    label: 'Modo de acceso',
                    value: _authLabel(session?.authMode),
                  ),
                  const SizedBox(height: 12),
                  _ReadOnlyLine(
                    label: 'Entidad activa',
                    value: session?.activeEntityName ?? 'Sin entidad',
                  ),
                  const SizedBox(height: 12),
                  _ReadOnlyLine(
                    label: 'Usuario actual',
                    value: session?.loginName ?? 'Sin sesion',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  CustomTextField(
                    label: 'Servidor',
                    hint: 'http://192.168.0.19',
                    controller: _serverController,
                    prefixIcon: Icons.dns_outlined,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Nombre visible',
                    hint: 'Administrador',
                    controller: _aliasController,
                    prefixIcon: Icons.person_outline,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Acceso de servicio',
                    hint: 'Token de acceso',
                    controller: _userTokenController,
                    prefixIcon: Icons.key_outlined,
                    obscureText: _hideUserToken,
                    suffixIcon: _hideUserToken
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    onSuffixIconPressed: () {
                      setState(() => _hideUserToken = !_hideUserToken);
                    },
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Llave de aplicacion',
                    hint: 'Token de aplicacion',
                    controller: _appTokenController,
                    prefixIcon: Icons.vpn_key_outlined,
                    obscureText: _hideAppToken,
                    suffixIcon: _hideAppToken
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    onSuffixIconPressed: () {
                      setState(() => _hideAppToken = !_hideAppToken);
                    },
                  ),
                  if (session != null) ...[
                    const SizedBox(height: 16),
                    if (_loadingEntities)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(8.0),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    else if (_entities.isNotEmpty)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        isExpanded: true,
                        value: _selectedEntityId,
                        decoration: const InputDecoration(
                          labelText: 'Cambiar entidad activa',
                          prefixIcon: Icon(Icons.account_tree_outlined),
                          helperText: 'Selecciona la entidad para trabajar.',
                        ),
                        items: _entities
                            .map(
                              (entity) => DropdownMenuItem<int>(
                                value: int.tryParse(
                                  entity['id'].toString(),
                                ),
                                child: Text(
                                  (entity['completename'] ??
                                          entity['name'])
                                      ?.toString() ??
                                      'Entidad',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          setState(() => _selectedEntityId = value);
                        },
                      ),
                    ),
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: _loadEntities,
                            icon: const Icon(Icons.refresh),
                            tooltip: 'Recargar entidades',
                          ),
                        ],
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: _loadEntities,
                        icon: const Icon(Icons.sync_outlined),
                        label: const Text('Cargar entidades disponibles'),
                      ),
                  ],
                  const SizedBox(height: 16),
                  ValueListenableBuilder<ThemeMode>(
                    valueListenable: ThemeService.instance.themeMode,
                    builder: (context, mode, _) {
                      return SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Modo oscuro'),
                        subtitle: const Text(
                          'Guardar preferencia visual de la app',
                        ),
                        value: mode == ThemeMode.dark,
                        onChanged: (value) {
                          ThemeService.instance.toggleDarkMode(value);
                        },
                      );
                    },
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable:
                        PerformanceService.instance.highRefreshEnabled,
                    builder: (context, enabled, _) {
                      return SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Modo 120 FPS'),
                        subtitle: const Text(
                          'Solicita una actualizacion mas fluida cuando el dispositivo o navegador soportan alta frecuencia.',
                        ),
                        value: enabled,
                        onChanged: (value) {
                          PerformanceService.instance.setHighRefreshEnabled(
                            value,
                          );
                        },
                      );
                    },
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: PerformanceService.instance.showFpsOverlay,
                    builder: (context, enabled, _) {
                      return SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Visualizador de FPS'),
                        subtitle: ValueListenableBuilder<double>(
                          valueListenable:
                              PerformanceService.instance.currentFps,
                          builder: (context, fps, _) {
                            return Text(
                              'Muestra el rendimiento en tiempo real. Actual: ${fps.toStringAsFixed(0)} FPS.',
                            );
                          },
                        ),
                        value: enabled,
                        onChanged: (value) {
                          PerformanceService.instance.setShowFpsOverlay(value);
                        },
                      );
                    },
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: GlpiOfflineRepository.instance.isOfflineMode,
                    builder: (context, enabled, _) {
                      return SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Modo Trabajo Offline'),
                        subtitle: const Text(
                          'Permite realizar resguardos sin internet y sincronizar despues.',
                        ),
                        value: enabled,
                        onChanged: (value) async {
                          await GlpiOfflineRepository.instance.toggleOfflineMode(value);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(value 
                                  ? 'Modo Offline activado. Los cambios se guardaran localmente.' 
                                  : 'Modo Online activado. Recuerda sincronizar tus pendientes.'),
                                backgroundColor: value ? AppColors.primaryBlue : AppColors.success,
                              ),
                            );
                          }
                        },
                      );
                    },
                  ),
                  ValueListenableBuilder<List<OfflineAction>>(
                    valueListenable: GlpiOfflineRepository.instance.pendingActions,
                    builder: (context, actions, _) {
                      if (actions.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 8),
                        child: CustomButton(
                          label: 'Sincronizar ${actions.length} pendientes',
                          onPressed: () => GlpiOfflineRepository.instance.syncPendingActions(context),
                          icon: Icons.cloud_upload_outlined,
                          backgroundColor: Colors.orange,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  CustomButton(
                    label: 'Guardar configuracion',
                    onPressed: _saving ? () {} : _save,
                    isLoading: _saving,
                    icon: Icons.save_outlined,
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _signOut,
                    icon: const Icon(Icons.logout),
                    label: const Text('Cerrar sesion'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _authLabel(GlpiAuthMode? authMode) {
    switch (authMode) {
      case GlpiAuthMode.credentials:
        return 'Credenciales';
      case GlpiAuthMode.serviceToken:
        return 'Servicio';
      case GlpiAuthMode.bootstrap:
        return 'Administrador';
      case null:
        return 'Sin sesion';
    }
  }
}

class _ReadOnlyLine extends StatelessWidget {
  const _ReadOnlyLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(child: Text(value, textAlign: TextAlign.end)),
      ],
    );
  }
}
