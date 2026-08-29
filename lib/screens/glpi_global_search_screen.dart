import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../routes/app_routes.dart';
import '../services/asset_qr_service.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_inventory_repository.dart';
import '../services/glpi_offline_repository.dart';
import '../services/glpi_users_repository.dart';
import '../services/search_history_service.dart';
import '../services/search_debouncer.dart';
import '../widgets/qr_scanner_dialog.dart';
import '../widgets/app_components.dart';
import '../widgets/app_hero_header.dart';

enum GlobalSearchScope { all, users, assets }

class GlpiGlobalSearchScreen extends StatefulWidget {
  const GlpiGlobalSearchScreen({super.key});

  @override
  State<GlpiGlobalSearchScreen> createState() => _GlpiGlobalSearchScreenState();
}

class _GlpiGlobalSearchScreenState extends State<GlpiGlobalSearchScreen> {
  final _controller = TextEditingController();
  final _debouncer = SearchDebouncer();
  GlobalSearchScope _scope = GlobalSearchScope.all;
  String _assetType = '';
  String _assetStatus = '';
  String _assetLocation = '';
  String _userEntity = '';
  String _userLocation = '';
  List<InventoryAsset> _assets = const [];
  List<GlpiUserRecord> _users = const [];
  List<SavedSearch> _history = const [];
  List<String> _types = const [];
  bool _loading = false;
  String? _error;
  int _requestGeneration = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
    _loadLocalState();
  }

  Future<void> _loadLocalState() async {
    final values = await Future.wait([
      const SearchHistoryService().read(),
      GlpiInventoryRepository.instance.getDistinctTypes(),
    ]);
    if (!mounted) return;
    setState(() {
      _history = values[0] as List<SavedSearch>;
      _types = values[1] as List<String>;
    });
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onChanged() {
    _debouncer.run(_search);
  }

  Map<String, String> get _filters => {
    'scope': _scope.name,
    if (_assetType.isNotEmpty) 'assetType': _assetType,
    if (_assetStatus.isNotEmpty) 'assetStatus': _assetStatus,
    if (_assetLocation.isNotEmpty) 'assetLocation': _assetLocation,
    if (_userEntity.isNotEmpty) 'userEntity': _userEntity,
    if (_userLocation.isNotEmpty) 'userLocation': _userLocation,
  };

  Future<void> _search() async {
    final generation = ++_requestGeneration;
    final query = _controller.text.trim();
    if (query.isEmpty) {
      if (mounted) {
        setState(() {
          _assets = const [];
          _users = const [];
        });
      }
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final futures = <Future<Object>>[
        if (_scope != GlobalSearchScope.users)
          GlpiInventoryRepository.instance.queryAssets(
            query: query,
            itemType: _assetType.isEmpty ? null : _assetType,
            statusFilter: _assetStatus,
            locationFilter: _assetLocation,
            limit: 20,
          ),
        if (_scope != GlobalSearchScope.assets)
          GlpiUsersRepository.instance.searchUsers(query, limit: 50),
      ];
      final result = await Future.wait(futures);
      var index = 0;
      var assets = _scope == GlobalSearchScope.users
          ? <InventoryAsset>[]
          : result[index++] as List<InventoryAsset>;
      var users = _scope == GlobalSearchScope.assets
          ? <GlpiUserRecord>[]
          : result[index] as List<GlpiUserRecord>;
      assets = assets.take(20).toList();
      users = users
          .where((user) {
            return (_userEntity.isEmpty ||
                    user.entity.toLowerCase().contains(
                      _userEntity.toLowerCase(),
                    )) &&
                (_userLocation.isEmpty ||
                    user.location.toLowerCase().contains(
                      _userLocation.toLowerCase(),
                    ));
          })
          .take(20)
          .toList();
      await const SearchHistoryService().add(query, _filters);
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _assets = assets;
        _users = users;
        _loading = false;
      });
      await _loadLocalState();
    } catch (error) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _scan() async {
    final value = await showQrScannerDialog(
      context,
      title: 'Buscar activo por QR',
      subtitle: 'Los QR glpi:// se abren por itemtype e ID.',
    );
    if (value == null || !mounted) return;
    final reference = const AssetQrService().decode(value);
    InventoryAsset? asset;
    if (reference != null) {
      try {
        final raw = await GlpiApiService.instance.getItem(
          reference.itemType,
          reference.id,
        );
        asset = InventoryAsset.fromMap({
          ...raw,
          '_appItemType': reference.itemType,
        }, itemType: reference.itemType);
      } on Object {
        asset = null;
      }
    } else {
      final matches = await GlpiInventoryRepository.instance.queryAssets(
        query: value,
        limit: 20,
      );
      asset = matches.cast<InventoryAsset?>().firstWhere(
        (item) => item!.inventoryNumber == value || item.serial == value,
        orElse: () => null,
      );
    }
    if (!mounted) return;
    if (asset != null) {
      Navigator.of(context).pushNamed(AppRoutes.assetDetail, arguments: asset);
      return;
    }
    final manual = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Activo no encontrado'),
        content: const Text('¿Registrar manualmente para validar después?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Registrar manualmente'),
          ),
        ],
      ),
    );
    if (manual == true && mounted) {
      if (!GlpiOfflineRepository.instance.isOfflineMode.value) {
        await GlpiOfflineRepository.instance.toggleOfflineMode(true);
      }
      if (mounted) {
        Navigator.of(context).pushNamed(AppRoutes.newReceipt, arguments: value);
      }
    }
  }

  Future<void> _showFilters() async {
    final type = TextEditingController(text: _assetType);
    final status = TextEditingController(text: _assetStatus);
    final location = TextEditingController(text: _assetLocation);
    final entity = TextEditingController(text: _userEntity);
    final userLocation = TextEditingController(text: _userLocation);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _assetType,
              decoration: const InputDecoration(labelText: 'Tipo de activo'),
              items: ['', ..._types]
                  .map(
                    (value) => DropdownMenuItem(
                      value: value,
                      child: Text(value.isEmpty ? 'Todos' : value),
                    ),
                  )
                  .toList(),
              onChanged: (value) => type.text = value ?? '',
            ),
            TextField(
              controller: status,
              decoration: const InputDecoration(labelText: 'Estado del activo'),
            ),
            TextField(
              controller: location,
              decoration: const InputDecoration(
                labelText: 'Ubicación del activo',
              ),
            ),
            TextField(
              controller: entity,
              decoration: const InputDecoration(
                labelText: 'Entidad del usuario',
              ),
            ),
            TextField(
              controller: userLocation,
              decoration: const InputDecoration(
                labelText: 'Ubicación del usuario',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                setState(() {
                  _assetType = type.text;
                  _assetStatus = status.text;
                  _assetLocation = location.text;
                  _userEntity = entity.text;
                  _userLocation = userLocation.text;
                });
                Navigator.pop(context);
                _search();
              },
              child: const Text('Aplicar filtros'),
            ),
          ],
        ),
      ),
    );
    for (final item in [type, status, location, entity, userLocation]) {
      item.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Búsqueda global')),
      body: AppPageList(
        padding: const EdgeInsets.all(16),
        children: [
          const AppHeroHeader(
            title: 'Búsqueda global',
            subtitle: 'Encuentra usuarios y activos sin recorrer cada módulo.',
            icon: Icons.manage_search_outlined,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            decoration: InputDecoration(
              labelText: 'Buscar usuarios y activos',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: Wrap(
                children: [
                  IconButton(
                    onPressed: _showFilters,
                    icon: const Icon(Icons.tune),
                  ),
                  IconButton(
                    onPressed: _scan,
                    icon: const Icon(Icons.qr_code_scanner),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          SegmentedButton<GlobalSearchScope>(
            segments: const [
              ButtonSegment(value: GlobalSearchScope.all, label: Text('Todos')),
              ButtonSegment(
                value: GlobalSearchScope.users,
                label: Text('Usuarios'),
              ),
              ButtonSegment(
                value: GlobalSearchScope.assets,
                label: Text('Activos'),
              ),
            ],
            selected: {_scope},
            onSelectionChanged: (value) {
              setState(() => _scope = value.first);
              _search();
            },
          ),
          if (_controller.text.isEmpty && _history.isNotEmpty) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(
                  child: AppSectionHeader(
                    title: 'Búsquedas recientes',
                    icon: Icons.history_outlined,
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    await const SearchHistoryService().clear();
                    await _loadLocalState();
                  },
                  child: const Text('Borrar todas'),
                ),
              ],
            ),
            for (final item in _history)
              ListTile(
                leading: const Icon(Icons.history),
                title: Text(item.text),
                subtitle: Text(item.timestamp.toLocal().toString()),
                onTap: () {
                  _controller.text = item.text;
                  _search();
                },
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () async {
                    await const SearchHistoryService().remove(item);
                    await _loadLocalState();
                  },
                ),
              ),
          ],
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(28),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_error != null)
            ListTile(
              title: const Text('No se pudo buscar'),
              subtitle: Text(
                appUserSafeError(
                  _error,
                  fallback: 'Revisa la conexión e inténtalo nuevamente.',
                ),
              ),
              trailing: IconButton(
                onPressed: _search,
                icon: const Icon(Icons.refresh),
              ),
            ),
          if (_users.isNotEmpty) ...[
            const SizedBox(height: 18),
            const AppSectionHeader(
              title: 'Usuarios',
              icon: Icons.people_outline,
            ),
            for (final user in _users)
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(user.displayName),
                subtitle: Text('${user.entity} · ${user.location}'),
                onTap: () => Navigator.of(
                  context,
                ).pushNamed(AppRoutes.userDetail, arguments: user),
              ),
          ],
          if (_assets.isNotEmpty) ...[
            const SizedBox(height: 18),
            const AppSectionHeader(
              title: 'Activos',
              icon: Icons.inventory_2_outlined,
            ),
            for (final asset in _assets)
              ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text(asset.name),
                subtitle: Text(
                  '${asset.typeLabel} · ${asset.inventoryNumber} · ${asset.location}',
                ),
                onTap: () => Navigator.of(
                  context,
                ).pushNamed(AppRoutes.assetDetail, arguments: asset),
              ),
          ],
          if (!_loading &&
              _error == null &&
              _controller.text.isNotEmpty &&
              _users.isEmpty &&
              _assets.isEmpty)
            const AppStateView(
              icon: Icons.search_off_outlined,
              title: 'Sin coincidencias',
              message: 'No encontramos usuarios ni activos con esa búsqueda.',
            ),
        ],
      ),
    );
  }
}
