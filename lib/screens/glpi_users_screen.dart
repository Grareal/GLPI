import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../routes/app_routes.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_lookup_repository.dart';
import '../services/glpi_users_repository.dart';
import '../services/search_debouncer.dart';
import '../themes/app_colors.dart';
import '../themes/app_tokens.dart';
import '../widgets/index.dart';

class GlpiUsersScreen extends StatefulWidget {
  const GlpiUsersScreen({super.key});

  @override
  State<GlpiUsersScreen> createState() => _GlpiUsersScreenState();
}

class _GlpiUsersScreenState extends State<GlpiUsersScreen> {
  static const int _pageSize = 20;
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _searchDebouncer = SearchDebouncer();

  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  List<GlpiUserRecord> _users = const [];
  List<GlpiLookupValue> _titles = const [];
  bool _hasMore = true;
  int? _totalCount;
  int _requestGeneration = 0;

  bool get _canManage {
    final session = GlpiApiService.instance.session.value;
    return session?.canManageUsers == true || session?.isSuperAdmin == true;
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadData();
    _loadTitles();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchDebouncer.dispose();
    super.dispose();
  }

  Future<void> _loadTitles() async {
    try {
      final titles = await GlpiLookupRepository.instance.fetchUserTitles();
      if (mounted) setState(() => _titles = titles);
    } catch (_) {}
  }

  void _onScroll() {
    if (_scrollController.position.extentAfter < 320) {
      _loadMore();
    }
  }

  void _onSearchChanged(String _) {
    _requestGeneration++;
    _searchDebouncer.run(() {
      if (!mounted) return;
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
      _loadData();
    });
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    await _loadPage(reset: false);
  }

  Future<void> _loadData() => _loadPage(reset: true);

  Future<void> _loadPage({required bool reset}) async {
    final generation = reset ? ++_requestGeneration : _requestGeneration;
    final query = _searchController.text.trim();
    final offset = reset ? 0 : _users.length;
    setState(() {
      if (reset) {
        _loading = true;
      } else {
        _loadingMore = true;
      }
      _error = null;
    });

    try {
      final page = await GlpiUsersRepository.instance.fetchPage(
        query: query,
        offset: offset,
        limit: _pageSize,
      );
      if (!mounted ||
          generation != _requestGeneration ||
          query != _searchController.text.trim()) {
        return;
      }
      setState(() {
        if (reset) {
          _users = page.items;
        } else {
          final byId = <int, GlpiUserRecord>{
            for (final user in _users) user.id: user,
            for (final user in page.items) user.id: user,
          };
          _users = byId.values.toList(growable: false);
        }
        _hasMore = page.hasMore;
        _totalCount = page.totalCount;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _error = error.toString();
        _loading = false;
        _loadingMore = false;
      });
    }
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
                                    content: Text(
                                      appUserSafeError(error.toString()),
                                    ),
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
          'Se eliminara ${user.displayName} y sus datos de acceso.',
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
          content: Text(appUserSafeError(error.toString())),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = GlpiApiService.instance.session.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuarios'),
        actions: [
          IconButton(
            onPressed: _loadData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar usuarios',
          ),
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
          child: AppPageList(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            children: [
              AppHeroHeader(
                title: 'Usuarios del sistema',
                subtitle:
                    'Consulta usuarios y administra altas, ediciones o bajas segun tus permisos.',
                icon: Icons.groups_2_outlined,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  AppHeaderBadge(
                    icon: Icons.group_outlined,
                    label: _totalCount == null
                        ? '${_users.length} cargados'
                        : '${_users.length} de $_totalCount usuarios',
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
                onChanged: _onSearchChanged,
              ),
              const SizedBox(height: 16),
              if (_loading && _users.isEmpty)
                const AppSkeletonList()
              else if (_error != null && _users.isEmpty)
                _EmptyState(
                  icon: Icons.error_outline,
                  color: AppColors.error,
                  title: 'No fue posible cargar usuarios',
                  message: appUserSafeError(
                    _error,
                    fallback: 'Revisa la conexión e inténtalo nuevamente.',
                  ),
                )
              else if (_users.isEmpty)
                const _EmptyState(
                  icon: Icons.person_search_outlined,
                  color: AppColors.primaryBlue,
                  title: 'Sin coincidencias',
                  message: 'No encontramos usuarios con esa busqueda.',
                )
              else
                ..._users.map(
                  (user) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _UserCard(
                      user: user,
                      canManage: _canManage,
                      onOpen: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.userDetail, arguments: user),
                      onEdit: () => _openEditor(user),
                      onDelete: () => _deleteUser(user),
                    ),
                  ),
                ),
              if (_loading && _users.isNotEmpty)
                const LinearProgressIndicator(minHeight: 2),
              if (_loadingMore)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (_error != null && _users.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    appUserSafeError(
                      _error,
                      fallback: 'No se pudo actualizar. Inténtalo nuevamente.',
                    ),
                    style: const TextStyle(color: AppColors.error),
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
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final GlpiUserRecord user;
  final bool canManage;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onOpen,
      semanticLabel: '${user.displayName}, ${user.login}',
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
    return AppStatusChip(label: '$label: $value', compact: true);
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
        borderRadius: AppRadius.largeBorder,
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
                  : 'Tu perfil esta en modo consulta. Los cambios de usuarios estan reservados al perfil administrador.',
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
    return AppStateView(
      icon: icon,
      title: title,
      message: message,
      tone: color == AppColors.error
          ? AppStatusTone.error
          : AppStatusTone.neutral,
    );
  }
}
