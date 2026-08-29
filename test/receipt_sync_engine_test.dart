import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/services/receipt_sync_engine.dart';
import 'package:inventoryfront/services/receipt_sync_models.dart';

void main() {
  group('ReceiptSyncEngine idempotency', () {
    test('recovers when response is lost after Ticket creation', () async {
      final store = _MemoryStore(_job());
      final gateway = _FakeGateway()..failAfterTicketCreateOnce = true;
      final engine = ReceiptSyncEngine(store: store, gateway: gateway);

      final failed = await engine.run('uuid-1');
      expect(failed.stage, ReceiptSyncStage.failedRetryable);
      expect(failed.remoteTicketId, isNull);
      expect(gateway.ticketCreateCount, 1);

      final completed = await engine.run('uuid-1', ignoreBackoff: true);
      expect(completed.stage, ReceiptSyncStage.completed);
      expect(completed.remoteTicketId, 1001);
      expect(gateway.ticketCreateCount, 1);
      expect(gateway.remoteTickets, hasLength(1));
    });

    test('resumes after first asset without duplicating links', () async {
      final store = _MemoryStore(_job());
      final gateway = _FakeGateway()..failAfterFirstAssetLinkOnce = true;
      final engine = ReceiptSyncEngine(store: store, gateway: gateway);

      final failed = await engine.run('uuid-1');
      expect(failed.stage, ReceiptSyncStage.failedRetryable);
      // El segundo target independiente puede completar mientras la respuesta
      // del primero se pierde; recovery confirma ambos sin duplicarlos.
      expect(gateway.assetLinks, hasLength(2));

      final completed = await engine.run('uuid-1', ignoreBackoff: true);
      expect(completed.stage, ReceiptSyncStage.completed);
      expect(gateway.assetLinks, hasLength(2));
      expect(gateway.assetLinkCreateCount, 2);
      expect(gateway.ticketCreateCount, 1);
    });

    test(
      'resumes after a lost assignment response without duplicating it',
      () async {
        final store = _MemoryStore(_job());
        final gateway = _FakeGateway()..failAfterFirstAssignmentOnce = true;
        final engine = ReceiptSyncEngine(store: store, gateway: gateway);

        final failed = await engine.run('uuid-1');
        expect(failed.stage, ReceiptSyncStage.failedRetryable);
        expect(gateway.assignments, hasLength(2));

        final completed = await engine.run('uuid-1', ignoreBackoff: true);
        expect(completed.stage, ReceiptSyncStage.completed);
        expect(gateway.assignments, hasLength(2));
        expect(gateway.assignmentMutationCount, 2);
        expect(gateway.ticketCreateCount, 1);
      },
    );

    test('recovers a lost response after Document upload', () async {
      final store = _MemoryStore(_job(withDocument: true));
      final gateway = _FakeGateway()..failAfterDocumentUploadOnce = true;
      final engine = ReceiptSyncEngine(store: store, gateway: gateway);

      final failed = await engine.run('uuid-1');
      expect(failed.stage, ReceiptSyncStage.failedRetryable);
      expect(failed.remoteDocumentId, isNull);
      expect(gateway.documentUploadCount, 1);

      final completed = await engine.run('uuid-1', ignoreBackoff: true);
      expect(completed.stage, ReceiptSyncStage.completed);
      expect(completed.remoteDocumentId, 2001);
      expect(gateway.documentUploadCount, 1);
      expect(gateway.documentLinks, hasLength(4));
    });

    test('a new engine resumes after an application close', () async {
      final store = _MemoryStore(_job());
      final gateway = _FakeGateway()..failAfterTicketCreateOnce = true;

      await ReceiptSyncEngine(store: store, gateway: gateway).run('uuid-1');
      final resumed = await ReceiptSyncEngine(
        store: store,
        gateway: gateway,
      ).run('uuid-1', ignoreBackoff: true);

      expect(resumed.stage, ReceiptSyncStage.completed);
      expect(gateway.ticketCreateCount, 1);
    });

    test('repeated execution of a completed job has no side effects', () async {
      final store = _MemoryStore(_job(withDocument: true, sendEmail: true));
      final gateway = _FakeGateway();
      final engine = ReceiptSyncEngine(store: store, gateway: gateway);

      await engine.run('uuid-1');
      await engine.run('uuid-1', ignoreBackoff: true);
      await engine.run('uuid-1', ignoreBackoff: true);

      expect(gateway.ticketCreateCount, 1);
      expect(gateway.documentUploadCount, 1);
      expect(gateway.emailSendCount, 1);
    });

    test('double tap joins the same in-flight synchronization', () async {
      final store = _MemoryStore(_job());
      final gateway = _FakeGateway()
        ..createDelay = const Duration(milliseconds: 20);
      final engine = ReceiptSyncEngine(store: store, gateway: gateway);

      final results = await Future.wait([
        engine.run('uuid-1'),
        engine.run('uuid-1'),
      ]);

      expect(
        results.every((job) => job.stage == ReceiptSyncStage.completed),
        isTrue,
      );
      expect(gateway.ticketCreateCount, 1);
    });

    test(
      'fresh synchronization uses fast path without recovery reads',
      () async {
        final store = _MemoryStore(_job(withDocument: true));
        final gateway = _FakeGateway();

        final result = await ReceiptSyncEngine(
          store: store,
          gateway: gateway,
        ).run('uuid-1');

        expect(result.stage, ReceiptSyncStage.completed);
        expect(gateway.ticketFindCount, 0);
        expect(gateway.documentFindCount, 0);
        expect(gateway.assetLinkRecoveryChecks, 0);
        expect(gateway.documentLinkRecoveryChecks, 0);
      },
    );

    test(
      'independent work respects the configured concurrency limit',
      () async {
        final store = _MemoryStore(_job(withDocument: true));
        final gateway = _FakeGateway()
          ..operationDelay = const Duration(milliseconds: 5);

        final result = await ReceiptSyncEngine(
          store: store,
          gateway: gateway,
          concurrencyLimit: 2,
        ).run('uuid-1');

        expect(result.stage, ReceiptSyncStage.completed);
        expect(gateway.maximumActiveOperations, 2);
      },
    );

    test('uses exponential backoff and preserves permanent failures', () async {
      const backoff = ReceiptSyncBackoff(
        baseDelay: Duration(seconds: 2),
        maximumDelay: Duration(seconds: 30),
      );
      expect(backoff.forAttempt(1), const Duration(seconds: 2));
      expect(backoff.forAttempt(2), const Duration(seconds: 4));
      expect(backoff.forAttempt(5), const Duration(seconds: 30));

      final store = _MemoryStore(_job());
      final gateway = _FakeGateway()..permanentValidationFailure = true;
      final result = await ReceiptSyncEngine(
        store: store,
        gateway: gateway,
        backoff: backoff,
      ).run('uuid-1');

      expect(result.stage, ReceiptSyncStage.failedPermanent);
      expect(result.nextRetryAt, isNull);
      expect(gateway.ticketCreateCount, 0);
    });

    test(
      'compensates confirmed assignments after a permanent failure',
      () async {
        final store = _MemoryStore(_job());
        final gateway = _FakeGateway()..permanentAssignmentFailureAssetId = 20;
        final result = await ReceiptSyncEngine(
          store: store,
          gateway: gateway,
        ).run('uuid-1');

        expect(result.stage, ReceiptSyncStage.failedPermanent);
        expect(result.remoteTicketId, 1001);
        expect(result.assignedAssetKeys, isEmpty);
        expect(gateway.ticketCreateCount, 1);
        expect(gateway.compensatedAssignments, {'Computer#10'});
        expect(gateway.failedTicketIds, {1001});
      },
    );
  });
}

