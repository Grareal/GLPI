import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../routes/app_routes.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_auth_service.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class GlpiLoginScreen extends StatefulWidget {
  const GlpiLoginScreen({super.key});

  @override
  State<GlpiLoginScreen> createState() => _GlpiLoginScreenState();
}

class _GlpiLoginScreenState extends State<GlpiLoginScreen> {
  final _serverController = TextEditingController();
  final _loginController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _loading = true;
  bool _submitting = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  @override
  void dispose() {
    _serverController.dispose();
    _loginController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadConfig() async {
    try {
      await GlpiApiService.instance.loadConfig();
      final config = GlpiApiService.instance.config.value;
      _serverController.text = config.serverUrl;
      _loginController.text =
          config.lastLoginName ?? GlpiApiService.bootstrapLogin;
    } catch (error) {
      _error = error.toString();
    }

    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final session = await GlpiAuthService.instance.signIn(
        serverUrl: _serverController.text.trim(),
        login: _loginController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sesion iniciada como ${session.displayName} (${session.roleLabel}).',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: AnimatedBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, viewport) {
              if (_loading) {
                return const Center(child: CircularProgressIndicator());
              }

              final wide = viewport.maxWidth >= 920;

              if (wide) {
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1080),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: SizedBox(
                        height: viewport.maxHeight - 40,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              flex: 11,
                              child: _IntroPanel(theme: theme, compact: false),
                            ),
                            const SizedBox(width: 20),
                            SizedBox(
                              width: 420,
                              child: Align(
                                alignment: Alignment.center,
                                child: SingleChildScrollView(
                                  child: _buildLoginCard(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _IntroPanel(theme: theme, compact: true),
                      const SizedBox(height: 20),
                      _buildLoginCard(context),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildLoginCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Acceso a gestion de activos',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'Inicia con tu nombre de sesion GLPI. Mientras tu API siga bloqueando credenciales, `pipe / pipelong` entra como super admin operativo.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
          const SizedBox(height: 24),
          CustomTextField(
            label: 'Servidor GLPI',
            hint: 'http://192.168.0.19',
            controller: _serverController,
            prefixIcon: Icons.dns_outlined,
          ),
          const SizedBox(height: 16),
          CustomTextField(
            label: 'Nombre de inicio de sesion',
            hint: 'usuario.glpi',
            controller: _loginController,
            prefixIcon: Icons.person_outline,
          ),
          const SizedBox(height: 16),
          CustomTextField(
            label: 'Contrasena',
            hint: 'Contrasena del usuario',
            controller: _passwordController,
            prefixIcon: Icons.lock_outline,
            obscureText: _hidePassword,
            suffixIcon: _hidePassword
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            onSuffixIconPressed: () {
              setState(() => _hidePassword = !_hidePassword);
            },
          ),
          const SizedBox(height: 18),
          if (_error != null) ...[
            _InlineNotice(
              icon: Icons.info_outline,
              color: AppColors.error,
              text: _error!,
            ),
            const SizedBox(height: 16),
          ],
          CustomButton(
            label: 'Entrar al panel',
            onPressed: _submitting ? () {} : _submit,
            isLoading: _submitting,
            icon: Icons.login,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Acceso recomendado',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 6),
                Text(
                  'Super admin bootstrap: usuario `pipe` y contrasena `pipelong`.',
                  style: TextStyle(height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).pushNamed(AppRoutes.appSettings);
            },
            icon: const Icon(Icons.settings_outlined),
            label: const Text('Abrir configuracion avanzada'),
          ),
        ],
      ),
    );
  }
}

class _IntroPanel extends StatelessWidget {
  const _IntroPanel({required this.theme, required this.compact});

  final ThemeData theme;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF10315A), Color(0xFF156CA8), Color(0xFF22A6D5)],
        ),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shield_outlined, color: Colors.white),
                SizedBox(width: 10),
                Text(
                  'GLPI conectado',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Activos, usuarios y resguardos en la misma operacion.',
            style: theme.textTheme.displaySmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'La app ya trabaja sobre datos reales de GLPI para inventario, asignaciones, historial de movimientos y administracion por rol.',
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.90),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 28),
          const _FeatureLine(
            icon: Icons.inventory_2_outlined,
            text:
                'Inventario completo de activos con estado, marca, modelo y ubicacion.',
          ),
          const _FeatureLine(
            icon: Icons.assignment_ind_outlined,
            text:
                'Nuevo resguardo para asignar equipos a usuarios reales de GLPI.',
          ),
          const _FeatureLine(
            icon: Icons.manage_accounts_outlined,
            text:
                'Funciones de administracion reservadas a perfiles super admin.',
          ),
          const _FeatureLine(
            icon: Icons.history_toggle_off_outlined,
            text: 'Bitacora de movimientos y cambios visibles desde historial.',
          ),
          SizedBox(height: compact ? 10 : 0),
          if (!compact) const Spacer(),
          const Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _GlassBadge(label: 'Usuarios'),
              _GlassBadge(label: 'Resguardos'),
              _GlassBadge(label: 'Inventario'),
              _GlassBadge(label: 'Historial'),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeatureLine extends StatelessWidget {
  const _FeatureLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                height: 1.45,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassBadge extends StatelessWidget {
  const _GlassBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InlineNotice extends StatelessWidget {
  const _InlineNotice({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: TextStyle(color: color, height: 1.45)),
          ),
        ],
      ),
    );
  }
}
