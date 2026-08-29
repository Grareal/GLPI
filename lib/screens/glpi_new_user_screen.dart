import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_lookup_repository.dart';
import '../services/glpi_users_repository.dart';
import '../themes/app_colors.dart';
import '../themes/app_tokens.dart';
import '../widgets/index.dart';

class GlpiNewUserScreen extends StatefulWidget {
  const GlpiNewUserScreen({super.key});

  @override
  State<GlpiNewUserScreen> createState() => _GlpiNewUserScreenState();
}

class _GlpiNewUserScreenState extends State<GlpiNewUserScreen> {
  final _loginController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _employeeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _commentController = TextEditingController();

  bool _loadingLookups = true;
  bool _submitting = false;
  bool _hidePassword = true;
  List<GlpiLookupValue> _titles = const [];
  int? _selectedTitleId;

  bool get _canManage {
    final session = GlpiApiService.instance.session.value;
    return session?.canManageUsers == true || session?.isSuperAdmin == true;
  }

  @override
  void initState() {
    super.initState();
    _loadLookups();
  }

  @override
  void dispose() {
    _loginController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _employeeController.dispose();
    _passwordController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadLookups() async {
    try {
      _titles = await GlpiLookupRepository.instance.fetchUserTitles();
    } catch (_) {
      _titles = const [];
    }

    if (!mounted) return;
    setState(() => _loadingLookups = false);
  }

  Future<void> _submit() async {
    if (!_canManage) return;

    if (_loginController.text.trim().isEmpty ||
        _passwordController.text.trim().isEmpty ||
        _firstNameController.text.trim().isEmpty ||
        _lastNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Login, contrasena, nombre y apellido son obligatorios.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await GlpiUsersRepository.instance.createUser(
        login: _loginController.text,
        firstName: _firstNameController.text,
        lastName: _lastNameController.text,
        email: _emailController.text,
        phone: _phoneController.text,
        password: _passwordController.text,
        comment: _commentController.text,
        employeeNumber: _employeeController.text,
        userTitleId: _selectedTitleId,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Usuario agregado correctamente.'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop(true);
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
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo usuario')),
      body: AnimatedBackground(
        child: AppPageList(
          padding: const EdgeInsets.all(16),
          children: [
            const AppHeroHeader(
              title: 'Alta de usuario para resguardos',
              subtitle:
                  'Crea usuarios para que despues puedan recibir activos y resguardos.',
              icon: Icons.person_add_alt_1_outlined,
            ),
            const SizedBox(height: 16),
            if (!_canManage)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.10),
                  borderRadius: AppRadius.largeBorder,
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lock_outline, color: AppColors.warning),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Solo un usuario con permisos de administracion puede dar de alta nuevos usuarios.',
                        style: TextStyle(
                          color: AppColors.warning,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: AppRadius.largeBorder,
                ),
                child: Column(
                  children: [
                    CustomTextField(
                      label: 'Login',
                      hint: 'usuario.glpi',
                      controller: _loginController,
                      prefixIcon: Icons.badge_outlined,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: 'Nombre',
                      hint: 'Nombre',
                      controller: _firstNameController,
                      prefixIcon: Icons.person_outline,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: 'Apellido',
                      hint: 'Apellido',
                      controller: _lastNameController,
                      prefixIcon: Icons.person_outline,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: 'Correo',
                      hint: 'correo@empresa.com',
                      controller: _emailController,
                      prefixIcon: Icons.email_outlined,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: 'Telefono',
                      hint: '5551234567',
                      controller: _phoneController,
                      prefixIcon: Icons.phone_outlined,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: 'Numero de empleado',
                      hint: 'Registro interno',
                      controller: _employeeController,
                      prefixIcon: Icons.pin_outlined,
                    ),
                    const SizedBox(height: 16),
                    if (_loadingLookups)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: LinearProgressIndicator(),
                      )
                    else
                      DropdownButtonFormField<int>(
                        initialValue: _selectedTitleId,
                        decoration: const InputDecoration(
                          labelText: 'Puesto',
                          prefixIcon: Icon(Icons.work_outline),
                        ),
                        items: _titles
                            .map(
                              (title) => DropdownMenuItem<int>(
                                value: title.id,
                                child: Text(title.name),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          setState(() => _selectedTitleId = value);
                        },
                      ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: 'Contrasena inicial',
                      hint: 'Contrasena temporal del usuario',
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
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: 'Comentario',
                      hint: 'Notas para administracion interna',
                      controller: _commentController,
                      prefixIcon: Icons.sticky_note_2_outlined,
                      lines: 4,
                    ),
                    const SizedBox(height: 22),
                    CustomButton(
                      label: 'Crear usuario',
                      onPressed: _submitting ? () {} : _submit,
                      isLoading: _submitting,
                      icon: Icons.save_outlined,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
