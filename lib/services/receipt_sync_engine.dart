import 'dart:async';
import 'dart:math';

import 'performance_metrics.dart';
import 'receipt_sync_models.dart';

abstract interface class ReceiptSyncStore {
  Future<ReceiptSyncJob?> load(String localUuid);

  Future<void> save(ReceiptSyncJob job);
}

abstract interface class ReceiptSyncGateway {
  Future<void> validateAsset(
    ReceiptSyncAsset asset, {
    required int requesterUserId,
  });

  Future<int?> findTicketByLocalUuid(String localUuid);

  Future<int> createTicket(ReceiptSyncJob job);

  Future<void> ensureAssetLinked({
    required int ticketId,
    required ReceiptSyncAsset asset,
    bool verifyExisting = true,
  });

  Future<void> ensureAssetAssigned({
    required ReceiptSyncAsset asset,
    required int requesterUserId,
  });

  Future<void> compensateAssetAssignment({
    required ReceiptSyncAsset asset,
    required int requesterUserId,
  });

  Future<void> markTicketSyncFailed({
    required int ticketId,
    required String reason,
  });

  Future<int?> findDocument({
    required String localUuid,
    required String sha256,
  });

  Future<int> uploadDocument({
    required ReceiptSyncJob job,
    required ReceiptSyncDocument document,
  });

  Future<void> ensureDocumentLinked({
    required int documentId,
    required String itemType,
    required int itemId,
    bool verifyExisting = true,
  });

  Future<void> sendEmail(ReceiptSyncJob job);
}

class ReceiptSyncBackoff {
  const ReceiptSyncBackoff({
    this.baseDelay = const Duration(seconds: 2),
    this.maximumDelay = const Duration(minutes: 5),
  });

  final Duration baseDelay;
  final Duration maximumDelay;

  Duration forAttempt(int attempt) {
    final exponent = max(0, min(attempt - 1, 10));
    final milliseconds = baseDelay.inMilliseconds * pow(2, exponent).toInt();
    return Duration(
      milliseconds: min(milliseconds, maximumDelay.inMilliseconds),
    );
  }
}

class ReceiptSyncEngine {
  ReceiptSyncEngine({
    required ReceiptSyncStore store,
    required ReceiptSyncGateway gateway,
    ReceiptSyncBackoff backoff = const ReceiptSyncBackoff(),
    int concurrencyLimit = 3,
    DateTime Function()? clock,
  }) : _store = store,
       _gateway = gateway,
       _backoff = backoff,
       _concurrencyLimit = concurrencyLimit,
       _clock = clock ?? DateTime.now;

  final ReceiptSyncStore _store;
  final ReceiptSyncGateway _gateway;
  final ReceiptSyncBackoff _backoff;
  final int _concurrencyLimit;
  final DateTime Function() _clock;
  final Map<String, Future<ReceiptSyncJob>> _inFlight = {};

  Future<ReceiptSyncJob> run(String localUuid, {bool ignoreBackoff = false}) {
    final running = _inFlight[localUuid];
    if (running != null) return running;
    final future = PerformanceMetrics.instance.withCorrelation(
      localUuid,
      () => PerformanceMetrics.instance.measure(
        'receipt.sync',
        () => _run(localUuid, ignoreBackoff: ignoreBackoff),
        endpoint: 'sqlite/offline_queue',
      ),
    );
    _inFlight[localUuid] = future;
    return future.whenComplete(() => _inFlight.remove(localUuid));
  }