ReceiptSyncJob _job({bool withDocument = false, bool sendEmail = false}) {
  final now = DateTime.utc(2026, 8, 14, 12);
  return ReceiptSyncJob(
    localUuid: 'uuid-1',
    code: 'RES-1',
    ticketInput: const {'name': 'RES-1', 'content': '[APP_UUID:uuid-1]'},
    requesterUserId: 7,
    requesterName: 'Usuario',
    assets: const [
      ReceiptSyncAsset(itemType: 'Computer', id: 10, name: 'A'),
      ReceiptSyncAsset(itemType: 'Monitor', id: 20, name: 'B'),
    ],
    fieldTimestamp: now,
    createdAt: now,
    updatedAt: now,
    document: withDocument
        ? const ReceiptSyncDocument(
            filename: 'signed.pdf',
            localPath: 'signed.pdf',
            sha256: 'abc',
            byteLength: 3,
          )
        : null,
    shouldSendEmail: sendEmail,
  );
}

class _MemoryStore implements ReceiptSyncStore {
  _MemoryStore(ReceiptSyncJob job) : _jobs = {job.localUuid: job};

  final Map<String, ReceiptSyncJob> _jobs;

  @override
  Future<ReceiptSyncJob?> load(String localUuid) async => _jobs[localUuid];

  @override
  Future<void> save(ReceiptSyncJob job) async {
    _jobs[job.localUuid] = ReceiptSyncJob.fromJson(job.toJson());
  }
}

class _FakeGateway implements ReceiptSyncGateway {
  final Map<String, int> remoteTickets = {};
  final Map<String, int> remoteDocuments = {};
  final Set<String> assetLinks = {};
  final Set<String> assignments = {};
  final Set<String> compensatedAssignments = {};
  final Set<int> failedTicketIds = {};
  final Set<String> documentLinks = {};

