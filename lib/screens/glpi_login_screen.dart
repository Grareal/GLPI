import 'package:flutter/material.dart';

import '../routes/app_routes.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_auth_service.dart';
import '../services/glpi_inventory_repository.dart';
import '../themes/app_colors.dart';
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
      _usernameController.text =
          config.lastLoginName ?? GlpiApiService.bootstrapLogin;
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
      await GlpiAuthService.instance.signIn(
        serverUrl: config.serverUrl,
        login: _usernameController.text.trim(),
        password: _passwordController.text,
      );
      
      // Start offline sync in background
      GlpiInventoryRepository.instance.syncSilently();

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  ScaleTransition(
                    scale: _logoScaleAnimation,
                    child: Column(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.9),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primaryBlue.withValues(
                                  alpha: 0.3,
                                ),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.inventory_2,
                            size: 40,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'INVENTORY',
                          style: Theme.of(context).textTheme.displayMedium
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 60),
                  SlideTransition(
                    position: _formSlideAnimation,
                    child: FadeTransition(
                      opacity: _formAnimationController,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Column(
                          children: [
                            Text(
                              'Bienvenido',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Inicia sesion para continuar',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 40),
                            if (_isLoading)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 32),
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              )
                            else ...[
                              CustomTextField(
                                label: 'Usuario',
                                hint: 'Ingresa tu usuario',
                                controller: _usernameController,
                                prefixIcon: Icons.person,
                                keyboardType: TextInputType.text,
                              ),
                              const SizedBox(height: 20),
                              CustomTextField(
                                label: 'Contrasena',
                                hint: 'Ingresa tu contrasena',
                                controller: _passwordController,
                                prefixIcon: Icons.lock,
                                suffixIcon: _obscurePassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                obscureText: _obscurePassword,
                                onSuffixIconPressed: () {
                                  setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  );
                                },
                              ),
                              if (_error != null) ...[
                                const SizedBox(height: 16),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    _error!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 20),
                              CustomButton(
                                label: 'Iniciar Sesion',
                                onPressed: _isSubmitting ? () {} : _handleLogin,
                                icon: Icons.arrow_forward,
                                isLoading: _isSubmitting,
                                backgroundColor: AppColors.primaryBlue,
                              ),
                            ],
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
