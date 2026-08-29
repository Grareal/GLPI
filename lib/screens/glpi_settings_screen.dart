import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../routes/app_routes.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_auth_service.dart';
import '../services/office_smtp_config.dart';
import '../services/receipt_email_service.dart';
import '../services/theme_service.dart';
import '../services/glpi_offline_repository.dart';
import '../services/connectivity_sync_coordinator.dart';
import '../services/sync_status_presenter.dart';
import '../services/catalog_sync_service.dart';
import '../services/last_login_service.dart';
import '../themes/app_colors.dart';
import '../themes/app_tokens.dart';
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
  late final TextEditingController _smtpHostController;
  late final TextEditingController _smtpPortController;
  late final TextEditingController _smtpUserController;
  late final TextEditingController _smtpPasswordController;
  late final TextEditingController _smtpSenderController;
  late final TextEditingController _smtpTestController;

  bool _saving = false;
  bool _savingSmtp = false;
  bool _testingSmtp = false;
  bool _loadingEntities = false;
  bool _hideUserToken = true;
  bool _hideAppToken = true;
  bool _hideSmtpPassword = true;
  bool _smtpStartTls = true;
  bool _smtpIgnoreBadCertificate = false;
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
    _smtpHostController = TextEditingController();
    _smtpPortController = TextEditingController();
    _smtpUserController = TextEditingController();
    _smtpPasswordController = TextEditingController();
    _smtpSenderController = TextEditingController();
    _smtpTestController = TextEditingController();
    _selectedEntityId =
        GlpiApiService.instance.session.value?.activeEntityId ??
        config.entityId;
    _loadEntities();
    _loadSmtpConfig();
    CatalogSyncService.instance.loadState();
  }

  @override
  void dispose() {
    _serverController.dispose();
    _userTokenController.dispose();
    _appTokenController.dispose();
    _aliasController.dispose();
    _smtpHostController.dispose();
    _smtpPortController.dispose();
    _smtpUserController.dispose();
    _smtpPasswordController.dispose();
    _smtpSenderController.dispose();
    _smtpTestController.dispose();
    super.dispose();
  }

  Future<void> _loadSmtpConfig() async {
    final config = await OfficeSmtpConfig.load();
    if (!mounted) return;
    setState(() {
      _smtpHostController.text = config.host;
      _smtpPortController.text = config.port.toString();
      _smtpUserController.text = config.username;
      _smtpPasswordController.text = config.password;
      _smtpSenderController.text = config.senderName;
      _smtpStartTls = config.useStartTls;
      _smtpIgnoreBadCertificate = config.ignoreBadCertificate;
    });
  }

  OfficeSmtpConfig _buildSmtpConfig() {
    return OfficeSmtpConfig(
      host: _smtpHostController.text.trim().isEmpty
          ? 'smtp.gmail.com'
          : _smtpHostController.text.trim(),
      port: int.tryParse(_smtpPortController.text.trim()) ?? 587,
      username: _smtpUserController.text.trim(),
      password: _smtpPasswordController.text,
      senderName: _smtpSenderController.text.trim().isEmpty
          ? 'Resguardos TI'
          : _smtpSenderController.text.trim(),
      useStartTls: _smtpStartTls,
      ignoreBadCertificate: _smtpIgnoreBadCertificate,
    );
  }

  Future<void> _saveSmtpConfig() async {
    setState(() => _savingSmtp = true);
    try {
      await _buildSmtpConfig().save();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Configuracion SMTP guardada.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appUserSafeError(error.toString())),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _savingSmtp = false);
    }
  }

  Future<void> _testSmtpConfig() async {
    setState(() => _testingSmtp = true);
    try {
      final config = _buildSmtpConfig();
      await config.save();
      await ReceiptEmailService(smtpConfig: config).sendTestEmail(
        _smtpTestController.text.trim().isEmpty
            ? config.username
            : _smtpTestController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Correo de prueba enviado.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appUserSafeError(error.toString())),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _testingSmtp = false);
    }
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
          content: Text(appUserSafeError(error.toString())),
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
        if (currentSession.authMode == GlpiAuthMode.serviceToken) {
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
          content: Text(appUserSafeError(error.toString())),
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
        child: AppPageList(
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
                borderRadius: AppRadius.largeBorder,
              ),
              child: Column(
                children: [
                  const AppSectionHeader(
                    title: 'Sesión actual',
                    subtitle: 'Identidad, perfil y entidad de trabajo',
                    icon: Icons.account_circle_outlined,
                  ),
                  const SizedBox(height: 20),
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
                  const SizedBox(height: 12),
                  FutureBuilder<DateTime?>(
                    future: const LastLoginService().read(),
                    builder: (context, snapshot) => _ReadOnlyLine(
                      label: 'Último login exitoso',
                      value: snapshot.data?.toString() ?? 'No registrado',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: AppRadius.largeBorder,
              ),
              child: Column(
                children: [
                  const AppSectionHeader(
                    title: 'Conexión GLPI',
                    subtitle: 'Servidor y credenciales configuradas',
                    icon: Icons.dns_outlined,
                  ),
                  const SizedBox(height: 20),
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
                                helperText:
                                    'Selecciona la entidad para trabajar.',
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
                  const Divider(),
                  const SizedBox(height: 16),
                  const AppSectionHeader(
                    title: 'Apariencia y operación',
                    subtitle: 'Preferencias locales de este dispositivo',
                    icon: Icons.tune_outlined,
                  ),
                  const SizedBox(height: 8),
                  ValueListenableBuilder<ThemeMode>(
                    valueListenable: ThemeService.instance.themeMode,
                    builder: (context, mode, _) {
                      return Material(
                        color: Colors.transparent,
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Modo oscuro'),
                          subtitle: const Text(
                            'Guardar preferencia visual de la app',
                          ),
                          value: mode == ThemeMode.dark,
                          onChanged: (value) {
                            ThemeService.instance.toggleDarkMode(value);
                          },
                        ),
                      );
                    },
                  ),

                  ValueListenableBuilder<bool>(
                    valueListenable:
                        GlpiOfflineRepository.instance.isOfflineMode,
                    builder: (context, enabled, _) {
                      return Material(
                        color: Colors.transparent,
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Modo Trabajo Offline'),
                          subtitle: const Text(
                            'Permite realizar resguardos sin internet y sincronizar despues.',
                          ),
                          value: enabled,
                          onChanged: (value) async {
                            await GlpiOfflineRepository.instance
                                .toggleOfflineMode(value);
                            if (!value) {
                              await ConnectivitySyncCoordinator.instance
                                  .recheck();
                            }
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    value
                                        ? 'Modo Offline activado. Los cambios se guardaran localmente.'
                                        : 'Modo Online activado. Se revisaron los pendientes para sincronizarlos.',
                                  ),
                                  backgroundColor: value
                                      ? AppColors.primaryBlue
                                      : AppColors.success,
                                ),
                              );
                            }
                          },
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),
                  const AppSectionHeader(
                    title: 'Sincronización',
                    subtitle:
                        'Pendientes, conectividad y catálogos disponibles',
                    icon: Icons.sync_outlined,
                  ),
                  const SizedBox(height: 8),
                  ValueListenableBuilder<List<OfflineAction>>(
                    valueListenable:
                        GlpiOfflineRepository.instance.pendingActions,
                    builder: (context, actions, _) {
                      if (actions.isEmpty) return const SizedBox.shrink();
                      const presenter = SyncStatusPresenter();
                      return Column(
                        children: [
                          for (final action in actions)
                            Builder(
                              builder: (context) {
                                final status = presenter.fromAction(action);
                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(
                                    Icons.cloud_queue_outlined,
                                  ),
                                  title: Text(
                                    action.data['code']?.toString() ??
                                        action.id,
                                  ),
                                  subtitle: Text(
                                    [
                                      status.label,
                                      if (status.lastAttempt != null)
                                        'Último intento: ${status.lastAttempt!.toLocal()}',
                                      if (status.nextRetry != null)
                                        'Próximo retry: ${status.nextRetry!.toLocal()}',
                                      if (status.safeError != null)
                                        status.safeError!,
                                    ].join('\n'),
                                  ),
                                  trailing:
                                      action.data['stage'] ==
                                          'PENDING_VALIDATION'
                                      ? IconButton(
                                          tooltip: 'Resolver conflicto',
                                          onPressed: () =>
                                              Navigator.of(context).pushNamed(
                                                AppRoutes.reconcileReceipt,
                                                arguments: action.id,
                                              ),
                                          icon: const Icon(
                                            Icons.rule_folder_outlined,
                                          ),
                                        )
                                      : status.canRetry
                                      ? IconButton(
                                          tooltip: 'Reintentar',
                                          onPressed: () async {
                                            await GlpiOfflineRepository.instance
                                                .syncReceiptJob(
                                                  action.id,
                                                  manualRetry: true,
                                                );
                                          },
                                          icon: const Icon(Icons.refresh),
                                        )
                                      : null,
                                );
                              },
                            ),
                          Padding(
                            padding: const EdgeInsets.only(top: 8, bottom: 8),
                            child: CustomButton(
                              label: 'Sincronizar ${actions.length} pendientes',
                              onPressed: () => GlpiOfflineRepository.instance
                                  .syncPendingActions(context),
                              icon: Icons.cloud_upload_outlined,
                              backgroundColor: AppColors.warning,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  ValueListenableBuilder<ConnectivitySyncState>(
                    valueListenable: ConnectivitySyncCoordinator.instance.state,
                    builder: (context, state, _) {
                      final presentation = switch (state) {
                        ConnectivitySyncState.offline => (
                          'Offline',
                          Icons.cloud_off_outlined,
                          AppStatusTone.warning,
                          'Sin red',
                        ),
                        ConnectivitySyncState.checkingGlpi => (
                          'Verificando',
                          Icons.wifi_find_outlined,
                          AppStatusTone.primary,
                          'Verificando GLPI…',
                        ),
                        ConnectivitySyncState.glpiUnavailable => (
                          'No disponible',
                          Icons.cloud_off_outlined,
                          AppStatusTone.error,
                          'Hay red, pero GLPI no responde',
                        ),
                        ConnectivitySyncState.online => (
                          'Sincronizado',
                          Icons.cloud_done_outlined,
                          AppStatusTone.success,
                          'GLPI disponible',
                        ),
                        ConnectivitySyncState.syncing => (
                          'Sincronizando',
                          Icons.sync_outlined,
                          AppStatusTone.primary,
                          'Sincronizando pendientes…',
                        ),
                        ConnectivitySyncState.error => (
                          'Error',
                          Icons.error_outline,
                          AppStatusTone.error,
                          'Error temporal de sincronización',
                        ),
                      };
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(presentation.$2),
                        title: const Text('Conectividad GLPI'),
                        subtitle: Text(presentation.$4),
                        trailing: AppStatusChip(
                          label: presentation.$1,
                          icon: presentation.$2,
                          tone: presentation.$3,
                        ),
                      );
                    },
                  ),
                  ValueListenableBuilder<CatalogSyncProgress>(
                    valueListenable: CatalogSyncService.instance.progress,
                    builder: (context, progress, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (progress.running)
                          LinearProgressIndicator(
                            value: progress.total == 0
                                ? null
                                : progress.completed / progress.total,
                          ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.category_outlined),
                          title: const Text('Catálogos locales'),
                          subtitle: Text(
                            [
                              if (progress.lastSuccessfulSync != null)
                                'Última sincronización: ${progress.lastSuccessfulSync!.toLocal()}'
                              else
                                'Sin sincronización completa registrada',
                              if (progress.errors.isNotEmpty)
                                '${progress.errors.length} catálogo(s) con error',
                            ].join('\n'),
                          ),
                          trailing: IconButton(
                            tooltip: 'Sincronizar catálogos',
                            onPressed: progress.running
                                ? null
                                : CatalogSyncService.instance.syncAll,
                            icon: const Icon(Icons.sync),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 16),
                  const AppSectionHeader(
                    title: 'Correo SMTP',
                    subtitle: 'Configuración del envío de resguardos',
                    icon: Icons.alternate_email_outlined,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Servidor SMTP',
                    hint: 'smtp.gmail.com',
                    controller: _smtpHostController,
                    prefixIcon: Icons.dns_outlined,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Puerto',
                    hint: '587',
                    controller: _smtpPortController,
                    keyboardType: TextInputType.number,
                    prefixIcon: Icons.settings_ethernet_outlined,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Correo remitente',
                    hint: 'correo@empresa.com',
                    controller: _smtpUserController,
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: Icons.email_outlined,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'App Password',
                    hint: 'Contrasena de aplicacion',
                    controller: _smtpPasswordController,
                    obscureText: _hideSmtpPassword,
                    prefixIcon: Icons.password_outlined,
                    suffixIcon: _hideSmtpPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    onSuffixIconPressed: () {
                      setState(() => _hideSmtpPassword = !_hideSmtpPassword);
                    },
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Nombre remitente',
                    hint: 'Resguardos TI',
                    controller: _smtpSenderController,
                    prefixIcon: Icons.badge_outlined,
                  ),
                  Material(
                    color: Colors.transparent,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Usar STARTTLS'),
                      value: _smtpStartTls,
                      onChanged: (value) =>
                          setState(() => _smtpStartTls = value),
                    ),
                  ),
                  Material(
                    color: Colors.transparent,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Ignorar certificado invalido'),
                      value: _smtpIgnoreBadCertificate,
                      onChanged: (value) =>
                          setState(() => _smtpIgnoreBadCertificate = value),
                    ),
                  ),
                  const SizedBox(height: 8),
                  CustomTextField(
                    label: 'Correo para prueba',
                    hint: 'Si queda vacio se usa el remitente',
                    controller: _smtpTestController,
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: Icons.mark_email_read_outlined,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _savingSmtp ? null : _saveSmtpConfig,
                          icon: _savingSmtp
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: const Text('Guardar SMTP'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _testingSmtp ? null : _testSmtpConfig,
                          icon: _testingSmtp
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.send_outlined),
                          label: const Text('Probar'),
                        ),
                      ),
                    ],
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