  bool failAfterTicketCreateOnce = false;
  bool failAfterFirstAssetLinkOnce = false;
  bool failAfterDocumentUploadOnce = false;
  bool failAfterFirstAssignmentOnce = false;
  bool permanentValidationFailure = false;
  int? permanentAssignmentFailureAssetId;
  Duration createDelay = Duration.zero;
  int ticketCreateCount = 0;
  int assetLinkCreateCount = 0;
  int documentUploadCount = 0;
  int emailSendCount = 0;
  int assignmentMutationCount = 0;
  int ticketFindCount = 0;
  int documentFindCount = 0;
  int assetLinkRecoveryChecks = 0;
  int documentLinkRecoveryChecks = 0;
  int activeOperations = 0;
  int maximumActiveOperations = 0;
  Duration operationDelay = Duration.zero;

  Future<void> _trackOperation() async {
    activeOperations++;
    if (activeOperations > maximumActiveOperations) {
      maximumActiveOperations = activeOperations;
    }
    if (operationDelay > Duration.zero) {
      await Future<void>.delayed(operationDelay);
    }
    activeOperations--;
  }

  @override
  Future<void> validateAsset(
    ReceiptSyncAsset asset, {
    required int requesterUserId,
  }) async {
    await _trackOperation();
    if (permanentValidationFailure) {
      throw const ReceiptSyncException.permanent('Activo en conflicto.');
    }
  }

  @override
  Future<int?> findTicketByLocalUuid(String localUuid) async {
    ticketFindCount++;
    return remoteTickets[localUuid];
  }

  @override
  Future<int> createTicket(ReceiptSyncJob job) async {
    if (createDelay > Duration.zero) await Future<void>.delayed(createDelay);
    ticketCreateCount++;
    remoteTickets[job.localUuid] = 1001;
    if (failAfterTicketCreateOnce) {
      failAfterTicketCreateOnce = false;
      throw const ReceiptSyncException.retryable('Respuesta perdida.');
    }
    return 1001;
  }

  @override
  Future<void> ensureAssetLinked({
    required int ticketId,
    required ReceiptSyncAsset asset,
    bool verifyExisting = true,
  }) async {
    await _trackOperation();
    if (verifyExisting) assetLinkRecoveryChecks++;
    final key = '$ticketId:${asset.key}';
    if (assetLinks.add(key)) assetLinkCreateCount++;
    if (failAfterFirstAssetLinkOnce && assetLinks.length == 1) {
      failAfterFirstAssetLinkOnce = false;
      throw const ReceiptSyncException.retryable('Respuesta perdida.');
    }
  }

  @override
  Future<void> ensureAssetAssigned({
    required ReceiptSyncAsset asset,
    required int requesterUserId,
  }) async {
    await _trackOperation();
    if (asset.id == permanentAssignmentFailureAssetId) {
      throw const ReceiptSyncException.permanent(
        'Conflicto permanente durante la asignacion.',
      );
    }
    if (assignments.add('${asset.key}:$requesterUserId')) {
      assignmentMutationCount++;
    }
    if (failAfterFirstAssignmentOnce && assignments.length == 1) {
      failAfterFirstAssignmentOnce = false;
      throw const ReceiptSyncException.retryable('Respuesta perdida.');
    }
  }

  @override
  Future<void> compensateAssetAssignment({
    required ReceiptSyncAsset asset,
    required int requesterUserId,
  }) async {
    assignments.remove('${asset.key}:$requesterUserId');
    compensatedAssignments.add(asset.key);
  }

  @override
  Future<void> markTicketSyncFailed({
    required int ticketId,
    required String reason,
  }) async {
    failedTicketIds.add(ticketId);
  }

  @override
  Future<int?> findDocument({
    required String localUuid,
    required String sha256,
  }) async {
    documentFindCount++;
    return remoteDocuments['$localUuid:$sha256'];
  }

  @override
  Future<int> uploadDocument({
    required ReceiptSyncJob job,
    required ReceiptSyncDocument document,
  }) async {
    documentUploadCount++;
    remoteDocuments['${job.localUuid}:${document.sha256}'] = 2001;
    if (failAfterDocumentUploadOnce) {
      failAfterDocumentUploadOnce = false;
      throw const ReceiptSyncException.retryable('Respuesta perdida.');
    }
    return 2001;
  }

  @override
  Future<void> ensureDocumentLinked({
    required int documentId,
    required String itemType,
    required int itemId,
    bool verifyExisting = true,
  }) async {
    await _trackOperation();
    if (verifyExisting) documentLinkRecoveryChecks++;
    documentLinks.add('$documentId:$itemType#$itemId');
  }

  @override
  Future<void> sendEmail(ReceiptSyncJob job) async {
    emailSendCount++;
  }
}
