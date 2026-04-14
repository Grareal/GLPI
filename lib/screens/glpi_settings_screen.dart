import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../routes/app_routes.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_auth_service.dart';
import '../services/theme_service.dart';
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
    try {
      final items = await GlpiApiService.instance.getAvailableEntities();
      if (!mounted) return;
      setState(() => _entities = items);
    } catch (_) {
      // Sin sesion valida no mostramos selector de entidades.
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
                ? 'Configuracion guardada. Si cambiaste servidor o tokens, el cambio completo aplicara en el siguiente inicio de sesion.'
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

  Future<void> _loginAsPipe() async {
    setState(() => _saving = true);
    try {
      await GlpiApiService.instance.connectAsBootstrapAdmin(
        serverUrl: _serverController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesion super admin pipe iniciada correctamente.'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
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
              title: 'Conexion y seguridad',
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
                    label: 'Servidor GLPI',
                    hint: 'http://192.168.0.19',
                    controller: _serverController,
                    prefixIcon: Icons.dns_outlined,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Alias local',
                    hint: 'Administrador GLPI',
                    controller: _aliasController,
                    prefixIcon: Icons.person_outline,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'User token',
                    hint: 'Token del usuario tecnico',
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
                    label: 'App token',
                    hint: 'Token de la aplicacion GLPI',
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
                  if (_entities.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      initialValue: _selectedEntityId,
                      decoration: const InputDecoration(
                        labelText: 'Entidad activa',
                        prefixIcon: Icon(Icons.account_tree_outlined),
                      ),
                      items: _entities
                          .map(
                            (entity) => DropdownMenuItem<int>(
                              value: int.tryParse(entity['id'].toString()),
                              child: Text(
                                entity['name']?.toString() ?? 'Entidad',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() => _selectedEntityId = value);
                      },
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
                  const SizedBox(height: 10),
                  CustomButton(
                    label: 'Guardar configuracion',
                    onPressed: _saving ? () {} : _save,
                    isLoading: _saving,
                    icon: Icons.save_outlined,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _loginAsPipe,
                    icon: const Icon(Icons.admin_panel_settings_outlined),
                    label: const Text('Reconectar como pipe'),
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
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: AppColors.warning),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'El login por usuario y contrasena depende de que GLPI tenga habilitada la opcion de credenciales en API. Mientras tanto, pipe funciona como respaldo super admin dentro de la app.',
                      style: TextStyle(color: AppColors.warning, height: 1.45),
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

  String _authLabel(GlpiAuthMode? authMode) {
    switch (authMode) {
      case GlpiAuthMode.credentials:
        return 'Credenciales GLPI';
      case GlpiAuthMode.serviceToken:
        return 'Token de servicio';
      case GlpiAuthMode.bootstrap:
        return 'Bootstrap pipe';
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
