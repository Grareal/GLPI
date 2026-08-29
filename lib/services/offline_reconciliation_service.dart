import '../models/glpi_models.dart';
import 'offline_reference_models.dart';

class OfflineReconciliationService {
  const OfflineReconciliationService();

  ReconciliationResult reconcileUser(
    ManualUserCapture capture,
    Iterable<GlpiUserRecord> candidates,
  ) {
    final employee = _normalized(capture.employeeNumber);
    final email = _normalized(capture.email);
    final employeeMatches = employee.isEmpty
        ? <GlpiUserRecord>[]
        : candidates
              .where((user) => _normalized(user.employeeNumber) == employee)
              .toList();
    final emailMatches = email.isEmpty
        ? <GlpiUserRecord>[]
        : candidates.where((user) => _normalized(user.email) == email).toList();

    if (employeeMatches.length == 1) {
      final exact = employeeMatches.single;
      if (emailMatches.isNotEmpty && !emailMatches.contains(exact)) {
        return _conflictUsers(employeeMatches, emailMatches);
      }
      return ReconciliationResult(
        status: ReconciliationStatus.exact,
        match: _userCandidate(exact, 'número de colaborador'),
      );
    }
    if (employeeMatches.length > 1) {
      return _ambiguousUsers(employeeMatches, 'número de colaborador');
    }
    if (emailMatches.length == 1) {
      return ReconciliationResult(
        status: ReconciliationStatus.possible,
        match: _userCandidate(emailMatches.single, 'correo'),
        candidates: [_userCandidate(emailMatches.single, 'correo')],
        message: 'El correo coincide; requiere confirmación manual.',
      );
    }
    if (emailMatches.length > 1) {
      return _ambiguousUsers(emailMatches, 'correo');
    }
    return const ReconciliationResult(status: ReconciliationStatus.notFound);
  }

  ReconciliationResult reconcileAsset(
    ManualAssetCapture capture,
    Iterable<InventoryAsset> candidates,
  ) {
    final inventory = _normalized(capture.inventoryNumber);
    final serial = _normalized(capture.serial);
    final inventoryMatches = inventory.isEmpty
        ? <InventoryAsset>[]
        : candidates
              .where((asset) => _normalized(asset.inventoryNumber) == inventory)
              .toList();
    final serialMatches = serial.isEmpty
        ? <InventoryAsset>[]
        : candidates
              .where((asset) => _normalized(asset.serial) == serial)
              .toList();

    if (inventoryMatches.length == 1) {
      final exact = inventoryMatches.single;
      if (serialMatches.isNotEmpty && !serialMatches.contains(exact)) {
        return _conflictAssets(inventoryMatches, serialMatches);
      }
      return ReconciliationResult(
        status: ReconciliationStatus.exact,
        match: _assetCandidate(exact, 'inventario'),
      );
    }
    if (inventoryMatches.length > 1) {
      return _ambiguousAssets(inventoryMatches, 'inventario');
    }
    if (serialMatches.length == 1) {
      final possible = _assetCandidate(serialMatches.single, 'serie');
      return ReconciliationResult(
        status: ReconciliationStatus.possible,
        match: possible,
        candidates: [possible],
        message: 'La serie coincide; requiere confirmación manual.',
      );
    }
    if (serialMatches.length > 1) {
      return _ambiguousAssets(serialMatches, 'serie');
    }
    return const ReconciliationResult(status: ReconciliationStatus.notFound);
  }

  ReconciliationResult _conflictUsers(
    List<GlpiUserRecord> first,
    List<GlpiUserRecord> second,
  ) => ReconciliationResult(
    status: ReconciliationStatus.conflict,
    candidates: {
      ...first.map((item) => _userCandidate(item, 'colaborador')),
      ...second.map((item) => _userCandidate(item, 'correo')),
    }.toList(),
    message:
        'El número de colaborador y el correo apuntan a usuarios distintos.',
  );

  ReconciliationResult _conflictAssets(
    List<InventoryAsset> first,
    List<InventoryAsset> second,
  ) => ReconciliationResult(
    status: ReconciliationStatus.conflict,
    candidates: {
      ...first.map((item) => _assetCandidate(item, 'inventario')),
      ...second.map((item) => _assetCandidate(item, 'serie')),
    }.toList(),
    message: 'El inventario y la serie apuntan a activos distintos.',
  );

  ReconciliationResult _ambiguousUsers(
    List<GlpiUserRecord> items,
    String field,
  ) => ReconciliationResult(
    status: ReconciliationStatus.ambiguous,
    candidates: items.map((item) => _userCandidate(item, field)).toList(),
    message: 'Hay varias coincidencias; selecciona una manualmente.',
  );

  ReconciliationResult _ambiguousAssets(
    List<InventoryAsset> items,
    String field,
  ) => ReconciliationResult(
    status: ReconciliationStatus.ambiguous,
    candidates: items.map((item) => _assetCandidate(item, field)).toList(),
    message: 'Hay varias coincidencias; selecciona una manualmente.',
  );

  ReconciliationCandidate _userCandidate(GlpiUserRecord user, String field) {
    return ReconciliationCandidate(
      id: user.id,
      label: user.displayName,
      matchedBy: field,
    );
  }

  ReconciliationCandidate _assetCandidate(InventoryAsset asset, String field) {
    return ReconciliationCandidate(
      id: asset.id,
      label: asset.name,
      matchedBy: field,
    );
  }

  String _normalized(String value) => value.trim().toLowerCase();
}
