import 'package:flutter/material.dart';

import '../models/glpi_models.dart';
import '../themes/app_tokens.dart';
import 'app_components.dart';

typedef AppLookupCreate = Future<GlpiLookupValue> Function(String name);

class AppLookupField extends StatelessWidget {
  const AppLookupField({
    super.key,
    required this.label,
    required this.itemLabel,
    required this.icon,
    required this.values,
    required this.selectedId,
    required this.onSelected,
    this.onCreate,
    this.catalogError,
    this.enabled = true,
  });

  final String label;
  final String itemLabel;
  final IconData icon;
  final List<GlpiLookupValue> values;
  final int? selectedId;
  final ValueChanged<GlpiLookupValue?> onSelected;
  final AppLookupCreate? onCreate;
  final String? catalogError;
  final bool enabled;

  GlpiLookupValue? get _selected {
    for (final value in values) {
      if (value.id == selectedId) return value;
    }
    return null;
  }

  Future<void> _openPicker(BuildContext context) async {
    final selected = await showDialog<GlpiLookupValue>(
      context: context,
      builder: (context) => _AppLookupDialog(
        title: label,
        itemLabel: itemLabel,
        values: values,
        selectedId: selectedId,
        onCreate: onCreate,
        catalogError: catalogError,
      ),
    );
    if (selected != null) onSelected(selected);
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return TextFormField(
      key: ValueKey('$label-${selected?.id ?? 0}-${selected?.name ?? ''}'),
      initialValue: selected?.name ?? '',
      readOnly: true,
      enabled: enabled,
      onTap: enabled ? () => _openPicker(context) : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: 'Buscar o crear $itemLabel',
        helperText: catalogError == null
            ? 'Escribe para filtrar las opciones disponibles'
            : 'El catálogo remoto no pudo cargarse',
        prefixIcon: Icon(icon),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected != null)
              IconButton(
                tooltip: 'Quitar selección',
                onPressed: enabled ? () => onSelected(null) : null,
                icon: const Icon(Icons.close),
              ),
            const Icon(Icons.arrow_drop_down),
            const SizedBox(width: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}

class _AppLookupDialog extends StatefulWidget {
  const _AppLookupDialog({
    required this.title,
    required this.itemLabel,
    required this.values,
    required this.selectedId,
    required this.onCreate,
    required this.catalogError,
  });

  final String title;
  final String itemLabel;
  final List<GlpiLookupValue> values;
  final int? selectedId;
  final AppLookupCreate? onCreate;
  final String? catalogError;

  @override
  State<_AppLookupDialog> createState() => _AppLookupDialogState();
}

class _AppLookupDialogState extends State<_AppLookupDialog> {
  final _queryController = TextEditingController();
  String _query = '';
  bool _creating = false;
  String? _createError;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  List<GlpiLookupValue> get _filtered {
    final normalized = _query.trim().toLowerCase();
    final matches = normalized.isEmpty
        ? widget.values
        : widget.values
              .where((value) => value.name.toLowerCase().contains(normalized))
              .toList();
    return matches.take(50).toList();
  }

  bool get _hasExactMatch {
    final normalized = _query.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return widget.values.any(
      (value) => value.name.trim().toLowerCase() == normalized,
    );
  }

  Future<void> _create() async {
    final name = _query.trim();
    final create = widget.onCreate;
    if (name.isEmpty || create == null || _creating) return;
    setState(() {
      _creating = true;
      _createError = null;
    });
    try {
      final value = await create(name);
      if (!mounted) return;
      Navigator.of(context).pop(value);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _creating = false;
        _createError = appUserSafeError(
          error.toString(),
          fallback:
              'No fue posible crear ${widget.itemLabel}. Revisa los permisos de catálogos del perfil en GLPI.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final filtered = _filtered;
    final height = (MediaQuery.sizeOf(context).height * .62)
        .clamp(340.0, 560.0)
        .toDouble();
    final query = _query.trim();

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 520,
        height: height,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _queryController,
              autofocus: true,
              enabled: !_creating,
              textInputAction: TextInputAction.search,
              onChanged: (value) => setState(() {
                _query = value;
                _createError = null;
              }),
              decoration: InputDecoration(
                labelText: 'Buscar ${widget.itemLabel}',
                hintText: 'Escribe un nombre',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpiar búsqueda',
                        onPressed: () {
                          _queryController.clear();
                          setState(() {
                            _query = '';
                            _createError = null;
                          });
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
            if (widget.catalogError != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: scheme.errorContainer,
                  borderRadius: AppRadius.smallBorder,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lock_outline, color: scheme.onErrorContainer),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        appUserSafeError(
                          widget.catalogError,
                          fallback:
                              'GLPI no permitió leer este catálogo. Revisa los permisos del perfil.',
                        ),
                        style: TextStyle(color: scheme.onErrorContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (_createError != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _createError!,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            if (query.isNotEmpty && !_hasExactMatch && widget.onCreate != null)
              ListTile(
                key: const ValueKey('create-lookup-option'),
                enabled: !_creating,
                leading: _creating
                    ? const SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_circle_outline),
                title: Text('Crear "$query"'),
                subtitle: Text('Agregar como ${widget.itemLabel} en GLPI'),
                onTap: _creating ? null : _create,
              ),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        query.isEmpty
                            ? 'No hay opciones disponibles'
                            : 'No hay coincidencias',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final value = filtered[index];
                        final selected = value.id == widget.selectedId;
                        return ListTile(
                          key: ValueKey('lookup-option-${value.id}'),
                          leading: Icon(
                            selected
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            color: selected ? scheme.primary : null,
                          ),
                          title: Text(value.name),
                          selected: selected,
                          onTap: _creating
                              ? null
                              : () => Navigator.of(context).pop(value),
                        );
                      },
                    ),
            ),
            if (widget.values.length > 50 && query.isEmpty)
              Text(
                'Escribe para buscar entre ${widget.values.length} opciones.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _creating ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}
