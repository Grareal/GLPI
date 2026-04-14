import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_lookup_repository.dart';
import '../services/glpi_users_repository.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class GlpiUsersScreen extends StatefulWidget {
  const GlpiUsersScreen({super.key});

  @override
  State<GlpiUsersScreen> createState() => _GlpiUsersScreenState();
}

class _GlpiUsersScreenState extends State<GlpiUsersScreen> {
  final _searchController = TextEditingController();

  bool _loading = true;
  String? _error;
  List<GlpiUserRecord> _users = const [];
  List<GlpiLookupValue> _titles = const [];

  bool get _canManage {
    final session = GlpiApiService.instance.session.value;
    return session?.canManageUsers == true || session?.isSuperAdmin == true;
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        GlpiUsersRepository.instance.fetchUsers(),
        GlpiLookupRepository.instance.fetchUserTitles(),
      ]);
      if (!mounted) return;
      setState(() {
        _users = results[0] as List<GlpiUserRecord>;
        _titles = results[1] as List<GlpiLookupValue>;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  List<GlpiUserRecord> get _filteredUsers {
    final query = _searchController.text.toLowerCase().trim();
    if (query.isEmpty) return _users;
    return _users.where((user) {
      return user.displayName.toLowerCase().contains(query) ||
          user.login.toLowerCase().contains(query) ||
          user.email.toLowerCase().contains(query) ||
          user.phone.toLowerCase().contains(query) ||
          user.profileName.toLowerCase().contains(query) ||
          user.employeeNumber.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _openEditor(GlpiUserRecord user) async {
    if (!_canManage) return;

    final loginController = TextEditingController(text: user.login);
    final firstNameController = TextEditingController(text: user.firstName);
    final lastNameController = TextEditingController(text: user.lastName);
    final emailController = TextEditingController(text: user.email);
    final phoneController = TextEditingController(text: user.phone);
    final employeeController = TextEditingController(text: user.employeeNumber);
    final commentController = TextEditingController(text: user.comment);
    int? selectedTitleId = _titles
        .cast<GlpiLookupValue?>()
        .firstWhere((title) => title?.name == user.title, orElse: () => null)
        ?.id;

    final didSave = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        var saving = false;
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Editar usuario',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: saving
                              ? null
                              : () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    CustomTextField(
                      label: 'Login',
                      hint: 'usuario.glpi',
                      controller: loginController,
                      prefixIcon: Icons.badge_outlined,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Nombre',
                      hint: 'Nombre',
                      controller: firstNameController,
                      prefixIcon: Icons.person_outline,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Apellido',
                      hint: 'Apellido',
                      controller: lastNameController,
                      prefixIcon: Icons.person_outline,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Correo',
                      hint: 'correo@empresa.com',
                      controller: emailController,
                      prefixIcon: Icons.email_outlined,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Telefono',
                      hint: '5551234567',
                      controller: phoneController,
                      prefixIcon: Icons.phone_outlined,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Numero de empleado',
                      hint: 'Registro interno',
                      controller: employeeController,
                      prefixIcon: Icons.pin_outlined,
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<int>(
                      initialValue: selectedTitleId,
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
                        setSheetState(() => selectedTitleId = value);
                      },
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Comentario',
                      hint: 'Notas administrativas',
                      controller: commentController,
                      prefixIcon: Icons.sticky_note_2_outlined,
                      lines: 3,
                    ),
                    const SizedBox(height: 20),
                    CustomButton(
                      label: 'Guardar cambios',
                      onPressed: saving
                          ? () {}
                          : () async {
                              setSheetState(() => saving = true);
                              try {
                                await GlpiUsersRepository.instance.updateUser(
                                  id: user.id,
                                  login: loginController.text,
                                  firstName: firstNameController.text,
                                  lastName: lastNameController.text,
                                  email: emailController.text,
                                  phone: phoneController.text,
                                  comment: commentController.text,
                                  employeeNumber: employeeController.text,
                                  userTitleId: selectedTitleId,
                                );
                                if (!context.mounted) return;
                                Navigator.pop(context, true);
                              } catch (error) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(error.toString()),
                                    backgroundColor: AppColors.error,
                                  ),
                                );
                                setSheetState(() => saving = false);
                              }
                            },
                      isLoading: saving,
                      icon: Icons.save_outlined,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (didSave == true) {
      await _loadData();
    }
  }

  Future<void> _deleteUser(GlpiUserRecord user) async {
    if (!_canManage) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar usuario'),
        content: Text(
          'Se eliminara ${user.displayName} y sus datos de acceso en GLPI.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Eliminar',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await GlpiUsersRepository.instance.deleteUser(user.id);
      if (!mounted) return;
      await _loadData();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Usuario eliminado correctamente.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = GlpiApiService.instance.session.value;
    final filtered = _filteredUsers;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuarios'),
        actions: [
          IconButton(onPressed: _loadData, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: _canManage
          ? FloatingActionButton.extended(
              onPressed: () async {
                final created = await Navigator.of(
                  context,
                ).pushNamed('/new_user');
                if (created == true) {
                  await _loadData();
                }
              },
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Nuevo'),
            )
          : null,
      body: AnimatedBackground(
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AppHeroHeader(
                title: 'Usuarios del sistema',
                subtitle:
                    'Consulta usuarios GLPI y administra altas, ediciones o bajas solo con rol super admin.',
                icon: Icons.groups_2_outlined,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  AppHeaderBadge(
                    icon: Icons.group_outlined,
                    label: '${_users.length} usuarios',
                  ),
                  AppHeaderBadge(
                    icon: Icons.verified_user_outlined,
                    label: session?.roleLabel ?? 'Sin sesion',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _RoleBanner(canManage: _canManage),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Buscar usuario',
                hint: 'Nombre, login, rol, correo o numero de empleado',
                controller: _searchController,
                prefixIcon: Icons.search,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_error != null)
                _EmptyState(
                  icon: Icons.error_outline,
                  color: AppColors.error,
                  title: 'No fue posible cargar usuarios',
                  message: _error!,
                )
              else if (filtered.isEmpty)
                const _EmptyState(
                  icon: Icons.person_search_outlined,
                  color: AppColors.primaryBlue,
                  title: 'Sin coincidencias',
                  message: 'No encontramos usuarios con esa busqueda.',
                )
              else
                ...filtered.map(
                  (user) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _UserCard(
                      user: user,
                      canManage: _canManage,
                      onEdit: () => _openEditor(user),
                      onDelete: () => _deleteUser(user),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.user,
    required this.canManage,
    required this.onEdit,
    required this.onDelete,
  });

  final GlpiUserRecord user;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.displayName,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.login,
                      style: TextStyle(
                        color: Theme.of(context).textTheme.bodySmall?.color,
                      ),
                    ),
                  ],
                ),
              ),
              if (canManage)
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'delete') onDelete();
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('Editar')),
                    PopupMenuItem(value: 'delete', child: Text('Eliminar')),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoBadge(
                label: 'Rol',
                value: user.profileName.isEmpty ? 'N/D' : user.profileName,
              ),
              _InfoBadge(
                label: 'Puesto',
                value: user.title.isEmpty ? 'N/D' : user.title,
              ),
              _InfoBadge(
                label: 'Empleado',
                value: user.employeeNumber.isEmpty
                    ? 'N/D'
                    : user.employeeNumber,
              ),
              _InfoBadge(label: 'Entidad', value: user.entity),
              _InfoBadge(
                label: 'Estado',
                value: user.isActive ? 'Activo' : 'Inactivo',
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (user.email.isNotEmpty) Text('Correo: ${user.email}'),
          if (user.phone.isNotEmpty) Text('Telefono: ${user.phone}'),
          if (user.comment.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(user.comment),
          ],
        ],
      ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  const _InfoBadge({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text('$label: $value'),
    );
  }
}

class _RoleBanner extends StatelessWidget {
  const _RoleBanner({required this.canManage});

  final bool canManage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: (canManage ? AppColors.success : AppColors.warning).withValues(
          alpha: 0.10,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            canManage
                ? Icons.admin_panel_settings_outlined
                : Icons.visibility_outlined,
            color: canManage ? AppColors.success : AppColors.warning,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              canManage
                  ? 'Tu perfil puede editar, eliminar y dar de alta usuarios nuevos.'
                  : 'Tu perfil esta en modo consulta. Los cambios de usuarios estan reservados a super admin.',
              style: TextStyle(
                color: canManage ? AppColors.success : AppColors.warning,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 40),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
