import 'package:flutter/material.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class NewReceiptScreen extends StatefulWidget {
  const NewReceiptScreen({super.key});

  @override
  State<NewReceiptScreen> createState() => _NewReceiptScreenState();
}

class _NewReceiptScreenState extends State<NewReceiptScreen> {
  late TextEditingController _receiptIDController;
  late TextEditingController _userSearchController;
  late TextEditingController _userNameController;
  late TextEditingController _departmentController;
  late TextEditingController _descriptionController;
  late TextEditingController _itemsController;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _receiptIDController = TextEditingController();
    _userSearchController = TextEditingController();
    _userNameController = TextEditingController();
    _departmentController = TextEditingController();
    _descriptionController = TextEditingController();
    _itemsController = TextEditingController();
  }

  @override
  void dispose() {
    _receiptIDController.dispose();
    _userSearchController.dispose();
    _userNameController.dispose();
    _departmentController.dispose();
    _descriptionController.dispose();
    _itemsController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (_receiptIDController.text.isEmpty ||
        _userNameController.text.isEmpty ||
        _descriptionController.text.isEmpty) {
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
            content: Text('Resguardo creado exitosamente'),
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
        title: const Text('Nuevo Resguardo'),
      ),
      body: AnimatedBackground(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Campo ID Resguardo
              CustomTextField(
                label: 'ID Resguardo',
                hint: 'RES-2024-001',
                controller: _receiptIDController,
                prefixIcon: Icons.receipt,
              ),
              const SizedBox(height: 16),

              // Búsqueda de usuario
              CustomTextField(
                label: 'Buscar Usuario',
                hint: 'Por ID o nombre...',
                controller: _userSearchController,
                prefixIcon: Icons.search,
              ),
              const SizedBox(height: 16),

              // Nombre del usuario
              CustomTextField(
                label: 'Nombre del Usuario',
                hint: 'Nombre completo',
                controller: _userNameController,
                prefixIcon: Icons.person,
              ),
              const SizedBox(height: 16),

              // Departamento
              CustomTextField(
                label: 'Departamento',
                hint: 'Selecciona el departamento',
                controller: _departmentController,
                prefixIcon: Icons.business,
              ),
              const SizedBox(height: 16),

              // Cantidad de items
              CustomTextField(
                label: 'Cantidad de Items',
                hint: '0',
                controller: _itemsController,
                prefixIcon: Icons.inventory_2,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),

              // Descripción
              CustomTextField(
                label: 'Descripción',
                hint: 'Detalles del resguardo...',
                controller: _descriptionController,
                prefixIcon: Icons.description,
                lines: 3,
              ),
              const SizedBox(height: 30),

              // Botón Guardar
              CustomButton(
                label: 'Guardar Resguardo',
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