  Future<ReceiptSyncJob> _run(
    String localUuid, {
    required bool ignoreBackoff,
  }) async {
    final loaded = await _store.load(localUuid);
    if (loaded == null) {
      throw ReceiptSyncException.permanent(
        'No existe el resguardo local $localUuid.',
      );
    }
    ReceiptSyncJob job = loaded;
    final recoveryPath =
        loaded.attempts > 0 || loaded.stage != ReceiptSyncStage.pending;
    PerformanceMetrics.instance.record(
      operation: 'receipt.sync.path',
      duration: Duration.zero,
      result: recoveryPath ? 'recovery' : 'fast',
      endpoint: 'sqlite/offline_queue',
    );
    if (job.stage == ReceiptSyncStage.pendingValidation ||
        job.pendingValidation) {
      if (job.stage != ReceiptSyncStage.pendingValidation) {
        job = job.copyWith(
          stage: ReceiptSyncStage.pendingValidation,
          updatedAt: _clock(),
        );
        await _saveCheckpoint(job);
      }
      return job;
    }
    if (job.stage == ReceiptSyncStage.completed ||
        job.stage == ReceiptSyncStage.cancelled ||
        job.stage == ReceiptSyncStage.failedPermanent) {
      return job;
    }
    if (job.stage == ReceiptSyncStage.failedRetryable) {
      final retryAt = job.nextRetryAt;
      if (!ignoreBackoff && retryAt != null && retryAt.isAfter(_clock())) {
        return job;
      }
      job = job.copyWith(
        stage: job.resumeStage ?? ReceiptSyncStage.pending,
        clearResumeStage: true,
        clearLastError: true,
        clearNextRetryAt: true,
        updatedAt: _clock(),
      );
    }

    job = job.copyWith(
      attempts: job.attempts + 1,
      clearLastError: true,
      clearNextRetryAt: true,
      updatedAt: _clock(),
    );
    await _saveCheckpoint(job);

    try {
      while (!job.isTerminal) {
        switch (job.stage) {
          case ReceiptSyncStage.pendingValidation:
            return job;
          case ReceiptSyncStage.pending:
            job = await _transition(job, ReceiptSyncStage.validatingAssets);
            continue;
          case ReceiptSyncStage.validatingAssets:
            await _forEachLimited(job.assets, (asset) {
              return _measureRemote(
                'receipt.asset.validate',
                () => _gateway.validateAsset(
                  asset,
                  requesterUserId: job.requesterUserId,
                ),
                endpoint: '${asset.itemType}/${asset.id}',
              );
            });
            job = await _transition(job, ReceiptSyncStage.creatingRemote);
            continue;
          case ReceiptSyncStage.creatingRemote:
            final existing = recoveryPath
                ? await _measureRemote(
                    'receipt.ticket.recover',
                    () => _gateway.findTicketByLocalUuid(job.localUuid),
                    endpoint: 'search/Ticket',
                  )
                : null;
            final ticketId =
                existing ??
                await _measureRemote(
                  'receipt.ticket.create',
                  () => _gateway.createTicket(job),
                  endpoint: 'Ticket',
                );
            job = job.copyWith(
              remoteTicketId: ticketId,
              stage: ReceiptSyncStage.remoteCreated,
              updatedAt: _clock(),
            );
            await _saveCheckpoint(job);
            continue;
          case ReceiptSyncStage.remoteCreated:
            job = await _transition(job, ReceiptSyncStage.linkingAssets);
            continue;
          case ReceiptSyncStage.linkingAssets:
            final ticketId = _requireTicketId(job);
            final pendingAssets = job.assets
                .where((asset) => !job.linkedAssetKeys.contains(asset.key))
                .toList(growable: false);
            job = await _processAssetsWithCheckpoints(
              job,
              pendingAssets,
              operation: 'receipt.item_ticket.ensure',
              endpoint: 'Item_Ticket',
              remoteAction: (asset) => _gateway.ensureAssetLinked(
                ticketId: ticketId,
                asset: asset,
                verifyExisting: recoveryPath,
              ),
              checkpoint: (current, asset) => current.copyWith(
                linkedAssetKeys: {...current.linkedAssetKeys, asset.key},
                updatedAt: _clock(),
              ),
              onCheckpoint: (updated) => job = updated,
            );
            job = await _transition(job, ReceiptSyncStage.assigningAssets);
            continue;
          case ReceiptSyncStage.assigningAssets:
            final pendingAssets = job.assets
                .where((asset) => !job.assignedAssetKeys.contains(asset.key))
                .toList(growable: false);
            job = await _processAssetsWithCheckpoints(
              job,
              pendingAssets,
              operation: 'receipt.asset.assign',
              endpoint: 'asset/owner',
              remoteAction: (asset) => _gateway.ensureAssetAssigned(
                asset: asset,
                requesterUserId: job.requesterUserId,
              ),
              checkpoint: (current, asset) => current.copyWith(
                assignedAssetKeys: {...current.assignedAssetKeys, asset.key},
                updatedAt: _clock(),
              ),
              onCheckpoint: (updated) => job = updated,
            );
            job = await _transition(
              job,
              job.document == null
                  ? ReceiptSyncStage.readyToEmail
                  : ReceiptSyncStage.uploadingDocument,
            );
            continue;
          case ReceiptSyncStage.uploadingDocument:
            final document = job.document;
            if (document == null) {
              job = await _transition(job, ReceiptSyncStage.readyToEmail);
              continue;
            }
            var documentId = job.remoteDocumentId;
            if (documentId == null && recoveryPath) {
              documentId = await _measureRemote(
                'receipt.document.recover',
                () => _gateway.findDocument(
                  localUuid: job.localUuid,
                  sha256: document.sha256,
                ),
                endpoint: 'search/Document',
              );
            }
            documentId ??= await _measureRemote(
              'receipt.document.upload',
              () => _gateway.uploadDocument(job: job, document: document),
              endpoint: 'Document',
            );
            job = job.copyWith(
              remoteDocumentId: documentId,
              stage: ReceiptSyncStage.linkingDocument,
              updatedAt: _clock(),
            );
            await _saveCheckpoint(job);
            continue;
          case ReceiptSyncStage.linkingDocument:
            final documentId = job.remoteDocumentId;
            if (documentId == null) {
              throw const ReceiptSyncException.permanent(
                'No existe ID remoto del documento para asociarlo.',
              );
            }
            final targets = <(String, int)>[
              ('Ticket', _requireTicketId(job)),
              ('User', job.requesterUserId),
              ...job.assets.map((asset) => (asset.itemType, asset.id)),
            ];
            final pendingTargets = targets
                .where(
                  (target) => !job.documentLinkKeys.contains(
                    '${target.$1}#${target.$2}',
                  ),
                )
                .toList(growable: false);
            job = await _processTargetsWithCheckpoints(
              job,
              pendingTargets,
              documentId: documentId,
              verifyExisting: recoveryPath,
              onCheckpoint: (updated) => job = updated,
            );
            job = await _transition(job, ReceiptSyncStage.readyToEmail);
            continue;
          case ReceiptSyncStage.readyToEmail:
            if (job.shouldSendEmail && !job.emailSent) {
              await _measureRemote(
                'receipt.email.send',
                () => _gateway.sendEmail(job),
                endpoint: 'smtp',
              );
              job = job.copyWith(emailSent: true, updatedAt: _clock());
              await _saveCheckpoint(job);
            }
            job = await _transition(job, ReceiptSyncStage.completed);
            continue;
          case ReceiptSyncStage.completed:
          case ReceiptSyncStage.failedRetryable:
          case ReceiptSyncStage.failedPermanent:
          case ReceiptSyncStage.cancelled:
            return job;
        }
      }
      return job;
    } catch (error) {
      final failure = error is ReceiptSyncException
          ? error
          : ReceiptSyncException.retryable(error.toString());
      final failedStage = job.stage;
      var failureMessage = failure.message;
      if (!failure.retryable && job.remoteTicketId != null) {
        final compensationErrors = <String>[];
        for (final asset in job.assets.reversed) {
          if (!job.assignedAssetKeys.contains(asset.key)) continue;
          try {
            await _gateway.compensateAssetAssignment(
              asset: asset,
              requesterUserId: job.requesterUserId,
            );
            job = job.copyWith(
              assignedAssetKeys: {...job.assignedAssetKeys}..remove(asset.key),
              updatedAt: _clock(),
            );
            await _saveCheckpoint(job);
          } catch (compensationError) {
            compensationErrors.add('${asset.key}: $compensationError');
          }
        }
        try {
          await _gateway.markTicketSyncFailed(
            ticketId: job.remoteTicketId!,
            reason: failure.message,
          );
        } catch (markError) {
          compensationErrors.add('Ticket: $markError');
        }
        if (compensationErrors.isNotEmpty) {
          failureMessage =
              '${failure.message} Compensacion incompleta: ${compensationErrors.join(' | ')}';
        }
      }
      final retryAt = failure.retryable
          ? _clock().add(_backoff.forAttempt(job.attempts))
          : null;
      job = job.copyWith(
        stage: failure.retryable
            ? ReceiptSyncStage.failedRetryable
            : ReceiptSyncStage.failedPermanent,
        resumeStage: failedStage,
        nextRetryAt: retryAt,
        clearNextRetryAt: !failure.retryable,
        lastError: failureMessage,
        updatedAt: _clock(),
      );
      await _saveCheckpoint(job);
      return job;
    }
  }

