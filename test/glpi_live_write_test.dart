import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/database/app_database.dart';
import 'package:inventoryfront/models/glpi_models.dart';
import 'package:inventoryfront/services/app_secret_store.dart';
import 'package:inventoryfront/services/glpi_api_service.dart';
import 'package:inventoryfront/services/glpi_inventory_repository.dart';
import 'package:inventoryfront/services/glpi_lookup_repository.dart';
import 'package:inventoryfront/services/glpi_receipt_sync_gateway.dart';
import 'package:inventoryfront/services/glpi_users_repository.dart';
import 'package:inventoryfront/services/receipt_cancellation_service.dart';
import 'package:inventoryfront/services/receipt_history_repository.dart';
import 'package:inventoryfront/services/receipt_local_artifact_store.dart';
import 'package:inventoryfront/services/receipt_pdf_service.dart';
import 'package:inventoryfront/services/receipt_sync_engine.dart';
import 'package:inventoryfront/services/receipt_sync_models.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class _MemorySecretStore implements SecretStore {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<void> delete(String key) async => _values.remove(key);

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;
}

class _JsonFileStore implements ReceiptSyncStore {
  _JsonFileStore(this.file);

  final File file;

  @override
  Future<ReceiptSyncJob?> load(String localUuid) async {
    if (!await file.exists()) return null;
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map || decoded['localUuid'] != localUuid) return null;
    return ReceiptSyncJob.fromJson(Map<String, dynamic>.from(decoded));
  }

  @override
  Future<void> save(ReceiptSyncJob job) async {
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode(job.toJson()), flush: true);
  }
}

class _InstrumentedGateway implements ReceiptSyncGateway {
  _InstrumentedGateway(
    this.delegate, {
    this.failAfterTicketOnce = false,
    this.failBeforeDocumentOnce = false,
    this.failAfterFirstDocumentLinkOnce = false,
  });

  final ReceiptSyncGateway delegate;
  final Map<String, List<int>> timingsMs = <String, List<int>>{};
  bool failAfterTicketOnce;
  bool failBeforeDocumentOnce;
  bool failAfterFirstDocumentLinkOnce;
  int ticketCreateCalls = 0;
  int documentUploadCalls = 0;
  int documentLinkCalls = 0;

  Future<T> _timed<T>(String name, Future<T> Function() action) async {
    final stopwatch = Stopwatch()..start();
    try {
      return await action();
    } finally {
      stopwatch.stop();
      timingsMs
          .putIfAbsent(name, () => <int>[])
          .add(stopwatch.elapsedMilliseconds);
    }
  }

  @override
  Future<void> validateAsset(
    ReceiptSyncAsset asset, {
    required int requesterUserId,
  }) => _timed(
    'validateAsset',
    () => delegate.validateAsset(asset, requesterUserId: requesterUserId),
  );

  @override
  Future<int?> findTicketByLocalUuid(String localUuid) => _timed(
    'findTicketByLocalUuid',
    () => delegate.findTicketByLocalUuid(localUuid),
  );

  @override
  Future<int> createTicket(ReceiptSyncJob job) async {
    ticketCreateCalls++;
    final id = await _timed('createTicket', () => delegate.createTicket(job));
    if (failAfterTicketOnce) {
      failAfterTicketOnce = false;
      throw const ReceiptSyncException.retryable(
        'UAT: respuesta perdida despues de crear Ticket.',
      );
    }
    return id;
  }

  @override
  Future<void> ensureAssetLinked({
    required int ticketId,
    required ReceiptSyncAsset asset,
    bool verifyExisting = true,
  }) => _timed(
    'ensureAssetLinked',
    () => delegate.ensureAssetLinked(
      ticketId: ticketId,
      asset: asset,
      verifyExisting: verifyExisting,
    ),
  );

  @override
  Future<void> ensureAssetAssigned({
    required ReceiptSyncAsset asset,
    required int requesterUserId,
  }) => _timed(
    'ensureAssetAssigned',
    () => delegate.ensureAssetAssigned(
      asset: asset,
      requesterUserId: requesterUserId,
    ),
  );

  @override
  Future<void> compensateAssetAssignment({
    required ReceiptSyncAsset asset,
    required int requesterUserId,
  }) => delegate.compensateAssetAssignment(
    asset: asset,
    requesterUserId: requesterUserId,
  );

  @override
  Future<void> markTicketSyncFailed({
    required int ticketId,
    required String reason,
  }) => delegate.markTicketSyncFailed(ticketId: ticketId, reason: reason);

  @override
  Future<int?> findDocument({
    required String localUuid,
    required String sha256,
  }) => _timed(
    'findDocument',
    () => delegate.findDocument(localUuid: localUuid, sha256: sha256),
  );

  @override
  Future<int> uploadDocument({
    required ReceiptSyncJob job,
    required ReceiptSyncDocument document,
  }) async {
    documentUploadCalls++;
    if (failBeforeDocumentOnce) {
      failBeforeDocumentOnce = false;
      throw const ReceiptSyncException.retryable(
        'UAT: fallo controlado antes de crear Document.',
      );
    }
    return _timed(
      'uploadDocument',
      () => delegate.uploadDocument(job: job, document: document),
    );
  }

  @override
  Future<void> ensureDocumentLinked({
    required int documentId,
    required String itemType,
    required int itemId,
    bool verifyExisting = true,
  }) async {
    documentLinkCalls++;
    await _timed(
      'ensureDocumentLinked',
      () => delegate.ensureDocumentLinked(
        documentId: documentId,
        itemType: itemType,
        itemId: itemId,
        verifyExisting: verifyExisting,
      ),
    );
    if (failAfterFirstDocumentLinkOnce) {
      failAfterFirstDocumentLinkOnce = false;
      throw const ReceiptSyncException.retryable(
        'UAT: respuesta perdida despues del primer Document_Item.',
      );
    }
  }

