import 'package:flutter/material.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class NewUserScreen extends StatefulWidget {
  const NewUserScreen({super.key});

  @override
  State<NewUserScreen> createState() => _NewUserScreenState();
}

class _NewUserScreenState extends State<NewUserScreen> {
  late TextEditingController _idController;
  late TextEditingController _nameController;
  late TextEditingController _collaboratorController;
  late TextEditingController _departmentController;
  late TextEditingController _positionController;
  late TextEditingController _socialReasonController;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _idController = TextEditingController();
    _nameController = TextEditingController();
    _collaboratorController = TextEditingController();
    _departmentController = TextEditingController();
    _positionController = TextEditingController();
    _socialReasonController = TextEditingController();
  }

  @override
  void dispose() {
    _idController.dispose();
    _nameController.dispose();
    _collaboratorController.dispose();
    _departmentController.dispose();
    _positionController.dispose();
    _socialReasonController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (_nameController.text.isEmpty ||
        _idController.text.isEmpty ||
        _departmentController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor completa los campos requeridos'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Usuario creado exitosamente'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuevo Usuario'),
      ),
      body: AnimatedBackground(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Título
              Text(
                'Nuevo usuario',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 24),

              // Campo ID de usuario
              CustomTextField(
                label: 'ID Usuario',
                hint: 'EQ-001-201',
                controller: _idController,
                prefixIcon: Icons.badge,
              ),
              const SizedBox(height: 16),

              // Campo Nombre Completo
              CustomTextField(
                label: 'Nombre completo',
                hint: 'Ingresa el nombre completo',
                controller: _nameController,
                prefixIcon: Icons.person,
              ),
              const SizedBox(height: 16),

              // Campo No. Colaborador
              CustomTextField(
                label: 'No. Colaborador',
                hint: 'Número de colaborador',
                controller: _collaboratorController,
                prefixIcon: Icons.badge_outlined,
              ),
              const SizedBox(height: 16),

              // Campo Departamento
              CustomTextField(
                label: 'Departamento',
                hint: 'Selecciona el departamento',
                controller: _departmentController,
                prefixIcon: Icons.business,
              ),
              const SizedBox(height: 16),

              // Campo Puesto
              CustomTextField(
                label: 'Puesto',
                hint: 'Ingresa el puesto',
                controller: _positionController,
                prefixIcon: Icons.work,
              ),
              const SizedBox(height: 16),

              // Campo Razón Social
              CustomTextField(
                label: 'Razón social',
                hint: 'Ingresa la razón social',
                controller: _socialReasonController,
                prefixIcon: Icons.domain,
              ),
              const SizedBox(height: 30),

              // Botón Guardar
              CustomButton(
                label: 'Guardar',
                onPressed: _handleSubmit,
                isLoading: _isLoading,
                icon: Icons.save,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
