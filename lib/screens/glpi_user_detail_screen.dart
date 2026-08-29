import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../services/glpi_users_repository.dart';
import '../services/receipt_history_repository.dart';
import '../widgets/receipt_history_list.dart';
import '../widgets/app_components.dart';

class GlpiUserDetailScreen extends StatefulWidget {
  const GlpiUserDetailScreen({
    super.key,
    required this.user,
    this.historyLoader,
    this.detailLoader,
  });

  final GlpiUserRecord user;
  final ReceiptHistoryLoader? historyLoader;
  final Future<GlpiUserRecord> Function()? detailLoader;

  @override
  State<GlpiUserDetailScreen> createState() => _GlpiUserDetailScreenState();
}

class _GlpiUserDetailScreenState extends State<GlpiUserDetailScreen> {
  late GlpiUserRecord _user = widget.user;
  bool _refreshing = true;
  String? _refreshError;

  @override
  void initState() {
    super.initState();
    _refreshDetail();
  }

  Future<void> _refreshDetail() async {
    setState(() {
      _refreshing = true;
      _refreshError = null;
    });
    try {
      final user =
          await (widget.detailLoader?.call() ??
              GlpiUsersRepository.instance.fetchUserDetail(
                widget.user.id,
                fallback: _user,
              ));
      if (!mounted) return;
      setState(() => _user = user);
    } catch (error) {
      if (!mounted) return;
      setState(() => _refreshError = error.toString());
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    return Scaffold(
      appBar: AppBar(
        title: Text(user.displayName),
        actions: [
          IconButton(
            onPressed: _refreshing ? null : _refreshDetail,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar detalle',
          ),
        ],
      ),
      body: AppPageList(
        padding: const EdgeInsets.all(16),
        children: [
          if (_refreshing) const LinearProgressIndicator(minHeight: 2),
          if (_refreshError != null)
            MaterialBanner(
              content: const Text(
                'Se muestran datos guardados. No fue posible actualizar en este momento.',
              ),
              actions: [
                TextButton(
                  onPressed: _refreshDetail,
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionHeader(
                    title: 'Información general',
                    subtitle: 'Identidad, contacto, entidad y acceso',
                    icon: Icons.person_outline,
                  ),
                  const SizedBox(height: 16),
                  _DetailRow(label: 'Nombre', value: user.displayName),
                  _DetailRow(label: 'Login', value: user.login),
                  _DetailRow(label: 'Correo', value: user.email),
                  _DetailRow(label: 'Telefono', value: user.phone),
                  _DetailRow(label: 'Entidad', value: user.entity),
                  _DetailRow(label: 'Ubicacion', value: user.location),
                  _DetailRow(label: 'Perfil', value: user.profileName),
                  _DetailRow(
                    label: 'Estado',
                    value: user.isActive ? 'Activo' : 'Inactivo',
                  ),
                  _DetailRow(label: 'Colaborador', value: user.employeeNumber),
                  _DetailRow(label: 'Puesto', value: user.title),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text('Resguardos', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          ReceiptHistoryList(
            loader:
                widget.historyLoader ??
                (page) => ReceiptHistoryRepository.instance.forUser(
                  userId: user.id,
                  page: page,
                ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return AppDetailRow(label: label, value: value);
  }
}
