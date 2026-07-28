import 'dart:async';

import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../services/glpi_api_service.dart';
import '../services/glpi_inventory_repository.dart';
import '../services/glpi_lookup_repository.dart';
import '../themes/app_colors.dart';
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
  List<InventoryAsset> _assets = const [];
  List<String> _availableTypes = [];
  Timer? _searchDebounce;
  List<GlpiLookupValue> _manufacturers = const [];
  List<GlpiLookupValue> _models = const [];
  List<GlpiLookupValue> _locations = const [];
  List<GlpiLookupValue> _states = const [];
  int _currentOffset = 0;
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

  Future<void> _loadInitialData() async {
    setState(() {
      _loading = true;
      _assets = const [];
      _error = null;
    });

    try {
      final results = await Future.wait([
        GlpiLookupRepository.instance.fetchManufacturers(),
        GlpiLookupRepository.instance.fetchComputerModels(),
        GlpiLookupRepository.instance.fetchLocations(),
        GlpiLookupRepository.instance.fetchStates(),
        GlpiInventoryRepository.instance.getDistinctTypes(),
      ]);

      if (!mounted) return;
      setState(() {
        _manufacturers = results[0] as List<GlpiLookupValue>;
        _models = results[1] as List<GlpiLookupValue>;
        _locations = results[2] as List<GlpiLookupValue>;
        _states = results[3] as List<GlpiLookupValue>;
        _availableTypes = results[4] as List<String>;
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

  Future<void> _search({int pageSize = _pageSize}) async {
    _currentOffset = 0;
    _hasMore = true;
    try {
      final results = await GlpiInventoryRepository.instance.queryAssets(
        query: _currentQuery,
        itemType: _currentItemType.isEmpty ? null : _currentItemType,
        limit: pageSize,
        offset: 0,
      );
      if (!mounted) return;
      setState(() {
        _assets = results;
        _currentOffset = results.length;
        _hasMore = results.length >= pageSize;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);

    try {
      final results = await GlpiInventoryRepository.instance.queryAssets(
        query: _currentQuery,
        itemType: _currentItemType.isEmpty ? null : _currentItemType,
        limit: _pageSize,
        offset: _currentOffset,
      );
      if (!mounted) return;
      setState(() {
        _assets = [..._assets, ...results];
        _currentOffset = _assets.length;
        _hasMore = results.length >= _pageSize;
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
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Detalles - ${asset.typeLabel}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: asset.raw.keys.length,
                separatorBuilder: (_, __) =>
                    Divider(color: Colors.white.withValues(alpha: 0.05)),
                itemBuilder: (context, index) {
                  final key = asset.raw.keys.elementAt(index);
                  final value = asset.raw[key];
                  if (value == null ||
                      value.toString().isEmpty ||
                      value.toString() == 'null') {
                    return const SizedBox.shrink();
                  }
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.primaryBlue.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          key.toUpperCase().replaceAll('_', ' '),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          value.toString(),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: Theme.of(
                              context,
                            ).textTheme.bodyMedium?.color,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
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
                    DropdownButtonFormField<int>(
                      initialValue: selectedManufacturerId,
                      decoration: const InputDecoration(
                        labelText: 'Marca / fabricante',
                        prefixIcon: Icon(Icons.business_outlined),
                      ),
                      items: _manufacturers
                          .map(
                            (item) => DropdownMenuItem<int>(
                              value: item.id,
                              child: Text(item.name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setSheetState(() => selectedManufacturerId = value);
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<int>(
                      initialValue: selectedModelId,
                      decoration: const InputDecoration(
                        labelText: 'Modelo',
                        prefixIcon: Icon(Icons.memory_outlined),
                      ),
                      items: _models
                          .map(
                            (item) => DropdownMenuItem<int>(
                              value: item.id,
                              child: Text(item.name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setSheetState(() => selectedModelId = value);
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<int>(
                      initialValue: selectedLocationId,
                      decoration: const InputDecoration(
                        labelText: 'Ubicacion',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                      items: _locations
                          .map(
                            (item) => DropdownMenuItem<int>(
                              value: item.id,
                              child: Text(item.name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setSheetState(() => selectedLocationId = value);
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<int>(
                      initialValue: selectedStateId,
                      decoration: const InputDecoration(
                        labelText: 'Estado del activo',
                        prefixIcon: Icon(Icons.flag_outlined),
                      ),
                      items: _states
                          .map(
                            (item) => DropdownMenuItem<int>(
                              value: item.id,
                              child: Text(item.name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setSheetState(() => selectedStateId = value);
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
                                        modelId: selectedModelId,
                                        locationId: selectedLocationId,
                                        statusId: selectedStateId,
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
          content: Text(error.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  String _assetTypeLabel(String itemType) {
    switch (itemType) {
      case 'Computer': return 'Computadora';
      case 'Monitor': return 'Monitor';
      case 'Printer': return 'Impresora';
      case 'NetworkEquipment': return 'Red';
      case 'Peripheral': return 'Periferico';
      case 'Phone': return 'Telefono';
      case 'Software': return 'Programa';
      case 'SoftwareLicense': return 'Licencia';
      case 'Rack': return 'Bastidor';
      case 'PDU': return 'PDU';
      case 'Enclosure': return 'Recinto';
      case 'Datacenter': return 'Datacenter';
      case 'PassiveDCEquipment': return 'Equipo pasivo';
      case 'Cable': return 'Cable';
      case 'Consumable': return 'Consumible';
      case 'Cartridge': return 'Cartucho';
      default: return itemType;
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
          child: ListView(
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
                        label: count == 0 ? 'Cargando...' : '$count activos',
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
                  children:
                      [
                            'Todos',
                            ..._availableTypes,
                          ]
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
                                      ? AppColors.primaryBlue
                                      : Colors.black87,
                                  fontWeight: _selectedCategory == category
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                                backgroundColor: Colors.white,
                                side: BorderSide(
                                  color: _selectedCategory == category
                                      ? AppColors.primaryBlue.withValues(
                                          alpha: 0.5,
                                        )
                                      : Colors.black26,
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
              const SizedBox(height: 16),
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_error != null)
                _InventoryEmptyState(
                  icon: Icons.error_outline,
                  color: AppColors.error,
                  title: 'No fue posible cargar el inventario',
                  message: _error!,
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
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 13,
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
                            borderRadius: BorderRadius.circular(999),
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
                color: Colors.orange.shade700,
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
              label: const Text('Ver todos los detalles (GLPI raw)'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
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
        borderRadius: BorderRadius.circular(18),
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