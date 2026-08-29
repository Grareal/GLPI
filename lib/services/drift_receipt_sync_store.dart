import 'dart:convert';

import '../database/app_database.dart';
import 'receipt_sync_engine.dart';
import 'receipt_sync_models.dart';

class DriftReceiptSyncStore implements ReceiptSyncStore {
  DriftReceiptSyncStore({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  @override
  Future<ReceiptSyncJob?> load(String localUuid) async {
    final row = await _database.readAction(localUuid);
    if (row == null) return null;
    final decoded = jsonDecode(row.payloadJson);
    if (decoded is! Map) {
      throw StateError('Payload invalido para el resguardo $localUuid.');
    }
    return ReceiptSyncJob.fromJson(Map<String, dynamic>.from(decoded));
  }

  @override
  Future<void> save(ReceiptSyncJob job) {
    return _database.saveActionSnapshot(
      id: job.localUuid,
      payload: job.toJson(),
      status: job.stage.storageValue,
      attempts: job.attempts,
      lastError: job.lastError,
    );
  }
}
