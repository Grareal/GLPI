import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/services/glpi_offline_repository.dart';
import 'package:inventoryfront/services/last_login_service.dart';
import 'package:inventoryfront/services/receipt_sync_models.dart';
import 'package:inventoryfront/services/sync_status_presenter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('estados internos se traducen y el error oculta secretos', () {
    final job = _job().copyWith(
      stage: ReceiptSyncStage.failedRetryable,
      lastError: 'Authorization: secret Session-Token=abc',
      nextRetryAt: DateTime.utc(2026, 8, 14, 10, 5),
    );
    final action = OfflineAction(
      id: job.localUuid,
      idempotencyKey: 'receipt:${job.localUuid}',
      type: OfflineActionType.createResguardo,
      data: job.toJson(),
      timestamp: job.createdAt,
      attempts: 1,
    );
    final visible = const SyncStatusPresenter().fromAction(action);
    expect(visible.label, 'Error temporal');
    expect(visible.canRetry, isTrue);
    expect(visible.safeError, isNot(contains('secret')));
    expect(visible.safeError, isNot(contains('abc')));
  });

  test(
    'todos los estados terminales y de progreso tienen etiqueta visible',
    () {
      const expected = <ReceiptSyncStage, String>{
        ReceiptSyncStage.pendingValidation: 'Requiere atencion',
        ReceiptSyncStage.pending: 'Pendiente',
        ReceiptSyncStage.validatingAssets: 'Sincronizando',
        ReceiptSyncStage.creatingRemote: 'Sincronizando',
        ReceiptSyncStage.remoteCreated: 'Sincronizando',
        ReceiptSyncStage.linkingAssets: 'Sincronizando',
        ReceiptSyncStage.assigningAssets: 'Sincronizando',
        ReceiptSyncStage.uploadingDocument: 'Sincronizando',
        ReceiptSyncStage.linkingDocument: 'Sincronizando',
        ReceiptSyncStage.readyToEmail: 'Sincronizando',
        ReceiptSyncStage.completed: 'Sincronizado',
        ReceiptSyncStage.failedRetryable: 'Error temporal',
        ReceiptSyncStage.failedPermanent: 'Requiere atencion',
        ReceiptSyncStage.cancelled: 'Cancelado',
      };
      for (final entry in expected.entries) {
        final job = _job().copyWith(stage: entry.key);
        final action = OfflineAction(
          id: job.localUuid,
          idempotencyKey: 'receipt:${job.localUuid}',
          type: OfflineActionType.createResguardo,
          data: job.toJson(),
          timestamp: job.createdAt,
          attempts: 0,
        );
        final actual = const SyncStatusPresenter().fromAction(action).label;
        expect(_withoutAccents(actual), entry.value);
      }
    },
  );

  test('último login exitoso persiste sin contraseña', () async {
    SharedPreferences.setMockInitialValues({});
    const service = LastLoginService();
    final value = DateTime.utc(2026, 8, 14, 12, 30);
    await service.record(value);
    expect((await service.read())!.toUtc(), value);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'auth.last_successful_login_at'});
  });
}

String _withoutAccents(String value) => value
    .replaceAll('ó', 'o')
    .replaceAll('Ó', 'O')
    .replaceAll('í', 'i')
    .replaceAll('Í', 'I')
    .replaceAll('á', 'a')
    .replaceAll('Á', 'A');

ReceiptSyncJob _job() => ReceiptSyncJob(
  localUuid: 'uuid',
  code: 'RES-1',
  ticketInput: const {},
  requesterUserId: 1,
  requesterName: 'Luis',
  assets: const [],
  fieldTimestamp: DateTime.utc(2026, 8, 14),
  createdAt: DateTime.utc(2026, 8, 14),
  updatedAt: DateTime.utc(2026, 8, 14),
);
