import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/models/glpi_models.dart';
import 'package:inventoryfront/services/offline_reconciliation_service.dart';
import 'package:inventoryfront/services/offline_reference_models.dart';
import 'package:inventoryfront/services/receipt_sync_models.dart';

void main() {
  const service = OfflineReconciliationService();

  test('capturas manuales sobreviven serialización de reinicio', () {
    final original = _job();
    final restored = ReceiptSyncJob.fromJson(original.toJson());
    expect(restored.stage, ReceiptSyncStage.pendingValidation);
    expect(restored.manualUser!.employeeNumber, '100');
    expect(restored.assets.single.manualCapture!.inventoryNumber, 'INV-1');
    expect(restored.pendingValidation, isTrue);
  });

  test('usuario por colaborador exacto se puede vincular automáticamente', () {
    final result = service.reconcileUser(_manualUser(), [
      _user(1, employee: '100'),
    ]);
    expect(result.status, ReconciliationStatus.exact);
    expect(result.canLinkAutomatically, isTrue);
  });

  test('correo único es posible, pero exige confirmación', () {
    final result = service.reconcileUser(_manualUser(), [
      _user(1, email: 'luis@example.com'),
    ]);
    expect(result.status, ReconciliationStatus.possible);
    expect(result.canLinkAutomatically, isFalse);
  });

  test('múltiples coincidencias quedan ambiguas', () {
    final result = service.reconcileUser(_manualUser(), [
      _user(1, employee: '100'),
      _user(2, employee: '100'),
    ]);
    expect(result.status, ReconciliationStatus.ambiguous);
    expect(result.candidates, hasLength(2));
  });

  test('inventario y serie en activos distintos producen conflicto', () {
    final result = service.reconcileAsset(_manualAsset(), [
      _asset(1, inventory: 'INV-1', serial: 'OTHER'),
      _asset(2, inventory: 'OTHER', serial: 'SER-1'),
    ]);
    expect(result.status, ReconciliationStatus.conflict);
    expect(result.canLinkAutomatically, isFalse);
  });
}

ReceiptSyncJob _job() => ReceiptSyncJob(
  localUuid: 'uuid',
  code: 'RES-1',
  ticketInput: const {'users_id_recipient': 0},
  requesterUserId: 0,
  requesterName: 'Luis',
  manualUser: _manualUser(),
  assets: [
    ReceiptSyncAsset(
      itemType: 'Computer',
      id: -1,
      name: 'INV-1',
      manualCapture: _manualAsset(),
    ),
  ],
  fieldTimestamp: DateTime.utc(2026, 8, 14),
  createdAt: DateTime.utc(2026, 8, 14),
  updatedAt: DateTime.utc(2026, 8, 14),
  stage: ReceiptSyncStage.pendingValidation,
);

ManualUserCapture _manualUser() => const ManualUserCapture(
  name: 'Luis',
  employeeNumber: '100',
  email: 'luis@example.com',
  location: 'Oficina',
  entity: 'Entidad',
  observations: '',
);
ManualAssetCapture _manualAsset() => const ManualAssetCapture(
  inventoryNumber: 'INV-1',
  serial: 'SER-1',
  type: 'Computer',
  manufacturer: 'Marca',
  model: 'Modelo',
  location: 'Oficina',
  observations: '',
);

GlpiUserRecord _user(int id, {String employee = '', String email = ''}) =>
    GlpiUserRecord(
      id: id,
      login: 'u$id',
      displayName: 'Usuario $id',
      firstName: '',
      lastName: '',
      email: email,
      phone: '',
      entity: '',
      isActive: true,
      profileName: '',
      employeeNumber: employee,
      title: '',
      location: '',
      department: '',
      company: '',
      comment: '',
      raw: const {},
    );

InventoryAsset _asset(
  int id, {
  required String inventory,
  required String serial,
}) => InventoryAsset(
  id: id,
  itemType: 'Computer',
  typeLabel: 'Computadora',
  name: 'Activo $id',
  serial: serial,
  inventoryNumber: inventory,
  status: '',
  statusId: null,
  entity: '',
  location: '',
  locationId: null,
  manufacturer: '',
  manufacturerId: null,
  model: '',
  modelId: null,
  ownerName: '',
  ownerId: null,
  comment: '',
  raw: const {},
);
