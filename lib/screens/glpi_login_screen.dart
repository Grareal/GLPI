import 'dart:async';

import 'package:flutter/material.dart';

import '../routes/app_routes.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_auth_service.dart';
import '../services/glpi_inventory_repository.dart';
import '../services/connectivity_sync_coordinator.dart';
import '../themes/app_colors.dart';
import '../themes/app_tokens.dart';
import '../widgets/index.dart';

class GlpiLoginScreen extends StatefulWidget {
  const GlpiLoginScreen({super.key});

  @override
  State<GlpiLoginScreen> createState() => _GlpiLoginScreenState();
}

class _GlpiLoginScreenState extends State<GlpiLoginScreen>
    with TickerProviderStateMixin {
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  late final AnimationController _logoAnimationController;
  late final AnimationController _formAnimationController;
  late final Animation<double> _logoScaleAnimation;
  late final Animation<Offset> _formSlideAnimation;

  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController();
    _passwordController = TextEditingController();

    _logoAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _formAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _logoScaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoAnimationController,
        curve: Curves.elasticOut,
      ),
    );
    _formSlideAnimation =
        Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _formAnimationController,
            curve: Curves.easeOut,
          ),
        );

    _logoAnimationController.forward();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _formAnimationController.forward();
      }
    });

    _loadConfig();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _logoAnimationController.dispose();
    _formAnimationController.dispose();
    super.dispose();
  }

  Future<void> _loadConfig() async {
    try {
      await GlpiApiService.instance.loadConfig();
      final config = GlpiApiService.instance.config.value;
      _usernameController.text = config.lastLoginName ?? '';
    } catch (error) {
      _error = error.toString();
    }

    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  Future<void> _handleLogin() async {
    if (_usernameController.text.trim().isEmpty ||
        _passwordController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ingresa usuario y contrasena para continuar'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final config = GlpiApiService.instance.config.value;
      if (config.serverUrl.trim().isEmpty || config.appToken.trim().isEmpty) {
        throw const GlpiApiException(
          'Configura el servidor y App-Token de GLPI antes de iniciar sesion.',
        );
      }
      await GlpiAuthService.instance.signIn(
        serverUrl: config.serverUrl,
        login: _usernameController.text.trim(),
        password: _passwordController.text,
      );

      // Refresca inventario y reanuda la cola durable sin retrasar la entrada.
      unawaited(GlpiInventoryRepository.instance.syncSilently());
      unawaited(ConnectivitySyncCoordinator.instance.recheck());

      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _showConnectionSettings() async {
    final current = GlpiApiService.instance.config.value;
    final serverController = TextEditingController(text: current.serverUrl);
    final appTokenController = TextEditingController(text: current.appToken);
    String? validationError;

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Conexion GLPI'),
            content: SizedBox(
              width: 480,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: serverController,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'URL de GLPI',
                      hintText: 'https://glpi.ejemplo/apirest.php',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: appTokenController,
                    obscureText: true,
                    enableSuggestions: false,
                    autocorrect: false,
                    decoration: const InputDecoration(labelText: 'App-Token'),
                  ),
                  if (validationError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      validationError!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Text(
                    'Usa HTTPS en ambientes reales. HTTP solo se admite para localhost.',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () async {
                  final rawUrl = serverController.text.trim();
                  final appToken = appTokenController.text.trim();
                  final normalized = rawUrl.contains('://')
                      ? rawUrl
                      : 'https://$rawUrl';
                  final uri = Uri.tryParse(normalized);
                  final isLoopback =
                      uri?.host == 'localhost' ||
                      uri?.host == '127.0.0.1' ||
                      uri?.host == '::1';
                  if (uri == null ||
                      !uri.hasScheme ||
                      uri.host.isEmpty ||
                      appToken.isEmpty ||
                      (uri.scheme != 'https' && !isLoopback)) {
                    setDialogState(() {
                      validationError =
                          'Captura una URL HTTPS valida y un App-Token.';
                    });
                    return;
                  }
                  await GlpiApiService.instance.saveConfig(
                    current.copyWith(serverUrl: normalized, appToken: appToken),
                  );
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }
                },
                child: const Text('Guardar'),
              ),
            ],
          ),
        ),
      );
    } finally {
      serverController.dispose();
      appTokenController.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final form = SlideTransition(
      position: _formSlideAnimation,
      child: FadeTransition(
        opacity: _formAnimationController,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: AppCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Bienvenido', style: theme.textTheme.headlineSmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Inicia sesión con tus credenciales de GLPI.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else ...[
                  CustomTextField(
                    label: 'Usuario',
                    hint: 'Ingresa tu usuario',
                    controller: _usernameController,
                    prefixIcon: Icons.person_outline,
                    keyboardType: TextInputType.text,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  CustomTextField(
                    label: 'Contraseña',
                    hint: 'Ingresa tu contraseña',
                    controller: _passwordController,
                    prefixIcon: Icons.lock_outline,
                    suffixIcon: _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    obscureText: _obscurePassword,
                    onSuffixIconPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _isSubmitting ? null : _showConnectionSettings,
                      icon: const Icon(Icons.settings_ethernet_outlined),
                      label: const Text('Configurar conexión GLPI'),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    AppStatusChip(
                      label: appUserSafeError(
                        _error,
                        fallback:
                            'No fue posible iniciar sesión. Verifica tus datos y la conexión.',
                      ),
                      icon: Icons.error_outline,
                      tone: AppStatusTone.error,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  CustomButton(
                    label: 'Iniciar sesión',
                    onPressed: _isSubmitting ? () {} : _handleLogin,
                    icon: Icons.login,
                    isLoading: _isSubmitting,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final desktop = constraints.maxWidth >= 900;
            final brand = _LoginBrand(
              compact: !desktop,
              animation: _logoScaleAnimation,
            );
            if (desktop) {
              return Row(
                children: [
                  Expanded(flex: 5, child: brand),
                  Expanded(
                    flex: 6,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.xxl),
                      child: Center(child: form),
                    ),
                  ),
                ],
              );
            }
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  brand,
                  const SizedBox(height: AppSpacing.lg),
                  form,
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LoginBrand extends StatelessWidget {
  const _LoginBrand({required this.compact, required this.animation});

  final bool compact;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = compact ? scheme.onSurface : Colors.white;
    final content = ScaleTransition(
      scale: animation,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 64 : 88,
            height: compact ? 64 : 88,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: compact
                  ? scheme.primaryContainer
                  : Colors.white.withValues(alpha: .12),
              borderRadius: AppRadius.largeBorder,
              border: Border.all(color: Colors.white.withValues(alpha: .18)),
            ),
            child: Icon(
              Icons.inventory_2_outlined,
              size: compact ? 32 : 44,
              color: compact ? scheme.primary : Colors.white,
            ),
          ),
          SizedBox(height: compact ? AppSpacing.sm : AppSpacing.lg),
          Text(
            'InventoryFront',
            style:
                (compact
                        ? Theme.of(context).textTheme.titleLarge
                        : Theme.of(context).textTheme.displayMedium)
                    ?.copyWith(color: foreground),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Gestión corporativa de activos y resguardos',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: compact
                  ? scheme.onSurfaceVariant
                  : Colors.white.withValues(alpha: .8),
            ),
          ),
        ],
      ),
    );
    if (compact) return content;
    return ColoredBox(
      color: AppColors.primaryDark,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Center(child: content),
      ),
    );
  }
}