  Future<ReceiptSyncJob> _transition(
    ReceiptSyncJob job,
    ReceiptSyncStage stage,
  ) async {
    final next = job.copyWith(stage: stage, updatedAt: _clock());
    await _saveCheckpoint(next);
    return next;
  }

  Future<ReceiptSyncJob> _processAssetsWithCheckpoints(
    ReceiptSyncJob initial,
    List<ReceiptSyncAsset> assets, {
    required String operation,
    required String endpoint,
    required Future<void> Function(ReceiptSyncAsset asset) remoteAction,
    required ReceiptSyncJob Function(
      ReceiptSyncJob current,
      ReceiptSyncAsset asset,
    )
    checkpoint,
    void Function(ReceiptSyncJob updated)? onCheckpoint,
  }) async {
    var current = initial;
    Future<void> checkpointTail = Future<void>.value();
    await _forEachLimited(assets, (asset) async {
      await _measureRemote(
        operation,
        () => remoteAction(asset),
        endpoint: endpoint,
      );
      checkpointTail = checkpointTail.then((_) async {
        current = checkpoint(current, asset);
        await _saveCheckpoint(current);
        onCheckpoint?.call(current);
      });
      await checkpointTail;
    });
    await checkpointTail;
    return current;
  }

  Future<ReceiptSyncJob> _processTargetsWithCheckpoints(
    ReceiptSyncJob initial,
    List<(String, int)> targets, {
    required int documentId,
    required bool verifyExisting,
    void Function(ReceiptSyncJob updated)? onCheckpoint,
  }) async {
    var current = initial;
    Future<void> checkpointTail = Future<void>.value();
    await _forEachLimited(targets, (target) async {
      await _measureRemote(
        'receipt.document_item.ensure',
        () => _gateway.ensureDocumentLinked(
          documentId: documentId,
          itemType: target.$1,
          itemId: target.$2,
          verifyExisting: verifyExisting,
        ),
        endpoint: 'Document_Item',
      );
      checkpointTail = checkpointTail.then((_) async {
        final key = '${target.$1}#${target.$2}';
        current = current.copyWith(
          documentLinkKeys: {...current.documentLinkKeys, key},
          updatedAt: _clock(),
        );
        await _saveCheckpoint(current);
        onCheckpoint?.call(current);
      });
      await checkpointTail;
    });
    await checkpointTail;
    return current;
  }

