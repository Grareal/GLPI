import 'dart:async';

import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../routes/app_routes.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_inventory_repository.dart';
import '../services/glpi_lookup_repository.dart';
import '../themes/app_colors.dart';
import '../themes/app_tokens.dart';
import '../widgets/index.dart';

const int _pageSize = 50;

class GlpiInventoryScreen extends StatefulWidget {
  const GlpiInventoryScreen({super.key});

  @override
  State<GlpiInventoryScreen> createState() => _GlpiInventoryScreenState();
}

class _GlpiInventoryScreenState extends State<GlpiInventoryScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  String _selectedCategory = 'Todos';
  int _selectedLocationId = 0;
  int _selectedStateId = 0;
  List<InventoryAsset> _assets = const [];
  List<String> _availableTypes = [];
  Timer? _searchDebounce;
  List<GlpiLookupValue> _manufacturers = const [];
  List<GlpiLookupValue> _models = const [];
  List<GlpiLookupValue> _locations = const [];
  List<GlpiLookupValue> _states = const [];
  Map<String, String> _catalogErrors = const {};
  int _currentOffset = 0;
  int _currentPage = 1;
  bool _hasMore = true;
  String _currentQuery = '';

  bool get _canManage {
    final session = GlpiApiService.instance.session.value;
    return session?.canManageAssets == true || session?.isSuperAdmin == true;
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadInitialData();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_loadingMore &&
        _hasMore &&
        !_loading) {
      _loadMore();
    }
  }

  String get _currentItemType =>
      _selectedCategory == 'Todos' ? '' : _selectedCategory;

  String _lookupName(List<GlpiLookupValue> values, int id) {
    if (id == 0) return '';
    for (final value in values) {
      if (value.id == id) return value.name;
    }
    return '';
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _loading = true;
      _assets = const [];
      _error = null;
    });

    try {
      unawaited(_loadCatalogData());
      final repository = GlpiInventoryRepository.instance;
      final availableTypes = await repository.getDistinctTypes();
      final cached = await repository.queryAssets(limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _availableTypes = availableTypes;
        _assets = cached;
        _currentOffset = cached.length;
        _loading = cached.isEmpty;
      });
      await _search(pageSize: _pageSize);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadCatalogData() async {
    final catalogErrors = <String, String>{};

    Future<List<GlpiLookupValue>> loadCatalog(
      String itemType,
      Future<List<GlpiLookupValue>> Function() loader,
    ) async {
      try {
        return await loader();
      } catch (error) {
        catalogErrors[itemType] = error.toString();
        return const <GlpiLookupValue>[];
      }
    }

    final results = await Future.wait([
      loadCatalog(
        'Manufacturer',
        GlpiLookupRepository.instance.fetchManufacturers,
      ),
      loadCatalog(
        'ComputerModel',
        GlpiLookupRepository.instance.fetchComputerModels,
      ),
      loadCatalog('Location', GlpiLookupRepository.instance.fetchLocations),
      loadCatalog('State', GlpiLookupRepository.instance.fetchStates),
    ]);

    if (!mounted) return;
    setState(() {
      _manufacturers = results[0];
      _models = results[1];
      _locations = results[2];
      _states = results[3];
      _catalogErrors = catalogErrors;
    });
  }

  Future<void> _search({int pageSize = _pageSize}) async {
    _currentOffset = 0;
    _currentPage = 1;
    _hasMore = true;
    try {
      final result = await GlpiInventoryRepository.instance.fetchAssetsPage(
        page: 1,
        pageSize: pageSize,
        query: _currentQuery,
        itemType: _currentItemType.isEmpty ? null : _currentItemType,
        stateId: _selectedStateId,
        locationId: _selectedLocationId,
      );
      if (!mounted) return;
      setState(() {
        _assets = result.items;
        _availableTypes = result.types.isEmpty ? _availableTypes : result.types;
        _currentOffset = result.items.length;
        _currentPage = result.page;
        _hasMore = result.hasMore;
        _loading = false;
        _loadingMore = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        if (_assets.isEmpty) _error = error.toString();
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);

    try {
      final result = await GlpiInventoryRepository.instance.fetchAssetsPage(
        page: _currentPage + 1,
        pageSize: _pageSize,
        query: _currentQuery,
        itemType: _currentItemType.isEmpty ? null : _currentItemType,
        stateId: _selectedStateId,
        locationId: _selectedLocationId,
      );
      if (!mounted) return;
      setState(() {
        _assets = [..._assets, ...result.items];
        _currentOffset = _assets.length;
        _currentPage = result.page;
        _hasMore = result.hasMore;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () async {
      final query = value.trim().toLowerCase();
      if (_currentQuery != query) {
        _currentQuery = query;
        await _search();
      }
    });
  }

  void _onCategoryChanged(String category) async {
    setState(() {
      _selectedCategory = category;
      _loading = true;
    });
    await _search();
  }

  void _showAssetDetails(InventoryAsset asset) {
    Navigator.of(context).pushNamed(AppRoutes.assetDetail, arguments: asset);
  }

  Future<void> _openEditor({InventoryAsset? asset}) async {
    if (!_canManage || (asset != null && !asset.supportsCrud)) return;

    final nameController = TextEditingController(text: asset?.name ?? '');
    final serialController = TextEditingController(text: asset?.serial ?? '');
    final inventoryController = TextEditingController(
      text: asset?.inventoryNumber ?? '',
    );
    final commentController = TextEditingController(text: asset?.comment ?? '');
    int? selectedManufacturerId = asset?.manufacturerId == 0
        ? null
        : asset?.manufacturerId;
    int? selectedModelId = asset?.modelId == 0 ? null : asset?.modelId;
    int? selectedLocationId = asset?.locationId == 0 ? null : asset?.locationId;
    int? selectedStateId = asset?.statusId == 0 ? null : asset?.statusId;
    var manufacturers = List<GlpiLookupValue>.of(_manufacturers);
    var models = List<GlpiLookupValue>.of(_models);
    var locations = List<GlpiLookupValue>.of(_locations);
    var states = List<GlpiLookupValue>.of(_states);
    final catalogErrors = Map<String, String>.of(_catalogErrors);

    List<GlpiLookupValue> withCreated(
      List<GlpiLookupValue> current,
      GlpiLookupValue created,
    ) {
      final updated = <GlpiLookupValue>[
        ...current.where((value) => value.id != created.id),
        created,
      ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return updated;
    }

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
                        Expanded(
                          child: Text(
                            asset == null ? 'Nuevo activo' : 'Editar activo',
                            style: const TextStyle(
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
                      label: 'Nombre del activo',
                      hint: 'Laptop, monitor, terminal o impresora',
                      controller: nameController,
                      prefixIcon: Icons.devices_other_outlined,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Numero de serie',
                      hint: 'Serie del fabricante',
                      controller: serialController,
                      prefixIcon: Icons.qr_code_2_outlined,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Codigo / No. de inventario',
                      hint: 'Codigo interno del activo',
                      controller: inventoryController,
                      prefixIcon: Icons.numbers_outlined,
                    ),
                    const SizedBox(height: 14),
                    AppLookupField(
                      label: 'Marca / fabricante',
                      itemLabel: 'fabricante',
                      icon: Icons.business_outlined,
                      values: manufacturers,
                      selectedId: selectedManufacturerId,
                      catalogError: catalogErrors['Manufacturer'],
                      onSelected: (value) => setSheetState(
                        () => selectedManufacturerId = value?.id,
                      ),
                      onCreate: (name) async {
                        final created = await GlpiLookupRepository.instance
                            .createLookupValue(
                              itemType: 'Manufacturer',
                              name: name,
                            );
                        setSheetState(() {
                          manufacturers = withCreated(manufacturers, created);
                          catalogErrors.remove('Manufacturer');
                        });
                        return created;
                      },
                    ),
                    const SizedBox(height: 14),
                    AppLookupField(
                      label: 'Modelo',
                      itemLabel: 'modelo',
                      icon: Icons.memory_outlined,
                      values: models,
                      selectedId: selectedModelId,
                      catalogError: catalogErrors['ComputerModel'],
                      onSelected: (value) =>
                          setSheetState(() => selectedModelId = value?.id),
                      onCreate: (name) async {
                        final created = await GlpiLookupRepository.instance
                            .createLookupValue(
                              itemType: 'ComputerModel',
                              name: name,
                              extraInput: <String, dynamic>{
                                'manufacturers_id': ?selectedManufacturerId,
                              },
                            );
                        setSheetState(() {
                          models = withCreated(models, created);
                          catalogErrors.remove('ComputerModel');
                        });
                        return created;
                      },
                    ),
                    const SizedBox(height: 14),
                    AppLookupField(
                      label: 'Ubicación',
                      itemLabel: 'ubicación',
                      icon: Icons.location_on_outlined,
                      values: locations,
                      selectedId: selectedLocationId,
                      catalogError: catalogErrors['Location'],
                      onSelected: (value) =>
                          setSheetState(() => selectedLocationId = value?.id),
                      onCreate: (name) async {
                        final entityId = GlpiApiService
                            .instance
                            .session
                            .value
                            ?.activeEntityId;
                        final created = await GlpiLookupRepository.instance
                            .createLookupValue(
                              itemType: 'Location',
                              name: name,
                              extraInput: <String, dynamic>{
                                'entities_id': entityId ?? 0,
                                'is_recursive': 0,
                              },
                            );
                        setSheetState(() {
                          locations = withCreated(locations, created);
                          catalogErrors.remove('Location');
                        });
                        return created;
                      },
                    ),
                    const SizedBox(height: 14),
                    AppLookupField(
                      label: 'Estado del activo',
                      itemLabel: 'estado',
                      icon: Icons.flag_outlined,
                      values: states,
                      selectedId: selectedStateId,
                      catalogError: catalogErrors['State'],
                      onSelected: (value) =>
                          setSheetState(() => selectedStateId = value?.id),
                      onCreate: (name) async {
                        final created = await GlpiLookupRepository.instance
                            .createLookupValue(itemType: 'State', name: name);
                        setSheetState(() {
                          states = withCreated(states, created);
                          catalogErrors.remove('State');
                        });
                        return created;
                      },
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      label: 'Comentario',
                      hint: 'Observaciones del activo',
                      controller: commentController,
                      prefixIcon: Icons.sticky_note_2_outlined,
                      lines: 4,
                    ),
                    const SizedBox(height: 20),
                    CustomButton(
                      label: asset == null ? 'Crear activo' : 'Guardar cambios',
                      onPressed: saving
                          ? () {}
                          : () async {
                              if (nameController.text.trim().isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'El nombre del activo es obligatorio.',
                                    ),
                                    backgroundColor: AppColors.error,
                                  ),
                                );
                                return;
                              }

                              setSheetState(() => saving = true);
                              try {
                                if (asset == null) {
                                  await GlpiInventoryRepository.instance
                                      .createAsset(
                                        name: nameController.text,
                                        serial: serialController.text,
                                        inventoryNumber:
                                            inventoryController.text,
                                        comment: commentController.text,
                                        manufacturerId: selectedManufacturerId,
                                        manufacturerName: _lookupName(
                                          manufacturers,
                                          selectedManufacturerId ?? 0,
                                        ),
                                        modelId: selectedModelId,
                                        modelName: _lookupName(
                                          models,
                                          selectedModelId ?? 0,
                                        ),
                                        locationId: selectedLocationId,
                                        locationName: _lookupName(
                                          locations,
                                          selectedLocationId ?? 0,
                                        ),
                                        statusId: selectedStateId,
                                        statusName: _lookupName(
                                          states,
                                          selectedStateId ?? 0,
                                        ),
                                      );
                                } else {
                                  await GlpiInventoryRepository.instance
                                      .updateAsset(
                                        asset.id,
                                        name: nameController.text,
                                        serial: serialController.text,
                                        inventoryNumber:
                                            inventoryController.text,
                                        comment: commentController.text,
                                        manufacturerId: selectedManufacturerId,
                                        modelId: selectedModelId,
                                        locationId: selectedLocationId,
                                        statusId: selectedStateId,
                                      );
                                }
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

    if (mounted) {
      setState(() {
        _manufacturers = manufacturers;
        _models = models;
        _locations = locations;
        _states = states;
        _catalogErrors = catalogErrors;
      });
    }

    if (didSave == true) {
      await _search();
    }
  }

  Future<void> _deleteAsset(InventoryAsset asset) async {
    if (!_canManage || !asset.supportsCrud) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar activo'),
        content: Text('Se eliminara ${asset.name} del inventario.'),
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
      await GlpiInventoryRepository.instance.deleteAsset(asset.id);
      if (!mounted) return;
      await _search();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Activo eliminado correctamente.'),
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

  String _assetTypeLabel(String itemType) {
    switch (itemType) {
      case 'Computer':
        return 'Computadora';
      case 'Monitor':
        return 'Monitor';
      case 'Printer':
        return 'Impresora';
      case 'NetworkEquipment':
        return 'Red';
      case 'Peripheral':
        return 'Periferico';
      case 'Phone':
        return 'Telefono';
      case 'Software':
        return 'Programa';
      case 'SoftwareLicense':
        return 'Licencia';
      case 'Rack':
        return 'Bastidor';
      case 'PDU':
        return 'PDU';
      case 'Enclosure':
        return 'Recinto';
      case 'Datacenter':
        return 'Datacenter';
      case 'PassiveDCEquipment':
        return 'Equipo pasivo';
      case 'Cable':
        return 'Cable';
      case 'Consumable':
        return 'Consumible';
      case 'Cartridge':
        return 'Cartucho';
      default:
        return itemType;
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = GlpiApiService.instance.session.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventario'),
        actions: [
          IconButton(
            onPressed: () async {
              setState(() => _loading = true);
              await _search();
            },
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar inventario',
          ),
        ],
      ),
      floatingActionButton: _canManage
          ? FloatingActionButton.extended(
              onPressed: () => _openEditor(),
              icon: const Icon(Icons.add),
              label: const Text('Activo'),
            )
          : null,
      body: AnimatedBackground(
        child: RefreshIndicator(
          onRefresh: () async {
            setState(() => _loading = true);
            await _search();
          },
          child: AppPageList(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            children: [
              const AppHeroHeader(
                title: 'Inventario de activos',
                subtitle:
                    'Consulta todos los equipos y administra sus datos principales.',
                icon: Icons.inventory_2_outlined,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ValueListenableBuilder<int>(
                    valueListenable:
                        GlpiInventoryRepository.instance.totalAssets,
                    builder: (context, count, _) {
                      return AppHeaderBadge(
                        icon: Icons.inventory_2_outlined,
                        label: count == 0 ? '0 activos' : '$count activos',
                      );
                    },
                  ),
                  AppHeaderBadge(
                    icon: Icons.domain_outlined,
                    label: session?.activeEntityName ?? 'Sin entidad',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _InventoryNotice(canManage: _canManage),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: ['Todos', ..._availableTypes]
                      .map(
                        (category) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(_assetTypeLabel(category)),
                            selected: _selectedCategory == category,
                            onSelected: (selected) {
                              if (selected) {
                                _onCategoryChanged(category);
                              }
                            },
                            selectedColor: AppColors.primaryBlue.withValues(
                              alpha: 0.2,
                            ),
                            labelStyle: TextStyle(
                              color: _selectedCategory == category
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).colorScheme.onSurface,
                              fontWeight: _selectedCategory == category
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.surface,
                            side: BorderSide(
                              color: _selectedCategory == category
                                  ? AppColors.primaryBlue.withValues(alpha: 0.5)
                                  : Theme.of(context).colorScheme.outline,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Buscar en $_selectedCategory',
                hint: 'Nombre, serie, inventario, marca, modelo o usuario',
                controller: _searchController,
                prefixIcon: Icons.search,
                onChanged: _onSearchChanged,
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final fields = <Widget>[
                    DropdownButtonFormField<int>(
                      initialValue: _selectedStateId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Estado',
                        prefixIcon: Icon(Icons.flag_outlined),
                      ),
                      items: <DropdownMenuItem<int>>[
                        const DropdownMenuItem(value: 0, child: Text('Todos')),
                        ..._states.map(
                          (value) => DropdownMenuItem(
                            value: value.id,
                            child: Text(value.name),
                          ),
                        ),
                      ],
                      onChanged: (value) async {
                        setState(() {
                          _selectedStateId = value ?? 0;
                          _loading = true;
                        });
                        await _search();
                      },
                    ),
                    DropdownButtonFormField<int>(
                      initialValue: _selectedLocationId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Ubicacion',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                      items: <DropdownMenuItem<int>>[
                        const DropdownMenuItem(value: 0, child: Text('Todas')),
                        ..._locations.map(
                          (value) => DropdownMenuItem(
                            value: value.id,
                            child: Text(value.name),
                          ),
                        ),
                      ],
                      onChanged: (value) async {
                        setState(() {
                          _selectedLocationId = value ?? 0;
                          _loading = true;
                        });
                        await _search();
                      },
                    ),
                  ];
                  if (constraints.maxWidth < 620) {
                    return Column(
                      children: [
                        fields.first,
                        const SizedBox(height: 12),
                        fields.last,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: fields.first),
                      const SizedBox(width: 12),
                      Expanded(child: fields.last),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              if (_loading)
                const AppSkeletonList()
              else if (_error != null)
                _InventoryEmptyState(
                  icon: Icons.error_outline,
                  color: AppColors.error,
                  title: 'No fue posible cargar el inventario',
                  message: appUserSafeError(
                    _error,
                    fallback: 'Revisa la conexión e inténtalo nuevamente.',
                  ),
                )
              else if (_assets.isEmpty)
                const _InventoryEmptyState(
                  icon: Icons.search_off_outlined,
                  color: AppColors.primaryBlue,
                  title: 'Sin resultados',
                  message: 'No encontramos activos con esa busqueda.',
                )
              else
                ..._assets.map(
                  (asset) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _AssetCard(
                      asset: asset,
                      canManage: _canManage && asset.supportsCrud,
                      onEdit: () => _openEditor(asset: asset),
                      onDelete: () => _deleteAsset(asset),
                      onShowDetails: () => _showAssetDetails(asset),
                    ),
                  ),
                ),
              if (_loadingMore)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                ),
              if (!_hasMore && _assets.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      '${_assets.length} activos cargados',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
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

class _AssetCard extends StatelessWidget {
  const _AssetCard({
    required this.asset,
    required this.canManage,
    required this.onEdit,
    required this.onDelete,
    required this.onShowDetails,
  });

  final InventoryAsset asset;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onShowDetails;

  @override
  Widget build(BuildContext context) {
    return AppCard(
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
                      asset.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Text(
                          asset.inventoryNumber.isEmpty
                              ? 'Sin codigo de inventario'
                              : asset.inventoryNumber,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlue.withValues(
                              alpha: 0.10,
                            ),
                            borderRadius: const BorderRadius.all(
                              Radius.circular(AppRadius.pill),
                            ),
                          ),
                          child: Text(
                            asset.typeLabel,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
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
              _AssetBadge(
                label: 'Serie',
                value: asset.serial.isEmpty || asset.serial == '0'
                    ? 'N/D'
                    : asset.serial,
              ),
              _AssetBadge(
                label: 'Marca',
                value: asset.manufacturer.isEmpty || asset.manufacturer == '0'
                    ? 'N/D'
                    : asset.manufacturer,
              ),
              _AssetBadge(
                label: 'Modelo',
                value: asset.model.isEmpty || asset.model == '0'
                    ? 'N/D'
                    : asset.model,
              ),
              _AssetBadge(
                label: 'Estado',
                value: asset.status.isEmpty || asset.status == '0'
                    ? 'N/D'
                    : asset.status,
              ),
              _AssetBadge(
                label: 'Ubicacion',
                value: asset.location.isEmpty || asset.location == '0'
                    ? 'Sin ubicar'
                    : asset.location,
              ),
              _AssetBadge(
                label: 'Asignado a',
                value: asset.ownerName.isEmpty || asset.ownerName == '0'
                    ? 'Nadie'
                    : asset.ownerName,
              ),
            ],
          ),
          if (!asset.supportsCrud) ...[
            const SizedBox(height: 10),
            Text(
              'Este tipo de activo se muestra en modo consulta para evitar actualizar un formulario incompatible.',
              style: TextStyle(
                color: AppColors.warning,
                height: 1.35,
                fontSize: 12.5,
              ),
            ),
          ],
          if (asset.comment.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(asset.comment),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onShowDetails,
              icon: const Icon(Icons.info_outline, size: 18),
              label: const Text('Detalle e historial de resguardos'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AssetBadge extends StatelessWidget {
  const _AssetBadge({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return AppStatusChip(label: '$label: $value', compact: true);
  }
}

class _InventoryNotice extends StatelessWidget {
  const _InventoryNotice({required this.canManage});

  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final color = canManage ? AppColors.success : AppColors.warning;
    final icon = canManage
        ? Icons.edit_note_outlined
        : Icons.visibility_outlined;
    final text = canManage
        ? 'Tu perfil puede crear, editar y eliminar activos desde la app.'
        : 'Tu perfil esta en modo consulta para inventario. La gestion de cambios depende de los permisos asignados.';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: AppRadius.largeBorder,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: TextStyle(color: color, height: 1.45)),
          ),
        ],
      ),
    );
  }
}

class _InventoryEmptyState extends StatelessWidget {
  const _InventoryEmptyState({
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