  @override
  Future<void> sendEmail(ReceiptSyncJob job) => delegate.sendEmail(job);
}

Future<Uint8List> _signaturePng(
  int width,
  int height, {
  required int phase,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final paint = ui.Paint()
    ..color = ui.Color(0xff153a66 + 0x000a0a0a * phase)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = (width < height ? width : height) / 18
    ..strokeCap = ui.StrokeCap.round;
  final path = ui.Path()..moveTo(width * 0.08, height * 0.62);
  for (var index = 1; index <= 6; index++) {
    final x = width * (0.08 + index * 0.135);
    final y = height * (index.isEven ? 0.28 : 0.72);
    path.quadraticBezierTo(x - width * 0.05, height * 0.5, x, y);
  }
  canvas.drawPath(path, paint);
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  if (data == null) throw StateError('No fue posible crear la firma UAT.');
  return data.buffer.asUint8List();
}

void main() {
  // Construct network clients before flutter_test installs its HTTP override.
  final liveHttpClient = http.Client();
  final liveApiService = GlpiApiService.instance;
  TestWidgetsFlutterBinding.ensureInitialized();

  final environment = Platform.environment;
  final enabled = environment['GLPI_E2E_WRITE_RUN'] == '1';

  test(
    'GLPI UAT write flow through the current Flutter implementation',
    () async {
      final endpoint = environment['GLPI_E2E_ENDPOINT']?.trim() ?? '';
      final username = environment['GLPI_E2E_USERNAME']?.trim() ?? '';
      final password = environment['GLPI_E2E_PASSWORD'] ?? '';
      final appToken = environment['GLPI_E2E_APP_TOKEN'] ?? '';
      final reportPath = environment['GLPI_E2E_WRITE_REPORT']?.trim() ?? '';

      expect(endpoint, isNotEmpty, reason: 'Missing GLPI_E2E_ENDPOINT');
      expect(username, isNotEmpty, reason: 'Missing GLPI_E2E_USERNAME');
      expect(password, isNotEmpty, reason: 'Missing GLPI_E2E_PASSWORD');
      expect(appToken, isNotEmpty, reason: 'Missing GLPI_E2E_APP_TOKEN');

      SharedPreferences.setMockInitialValues(<String, Object>{});
      AppSecretStore.instance = _MemorySecretStore();
      final api = liveApiService;
      api.config.value = GlpiConfig.defaults().copyWith(
        serverUrl: endpoint,
        appToken: appToken,
        userToken: '',
        lastLoginName: username,
      );

      final now = DateTime.now().toUtc();
      final runId = now
          .toIso8601String()
          .replaceAll(RegExp('[^0-9]'), '')
          .substring(0, 17);
      final prefix = 'UAT_$runId';
      final report = <String, Object?>{
        'source': 'flutter-current-write-implementation',
        'generatedAt': now.toIso8601String(),
        'runPrefix': prefix,
        'endpoint': endpoint,
        'fixtures': <String, Object?>{},
        'checks': <String, Object?>{},
        'timingsMs': <String, Object?>{},
      };
      final fixtures = report['fixtures']! as Map<String, Object?>;
      final checks = report['checks']! as Map<String, Object?>;
      final timings = report['timingsMs']! as Map<String, Object?>;
      Object? liveFailure;
      StackTrace? liveStackTrace;
      Directory? tempDirectory;

      Future<T> timed<T>(String name, Future<T> Function() action) async {
        final stopwatch = Stopwatch()..start();
        try {
          return await action();
        } finally {
          stopwatch.stop();
          timings[name] = stopwatch.elapsedMilliseconds;
        }
      }

      int idOf(Map<String, dynamic> item) =>
          int.tryParse((item['id'] ?? item['2'])?.toString() ?? '') ?? 0;

      Future<Map<String, Object?>> audit(String itemType, int itemId) async {
        try {
          final logs = await timed(
            'history$itemType$itemId',
            () => api.getChildItems(
              itemType: itemType,
              id: itemId,
              relation: 'Log',
              start: 0,
              end: 199,
            ),
          );
          final actorSeen = logs.any(
            (log) => log.values.any(
              (value) => value.toString().toLowerCase().contains(
                username.toLowerCase(),
              ),
            ),
          );
          final dateSeen = logs.any(
            (log) => log.keys.any(
              (key) => key.toString().toLowerCase().contains('date'),
            ),
          );
          return <String, Object?>{
            'status': 'API_OK',
            'count': logs.length,
            'actorSeen': actorSeen,
            'dateFieldSeen': dateSeen,
          };
        } on Object catch (error) {
          return <String, Object?>{
            'status': 'API_NOT_AVAILABLE',
            'errorType': error.runtimeType.toString(),
          };
        }
      }

      ReceiptSyncJob buildJob({
        required String localUuid,
        required String folio,
        required int userId,
        required String userName,
        required int locationId,
        required List<ReceiptSyncAsset> assets,
        required ReceiptSyncDocument document,
      }) {
        final captureTime = DateTime.now().toUtc();
        final content = <String>[
          '[RESGUARDO]',
          'Codigo: $folio',
          'Usuario: $userName',
          'Tipo de movimiento: Asignacion',
          'Tipo de prestamo: Interno',
          'Ubicacion: UAT_LOCATION_001_$runId',
          'Departamento: Tecnologias de Informacion',
          'Puesto: Tecnico de operacion',
          'Sede: Mexico',
          'Empresa: UAT',
          'Aprobado por: $username',
          'Fecha devolucion: ',
          'Observaciones: Prueba UAT con acentos: \u00e1 \u00e9 \u00ed \u00f3 \u00fa, \u00f1, \u00d1, \u00bf y \u00a1.',
          'Estatus de firma: Firmado',
          'Estatus de resguardo: Activo',
          'Location ID: $locationId',
          'Activos: ${assets.map((asset) => asset.name).join(', ')}',
        ].join('\n');
        return ReceiptSyncJob(
          localUuid: localUuid,
          code: folio,
          ticketInput: <String, dynamic>{
            'name': '$folio | $userName | ${assets.length} activo(s)',
            'content': content,
            'status': 1,
            'urgency': 3,
            'impact': 3,
            'priority': 3,
            'type': 1,
            '_users_id_requester': userId,
          },
          requesterUserId: userId,
          requesterName: userName,
          assets: assets,
          fieldTimestamp: captureTime,
          createdAt: captureTime,
          updatedAt: captureTime,
          document: document,
        );
      }

      try {
        final session = await timed(
          'initSession',
          () => api.connectWithCredentials(
            serverUrl: endpoint,
            login: username,
            password: password,
          ),
        );
        expect(session.profileName.toLowerCase(), contains('super-admin'));
        checks['authenticatedAsSuperAdmin'] = true;

        final locationName = 'UAT_LOCATION_001_$runId';
        final stateName = 'UAT_STATE_001_$runId';
        final userLogin = 'UAT_USER_001_$runId';
        final userEmail = 'uat.user.$runId@example.test';
        final secureRandom = Random.secure();
        final randomPasswordBody = List.generate(
          28,
          (_) => secureRandom.nextInt(36).toRadixString(36),
        ).join();
        final limitedPassword = 'Uat!${randomPasswordBody}A9#';
        final locationId = await timed(
          'createLocation',
          () => api.createItem('Location', <String, dynamic>{
            'name': locationName,
            'entities_id': 0,
            'is_recursive': 0,
            'comment': 'UAT fixture $runId',
          }),
        );
        fixtures['location'] = <String, Object?>{
          'id': locationId,
          'name': locationName,
        };

        int? stateId;
        try {
          stateId = await timed(
            'createState',
            () => api.createItem('State', <String, dynamic>{
              'name': stateName,
              'comment': 'UAT fixture $runId',
            }),
          );
          fixtures['state'] = <String, Object?>{
            'id': stateId,
            'name': stateName,
          };
        } on Object catch (error) {
          fixtures['state'] = <String, Object?>{
            'status': 'NOT_SUPPORTED',
            'errorType': error.runtimeType.toString(),
          };
        }

        Future<int> createCatalog(String itemType, String name) => timed(
          'create$itemType',
          () => api.createItem(itemType, <String, dynamic>{
            'name': name,
            'comment': 'UAT catalog fixture $runId',
          }),
        );

        final entityName = 'UAT_ENTITY_001_$runId';
        final manufacturerName = 'UAT_MANUFACTURER_001_$runId';
        final computerModelName = 'UAT_COMPUTER_MODEL_001_$runId';
        final entityId = await timed(
          'createEntity',
          () => api.createItem('Entity', <String, dynamic>{
            'name': entityName,
            'entities_id': 0,
            'comment': 'UAT catalog fixture $runId',
          }),
        );
        final manufacturerId = await createCatalog(
          'Manufacturer',
          manufacturerName,
        );
        final computerModelId = await createCatalog(
          'ComputerModel',
          computerModelName,
        );
        final extraModels = <String, int>{};
        for (final itemType in const [
          'MonitorModel',
          'PrinterModel',
          'PeripheralModel',
          'PhoneModel',
          'NetworkEquipmentModel',
        ]) {
          extraModels[itemType] = await createCatalog(
            itemType,
            'UAT_${itemType.toUpperCase()}_$runId',
          );
        }
        fixtures['catalogs'] = <String, Object?>{
          'Entity': entityId,
          'Manufacturer': manufacturerId,
          'ComputerModel': computerModelId,
          ...extraModels,
        };

        final catalogDatabase = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(catalogDatabase.close);
        final liveLookups = GlpiLookupRepository.forTesting(
          database: catalogDatabase,
          fetcher: (itemType) => api.listItems(
            itemType,
            start: 0,
            end: 300,
            expandDropdowns: false,
          ),
        );
        final liveCatalogs = await timed(
          'catalogGlpiToDrift',
          () => Future.wait([
            liveLookups.fetchLocations(forceRefresh: true),
            liveLookups.fetchStates(forceRefresh: true),
            liveLookups.fetchManufacturers(forceRefresh: true),
            liveLookups.fetchComputerModels(forceRefresh: true),
            liveLookups.fetchEntities(forceRefresh: true),
          ]),
        );
        expect(liveCatalogs[0].any((item) => item.id == locationId), isTrue);
        if (stateId != null) {
          expect(liveCatalogs[1].any((item) => item.id == stateId), isTrue);
        }
        expect(
          liveCatalogs[2].any((item) => item.id == manufacturerId),
          isTrue,
        );
        expect(
          liveCatalogs[3].any((item) => item.id == computerModelId),
          isTrue,
        );
        expect(liveCatalogs[4].any((item) => item.id == entityId), isTrue);
        final offlineLookups = GlpiLookupRepository.forTesting(
          database: catalogDatabase,
          fetcher: (_) =>
              throw StateError('HTTP deshabilitado para UAT offline'),
        );
        final offlineCatalogs = await timed(
          'catalogDriftOfflineRead',
          () => Future.wait([
            offlineLookups.fetchLocations(),
            offlineLookups.fetchStates(),
            offlineLookups.fetchManufacturers(),
            offlineLookups.fetchComputerModels(),
            offlineLookups.fetchEntities(),
          ]),
        );
        expect(
          offlineCatalogs.map((items) => items.isNotEmpty),
          everyElement(isTrue),
        );
        checks['catalogGlpiDriftOfflineCycle'] = true;

        final userId = await timed(
          'createUser',
          () => api.createItem('User', <String, dynamic>{
            'name': userLogin,
            'firstname': 'UAT',
            'realname': 'Usuario 001',
            'registration_number': 'UAT-COL-$runId',
            'email': userEmail,
            'password': limitedPassword,
            'password2': limitedPassword,
            'locations_id': locationId,
            'is_active': 1,
            'comment': 'UAT fixture $runId',
          }),
        );
        final createdUser = await timed(
          'getCreatedUser',
          () => api.getItem('User', userId),
        );
        expect(createdUser['name'], userLogin);
        await timed(
          'updateUser',
          () => api.updateItem('User', userId, <String, dynamic>{
            'realname': 'Usuario 001 Editado',
            'comment': 'UAT fixture editada $runId',
          }),
        );
        final editedUser = await timed(
          'getEditedUser',
          () => api.getItem('User', userId),
        );
        expect(editedUser['realname'], 'Usuario 001 Editado');
        final profiles = await api.listItems(
          'Profile',
          start: 0,
          end: 99,
          expandDropdowns: false,
        );
        final limitedProfile = profiles
            .cast<Map<String, dynamic>?>()
            .firstWhere((profile) {
              final name = profile?['name']?.toString().toLowerCase() ?? '';
              return name.contains('self-service') ||
                  name.contains('self service') ||
                  name.contains('autoservicio');
            }, orElse: () => null);
        expect(
          limitedProfile,
          isNotNull,
          reason: 'GLPI UAT necesita un perfil limitado Self-Service.',
        );
        final limitedProfileId = idOf(limitedProfile!);
        final existingProfiles = await api.getChildItems(
          itemType: 'User',
          id: userId,
          relation: 'Profile_User',
          start: 0,
          end: 99,
          expandDropdowns: false,
        );
        if (!existingProfiles.any(
          (row) =>
              int.tryParse(row['profiles_id']?.toString() ?? '') ==
              limitedProfileId,
        )) {
          await api.createItem('Profile_User', <String, dynamic>{
            'users_id': userId,
            'profiles_id': limitedProfileId,
            'entities_id': 0,
            'is_recursive': 0,
            'is_dynamic': 0,
          });
        }
        final userDetail = await timed(
          'userDetailComplete',
          () => GlpiUsersRepository.instance.fetchUserDetail(
            userId,
            fallback: GlpiUserRecord.fromMap(createdUser),
          ),
        );
        expect(userDetail.login, userLogin);
        expect(userDetail.email, userEmail);
        expect(userDetail.location, isNotEmpty);
        expect(userDetail.entity, isNotEmpty);
        final userSearches = <String, String>{
          'name': 'Usuario 001 Editado',
          'login': userLogin,
          'email': userEmail,
          'location': locationName,
        };
        for (final entry in userSearches.entries) {
          final results = await timed(
            'searchUserBy${entry.key}',
            () => GlpiUsersRepository.instance.searchUsers(
              entry.value,
              limit: 20,
            ),
          );
          expect(
            results.any((user) => user.id == userId),
            isTrue,
            reason: 'No se encontro User $userId por ${entry.key}.',
          );
        }
        fixtures['user'] = <String, Object?>{
          'id': userId,
          'login': userLogin,
          'created': true,
          'edited': true,
        };

        Future<int> createAsset(
          String itemType,
          String name,
          String serial,
          String inventoryNumber,
        ) => timed(
          'create$itemType$name',
          () => api.createItem(itemType, <String, dynamic>{
            'name': name,
            'serial': serial,
            'otherserial': inventoryNumber,
            'entities_id': 0,
            'comment': 'UAT fixture $runId',
          }),
        );

        final pc1Name = 'UAT_PC_001_$runId';
        final pc2Name = 'UAT_PC_002_$runId';
        final monitorName = 'UAT_MONITOR_001_$runId';
        final pc1Id = await createAsset(
          'Computer',
          pc1Name,
          'UAT-SER-PC1-$runId',
          'UAT-INV-PC1-$runId',
        );
        final pc2Id = await createAsset(
          'Computer',
          pc2Name,
          'UAT-SER-PC2-$runId',
          'UAT-INV-PC2-$runId',
        );
        final monitorId = await createAsset(
          'Monitor',
          monitorName,
          'UAT-SER-MON-$runId',
          'UAT-INV-MON-$runId',
        );

        await timed(
          'updateComputerLocation',
          () => api.updateItem('Computer', pc1Id, <String, dynamic>{
            'locations_id': locationId,
          }),
        );
        if (stateId != null) {
          await timed(
            'updateComputerState',
            () => api.updateItem('Computer', pc1Id, <String, dynamic>{
              'states_id': stateId,
            }),
          );
        }
        await timed(
          'assignComputerUser',
          () => api.updateItem('Computer', pc1Id, <String, dynamic>{
            'users_id': userId,
          }),
        );
        await timed(
          'updateSecondComputer',
          () => api.updateItem('Computer', pc2Id, <String, dynamic>{
            'locations_id': locationId,
            'states_id': ?stateId,
          }),
        );
        await timed(
          'updateMonitor',
          () => api.updateItem('Monitor', monitorId, <String, dynamic>{
            'locations_id': locationId,
            'states_id': ?stateId,
          }),
        );
        final pc1 = await api.getItem(
          'Computer',
          pc1Id,
          expandDropdowns: false,
        );
        expect(idOf(pc1), pc1Id);
        expect(int.tryParse(pc1['users_id']?.toString() ?? ''), userId);
        final completeAsset = await timed(
          'assetDetailComplete',
          () => GlpiInventoryRepository.instance.fetchAssetDetail(
            'Computer',
            pc1Id,
            fallback: InventoryAsset.fromMap(pc1, itemType: 'Computer'),
          ),
        );
        expect(completeAsset.name, pc1Name);
        expect(completeAsset.serial, 'UAT-SER-PC1-$runId');
        expect(completeAsset.inventoryNumber, 'UAT-INV-PC1-$runId');
        expect(completeAsset.location, isNotEmpty);
        expect(completeAsset.ownerId, userId);
        expect(completeAsset.entity, isNotEmpty);
        for (final entry in <int, String>{
          1: pc1Name,
          4: 'UAT-SER-PC1-$runId',
          5: 'UAT-INV-PC1-$runId',
          7: locationName,
        }.entries) {
          final results = await timed(
            'searchAssetField${entry.key}',
            () => api.searchItemsByCriteria(
              'Computer',
              fieldId: entry.key,
              value: entry.value,
              start: 0,
              end: 19,
            ),
          );
          expect(
            results.any((row) => idOf(row) == pc1Id),
            isTrue,
            reason: 'No se encontro Computer $pc1Id por campo ${entry.key}.',
          );
        }
        fixtures['assets'] = <Map<String, Object?>>[
          <String, Object?>{
            'itemType': 'Computer',
            'id': pc1Id,
            'name': pc1Name,
          },
          <String, Object?>{
            'itemType': 'Computer',
            'id': pc2Id,
            'name': pc2Name,
          },
          <String, Object?>{
            'itemType': 'Monitor',
            'id': monitorId,
            'name': monitorName,
          },
        ];

        tempDirectory = await Directory.systemTemp.createTemp('inventory_uat_');
        final responsibleSignature = await _signaturePng(80, 40, phase: 0);
        final elaboratedSignature = await _signaturePng(900, 450, phase: 1);
        final approvedSignature = await _signaturePng(220, 760, phase: 2);
        final folio = 'UAT-$runId-MAIN';
        final pdfBytes = await timed(
          'generatePdf',
          () => ReceiptPdfService().generateReceiptPdf(
            receiptData: <String, String>{
              'folio': folio,
              'employeeName': 'UAT Usuario \u00d1and\u00fa',
              'employeeNumber': 'UAT-COL-$runId',
              'position': 'T\u00e9cnico de operaci\u00f3n',
              'movementType': 'Asignaci\u00f3n',
              'department': 'Tecnolog\u00edas de Informaci\u00f3n',
              'receiptDate': now.toIso8601String(),
              'division': 'Divisi\u00f3n M\u00e9xico',
              'returnDate': '',
              'company': 'Compa\u00f1\u00eda UAT',
              'loanType': 'Interno',
              'site': 'M\u00e9xico',
              'observations':
                  '\u00bfPrueba con \u00e1 \u00e9 \u00ed \u00f3 \u00fa, \u00f1, \u00d1 y \u00a1Unicode!',
              'preparedBy': username,
              'approvedBy': username,
            },
            detailRows: <Map<String, String>>[
              <String, String>{
                'cantidad': '1',
                'descripcion': pc1Name,
                'serie': 'UAT-SER-PC1-$runId',
                'interno': 'UAT-INV-PC1-$runId',
                'estatus': 'En uso',
                'devolucion': '',
                'observaciones': 'Equipo UAT',
              },
              <String, String>{
                'cantidad': '1',
                'descripcion': pc2Name,
                'serie': 'UAT-SER-PC2-$runId',
                'interno': 'UAT-INV-PC2-$runId',
                'estatus': 'En uso',
                'devolucion': '',
                'observaciones': 'Equipo UAT',
              },
            ],
            responsibleSignature: responsibleSignature,
            elaboratedSignature: elaboratedSignature,
            approvedSignature: approvedSignature,
            qrPayload: folio,
          ),
        );
        expect(String.fromCharCodes(pdfBytes.take(4)), '%PDF');
        final mainUuid = 'uat-$runId-main';
        final artifacts = ReceiptLocalArtifactStore(
          rootDirectory: tempDirectory,
        );
        final document = await artifacts.persist(
          localUuid: mainUuid,
          filename: '$folio.pdf',
          pdfBytes: pdfBytes,
          signatures: <String, Uint8List>{
            'responsable': responsibleSignature,
            'elaboro': elaboratedSignature,
            'aprobo': approvedSignature,
          },
        );
        final syncAssets = <ReceiptSyncAsset>[
          ReceiptSyncAsset(
            itemType: 'Computer',
            id: pc1Id,
            name: pc1Name,
            originalOwnerId: userId,
            originalOwnerName: userLogin,
          ),
          ReceiptSyncAsset(
            itemType: 'Computer',
            id: pc2Id,
            name: pc2Name,
            originalOwnerId: 0,
          ),
        ];
        final mainJob = buildJob(
          localUuid: mainUuid,
          folio: folio,
          userId: userId,
          userName: userLogin,
          locationId: locationId,
          assets: syncAssets,
          document: document,
        );
        final mainStoreFile = File('${tempDirectory.path}/main-job.json');
        final mainStore = _JsonFileStore(mainStoreFile);
        await mainStore.save(mainJob);
        final mainGateway = _InstrumentedGateway(
          GlpiReceiptSyncGateway(api: api),
        );
        final synchronized = await timed(
          'syncMainReceipt',
          () => ReceiptSyncEngine(
            store: mainStore,
            gateway: mainGateway,
          ).run(mainUuid, ignoreBackoff: true),
        );
        expect(synchronized.stage, ReceiptSyncStage.completed);
        expect(synchronized.remoteTicketId, isNotNull);
        expect(synchronized.remoteDocumentId, isNotNull);
        final ticketId = synchronized.remoteTicketId!;
        final documentId = synchronized.remoteDocumentId!;
        fixtures['mainReceipt'] = <String, Object?>{
          'folio': folio,
          'localUuid': mainUuid,
          'ticketId': ticketId,
          'documentId': documentId,
          'stage': synchronized.stage.storageValue,
        };
        timings['mainGateway'] = mainGateway.timingsMs;

        final itemTicketLinks = await api.getChildItems(
          itemType: 'Ticket',
          id: ticketId,
          relation: 'Item_Ticket',
          expandDropdowns: false,
        );
        final linkedAssets = itemTicketLinks
            .where(
              (link) =>
                  link['itemtype']?.toString() == 'Computer' &&
                  <int>{
                    pc1Id,
                    pc2Id,
                  }.contains(int.tryParse(link['items_id']?.toString() ?? '')),
            )
            .toList();
        expect(linkedAssets, hasLength(2));

        final requesterLinks = await api.getChildItems(
          itemType: 'User',
          id: userId,
          relation: 'Ticket_User',
          expandDropdowns: false,
        );
        final requesterMatches = requesterLinks.where(
          (link) =>
              int.tryParse(link['tickets_id']?.toString() ?? '') == ticketId,
        );
        expect(requesterMatches, hasLength(1));
        checks['ticketUserRequesterRelation'] = <String, Object?>{
          'count': requesterMatches.length,
          'idempotent': requesterMatches.length == 1,
        };

        final targets = <(String, int)>[
          ('Ticket', ticketId),
          ('User', userId),
          ('Computer', pc1Id),
          ('Computer', pc2Id),
        ];
        final documentAssociations = <String, int>{};
        final allDocumentLinks = await api.getChildItems(
          itemType: 'Document',
          id: documentId,
          relation: 'Document_Item',
          expandDropdowns: false,
        );
        for (final target in targets) {
          final count = allDocumentLinks
              .where(
                (link) =>
                    int.tryParse(link['documents_id']?.toString() ?? '') ==
                        documentId &&
                    link['itemtype']?.toString() == target.$1 &&
                    int.tryParse(link['items_id']?.toString() ?? '') ==
                        target.$2,
              )
              .length;
          documentAssociations['${target.$1}#${target.$2}'] = count;
          expect(count, 1);
        }
        checks['documentItemAssociations'] = documentAssociations;

        final remotePdf = await timed(
          'downloadDocument',
          () => api.downloadDocumentBytes(documentId),
        );
        final localHash = sha256.convert(pdfBytes).toString();
        final remoteHash = sha256.convert(remotePdf).toString();
        expect(remoteHash, localHash);
        expect(remotePdf, orderedEquals(pdfBytes));
        checks['pdf'] = <String, Object?>{
          'validHeader': String.fromCharCodes(remotePdf.take(4)) == '%PDF',
          'byteLength': remotePdf.length,
          'localSha256': localHash,
          'remoteSha256': remoteHash,
          'hashMatches': remoteHash == localHash,
          'threeSignatureChecksumsPersisted':
              document.signatureSha256.length == 3,
          'unicodeFixtureGenerated': true,
        };

        final historySource = GlpiReceiptHistoryRemoteDataSource(api: api);
        final userHistory = await timed(
          'userReceiptHistory',
          () => historySource.ticketsForUser(userId: userId, start: 0, end: 19),
        );
        final pc1History = await timed(
          'asset1ReceiptHistory',
          () => historySource.ticketsForAsset(
            itemType: 'Computer',
            assetId: pc1Id,
            start: 0,
            end: 19,
          ),
        );
        final pc2History = await timed(
          'asset2ReceiptHistory',
          () => historySource.ticketsForAsset(
            itemType: 'Computer',
            assetId: pc2Id,
            start: 0,
            end: 19,
          ),
        );
        expect(userHistory.any((ticket) => ticket.id == ticketId), isTrue);
        expect(pc1History.any((ticket) => ticket.id == ticketId), isTrue);
        expect(pc2History.any((ticket) => ticket.id == ticketId), isTrue);
        checks['histories'] = <String, Object?>{
          'userContainsTicket': userHistory.any((item) => item.id == ticketId),
          'asset1ContainsTicket': pc1History.any((item) => item.id == ticketId),
          'asset2ContainsTicket': pc2History.any((item) => item.id == ticketId),
          'documentDownloadValidated': true,
        };

        expect(
          () => const ReceiptCancellationService().buildContent(
            originalContent: '',
            folio: folio,
            reason: ' ',
            actor: username,
            cancelledAt: DateTime.now(),
            assetOwnerSnapshots: const <String>[],
          ),
          throwsArgumentError,
        );
        final ticketMap = await api.getItem('Ticket', ticketId);
        final ownerSnapshots = await Future.wait(
          syncAssets.map((asset) async {
            final raw = await api.getItem(
              asset.itemType,
              asset.id,
              expandDropdowns: false,
            );
            return '${asset.itemType}#${asset.id}=${raw['users_id'] ?? 0}';
          }),
        );
        final cancellationContent = const ReceiptCancellationService()
            .buildContent(
              originalContent: ticketMap['content']?.toString() ?? '',
              folio: folio,
              reason: 'UAT: cancelacion controlada',
              actor: username,
              cancelledAt: DateTime.now().toUtc(),
              assetOwnerSnapshots: ownerSnapshots,
            );
        await timed(
          'cancelReceipt',
          () => api.updateItem('Ticket', ticketId, <String, dynamic>{
            'name': '[CANCELADO] ${ticketMap['name'] ?? folio}',
            'content': cancellationContent,
            'status': 5,
            'urgency': 3,
            'impact': 3,
            'priority': 3,
          }),
        );
        final cancelledTicket = await api.getItem('Ticket', ticketId);
        final cancelledContent = cancelledTicket['content']?.toString() ?? '';
        expect(cancelledTicket['name']?.toString(), startsWith('[CANCELADO]'));
        expect(cancelledContent, contains('[ANULACION]'));
        expect(cancelledContent, contains('UAT: cancelacion controlada'));
        expect(cancelledContent, contains(username));
        final remotePdfAfterCancel = await api.downloadDocumentBytes(
          documentId,
        );
        expect(sha256.convert(remotePdfAfterCancel).toString(), localHash);
        final linksAfterCancel = await api.getChildItems(
          itemType: 'Document',
          id: documentId,
          relation: 'Document_Item',
          expandDropdowns: false,
        );
        for (final target in targets) {
          expect(
            linksAfterCancel.where(
              (link) =>
                  int.tryParse(link['documents_id']?.toString() ?? '') ==
                      documentId &&
                  link['itemtype']?.toString() == target.$1 &&
                  int.tryParse(link['items_id']?.toString() ?? '') == target.$2,
            ),
            hasLength(1),
          );
        }
        checks['cancellation'] = <String, Object?>{
          'reasonRequired': true,
          'ticketPreserved': idOf(cancelledTicket) == ticketId,
          'documentPreserved': true,
          'associationsPreserved': true,
          'actorRecorded': cancelledContent.contains(username),
          'timestampRecorded': cancelledContent.contains(
            'Fecha/hora de anulacion:',
          ),
          'deleteUsed': false,
        };

        final offlineUuid = 'uat-$runId-offline';
        final offlineFolio = 'UAT-$runId-OFFLINE';
        final offlinePdf = await ReceiptPdfService().generateReceiptPdf(
          receiptData: <String, String>{
            'folio': offlineFolio,
            'employeeName': userLogin,
            'receiptDate': now.toIso8601String(),
            'observations': 'UAT offline durable',
          },
          detailRows: <Map<String, String>>[
            <String, String>{'cantidad': '1', 'descripcion': pc1Name},
          ],
          responsibleSignature: responsibleSignature,
        );
        final offlineDocument = await artifacts.persist(
          localUuid: offlineUuid,
          filename: '$offlineFolio.pdf',
          pdfBytes: offlinePdf,
          signatures: <String, Uint8List>{'responsable': responsibleSignature},
        );
        final offlineJob = buildJob(
          localUuid: offlineUuid,
          folio: offlineFolio,
          userId: userId,
          userName: userLogin,
          locationId: locationId,
          assets: <ReceiptSyncAsset>[syncAssets.first],
          document: offlineDocument,
        );
        final offlineStoreFile = File('${tempDirectory.path}/offline-job.json');
        await _JsonFileStore(offlineStoreFile).save(offlineJob);
        final persistedBeforeRestart = await _JsonFileStore(
          offlineStoreFile,
        ).load(offlineUuid);
        expect(persistedBeforeRestart, isNotNull);
        expect(persistedBeforeRestart!.document!.sha256, isNotEmpty);

        final faultGateway = _InstrumentedGateway(
          GlpiReceiptSyncGateway(api: api),
          failAfterTicketOnce: true,
          failBeforeDocumentOnce: true,
          failAfterFirstDocumentLinkOnce: true,
        );
        final firstEngine = ReceiptSyncEngine(
          store: _JsonFileStore(offlineStoreFile),
          gateway: faultGateway,
        );
        final doubleTapResults = await Future.wait(<Future<ReceiptSyncJob>>[
          firstEngine.run(offlineUuid, ignoreBackoff: true),
          firstEngine.run(offlineUuid, ignoreBackoff: true),
        ]);
        expect(
          doubleTapResults.every(
            (job) => job.stage == ReceiptSyncStage.failedRetryable,
          ),
          isTrue,
        );
        final stages = <String>[doubleTapResults.first.stage.storageValue];
        ReceiptSyncJob resumed = doubleTapResults.first;
        for (var attempt = 0; attempt < 5; attempt++) {
          final restartedEngine = ReceiptSyncEngine(
            store: _JsonFileStore(offlineStoreFile),
            gateway: faultGateway,
          );
          resumed = await restartedEngine.run(offlineUuid, ignoreBackoff: true);
          stages.add(resumed.stage.storageValue);
          if (resumed.stage == ReceiptSyncStage.completed) break;
        }
        expect(resumed.stage, ReceiptSyncStage.completed);
        expect(resumed.remoteTicketId, isNotNull);
        expect(resumed.remoteDocumentId, isNotNull);
        final repeated = await ReceiptSyncEngine(
          store: _JsonFileStore(offlineStoreFile),
          gateway: faultGateway,
        ).run(offlineUuid, ignoreBackoff: true);
        expect(repeated.remoteTicketId, resumed.remoteTicketId);
        expect(repeated.remoteDocumentId, resumed.remoteDocumentId);

        final ticketSearch = await api.searchItemsByCriteria(
          'Ticket',
          fieldId: 1,
          value: offlineUuid,
          start: 0,
          end: 19,
        );
        final matchingTicketIds = ticketSearch
            .where(
              (item) => item.values.any(
                (value) => value.toString().contains(offlineUuid),
              ),
            )
            .map((item) => int.tryParse((item['id'] ?? item['2']).toString()))
            .whereType<int>()
            .toSet();
        final documentSearch = await api.searchItemsByCriteria(
          'Document',
          fieldId: 1,
          value: offlineUuid,
          start: 0,
          end: 19,
        );
        final matchingDocumentIds = documentSearch
            .where(
              (item) => item.values.any(
                (value) => value.toString().contains(offlineUuid),
              ),
            )
            .map((item) => int.tryParse((item['id'] ?? item['2']).toString()))
            .whereType<int>()
            .toSet();
        final remoteOfflineTicket = await api.getItem(
          'Ticket',
          resumed.remoteTicketId!,
          expandDropdowns: false,
        );
        final remoteOfflineDocument = await api.getItem(
          'Document',
          resumed.remoteDocumentId!,
          expandDropdowns: false,
        );
        expect(remoteOfflineTicket['name']?.toString(), contains(offlineUuid));
        expect(
          <String>[
            remoteOfflineDocument['name']?.toString() ?? '',
            remoteOfflineDocument['comment']?.toString() ?? '',
          ].join(' '),
          contains(offlineUuid),
        );
        checks['offlineAndRetries'] = <String, Object?>{
          'persistedBeforeRestart': true,
          'pdfAndSignaturePersisted': true,
          'stages': stages,
          'doubleTapJoined': faultGateway.ticketCreateCalls == 1,
          'ticketCreateCalls': faultGateway.ticketCreateCalls,
          'documentUploadCalls': faultGateway.documentUploadCalls,
          'documentLinkCalls': faultGateway.documentLinkCalls,
          'searchTicketCandidates': matchingTicketIds.length,
          'searchDocumentCandidates': matchingDocumentIds.length,
          'remoteTicketRecoveredByStableId': true,
          'remoteDocumentRecoveredByStableId': true,
          'exactCountsRequireDatabaseVerification': true,
          'completedAfterRestart': true,
          'repeatedCompletedJobHasSameIds': true,
          'controlledFailures': <String>[
            'lost_ticket_response',
            'document_create_failed_before_effect',
            'lost_first_document_item_response',
          ],
        };
        timings['faultGateway'] = faultGateway.timingsMs;
        fixtures['offlineReceipt'] = <String, Object?>{
          'folio': offlineFolio,
          'localUuid': offlineUuid,
          'ticketId': resumed.remoteTicketId,
          'documentId': resumed.remoteDocumentId,
        };

        checks['nativeAuditApi'] = <String, Object?>{
          'user': await audit('User', userId),
          'computer1': await audit('Computer', pc1Id),
          'computer2': await audit('Computer', pc2Id),
          'monitor': await audit('Monitor', monitorId),
          'ticket': await audit('Ticket', ticketId),
          'document': await audit('Document', documentId),
        };

        await timed('switchToLimitedUser', api.disconnect);
        final limitedSession = await timed(
          'limitedUserLogin',
          () => api.connectWithCredentials(
            serverUrl: endpoint,
            login: userLogin,
            password: limitedPassword,
          ),
        );
        expect(limitedSession.isSuperAdmin, isFalse);
        expect(limitedSession.canManageUsers, isFalse);
        final permittedAssets = await timed(
          'limitedAllowedAssetRead',
          () => api.listItems('Computer', start: 0, end: 9),
        );
        var deniedProfileAdministration = false;
        try {
          await api.listItems('Profile', start: 0, end: 9);
        } on GlpiApiException catch (error) {
          deniedProfileAdministration = error.statusCode == 403;
        }
        expect(deniedProfileAdministration, isTrue);
        checks['limitedProfile'] = <String, Object?>{
          'userId': userId,
          'profileId': limitedProfileId,
          'profileName': limitedSession.profileName,
          'entityId': limitedSession.activeEntityId,
          'canManageAssets': limitedSession.canManageAssets,
          'canManageReceipts': limitedSession.canManageReceipts,
          'canManageUsers': limitedSession.canManageUsers,
          'allowedAssetReadCount': permittedAssets.length,
          'deniedProfileAdministration': deniedProfileAdministration,
        };
      } catch (error, stackTrace) {
        liveFailure = error;
        liveStackTrace = stackTrace;
        report['failure'] = <String, Object?>{
          'type': error.runtimeType.toString(),
          'message': error.toString(),
        };
      } finally {
        try {
          await timed('killSession', api.disconnect);
        } on Object catch (error) {
          checks['killSessionErrorType'] = error.runtimeType.toString();
        }
        checks['sessionClosed'] = api.session.value == null;
        if (reportPath.isNotEmpty) {
          await File(reportPath).writeAsString(
            const JsonEncoder.withIndent('  ').convert(report),
            flush: true,
          );
        }
        final artifactsDirectory = tempDirectory;
        if (artifactsDirectory != null && await artifactsDirectory.exists()) {
          await artifactsDirectory.delete(recursive: true);
        }
        liveHttpClient.close();
      }

      // Only this allow-listed report is printed; it contains no credentials
      // or session token.
      // ignore: avoid_print
      print(jsonEncode(report));
      if (liveFailure != null) {
        Error.throwWithStackTrace(
          liveFailure,
          liveStackTrace ?? StackTrace.current,
        );
      }
    },
    skip: enabled
        ? false
        : 'Set GLPI_E2E_WRITE_RUN=1 for the local destructive UAT test.',
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