  Future<void> _forEachLimited<T>(
    List<T> values,
    Future<void> Function(T value) action,
  ) async {
    if (values.isEmpty) return;
    var nextIndex = 0;
    Future<void> worker() async {
      while (nextIndex < values.length) {
        final index = nextIndex++;
        await action(values[index]);
      }
    }

    final workerCount = min(max(1, _concurrencyLimit), values.length);
    await Future.wait(
      List<Future<void>>.generate(workerCount, (_) => worker()),
    );
  }

  Future<T> _measureRemote<T>(
    String operation,
    Future<T> Function() action, {
    required String endpoint,
  }) {
    return PerformanceMetrics.instance.measure(
      operation,
      action,
      endpoint: endpoint,
    );
  }

  Future<void> _saveCheckpoint(ReceiptSyncJob job) {
    return PerformanceMetrics.instance.measure(
      'receipt.checkpoint.${job.stage.storageValue.toLowerCase()}',
      () => _store.save(job),
      endpoint: 'sqlite/offline_queue',
    );
  }

  int _requireTicketId(ReceiptSyncJob job) {
    final id = job.remoteTicketId;
    if (id == null) {
      throw const ReceiptSyncException.permanent(
        'No existe ID remoto del Ticket para continuar.',
      );
    }
    return id;
  }
}
