import 'glpi_offline_repository.dart';
import 'receipt_sync_models.dart';

class UserSyncStatus {
  const UserSyncStatus({
    required this.label,
    required this.canRetry,
    this.lastAttempt,
    this.nextRetry,
    this.safeError,
  });

  final String label;
  final bool canRetry;
  final DateTime? lastAttempt;
  final DateTime? nextRetry;
  final String? safeError;
}

class SyncStatusPresenter {
  const SyncStatusPresenter();

  UserSyncStatus fromAction(OfflineAction action) {
    final job = ReceiptSyncJob.fromJson(action.data);
    final label = switch (job.stage) {
      ReceiptSyncStage.pendingValidation => 'Requiere atención',
      ReceiptSyncStage.pending => 'Pendiente',
      ReceiptSyncStage.validatingAssets ||
      ReceiptSyncStage.creatingRemote ||
      ReceiptSyncStage.remoteCreated ||
      ReceiptSyncStage.linkingAssets ||
      ReceiptSyncStage.assigningAssets ||
      ReceiptSyncStage.uploadingDocument ||
      ReceiptSyncStage.linkingDocument ||
      ReceiptSyncStage.readyToEmail => 'Sincronizando',
      ReceiptSyncStage.completed => 'Sincronizado',
      ReceiptSyncStage.failedRetryable => 'Error temporal',
      ReceiptSyncStage.failedPermanent => 'Requiere atención',
      ReceiptSyncStage.cancelled => 'Cancelado',
    };
    return UserSyncStatus(
      label: label,
      canRetry:
          job.stage == ReceiptSyncStage.failedRetryable ||
          job.stage == ReceiptSyncStage.pending,
      lastAttempt: job.attempts == 0 ? null : job.updatedAt,
      nextRetry: job.nextRetryAt,
      safeError: _safe(job.lastError ?? action.lastError),
    );
  }

  String? _safe(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    var safe = value.replaceAll(
      RegExp(
        r'(token|password|authorization)\s*[:=]\s*\S+',
        caseSensitive: false,
      ),
      r'$1=***',
    );
    safe = safe.replaceAll(RegExp(r'\s+'), ' ').trim();
    return safe.length <= 160 ? safe : '${safe.substring(0, 160)}…';
  }
}
