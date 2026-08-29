import 'dart:async';

import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../models/glpi_models.dart';
import 'glpi_api_service.dart';
import 'glpi_inventory_repository.dart';
import 'glpi_offline_repository.dart';
import 'receipt_folio_generator.dart';
import 'receipt_cancellation_service.dart';
import 'receipt_sync_models.dart';
import 'offline_reference_models.dart';
import 'performance_metrics.dart';

class ResguardoPage {
  const ResguardoPage({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
    required this.hasMore,
  });

  final List<ResguardoRecord> items;
  final int page;
  final int pageSize;
  final int total;
  final bool hasMore;
}

class GlpiTicketsRepository {
  GlpiTicketsRepository._();

  static final GlpiTicketsRepository instance = GlpiTicketsRepository._();

  final AppDatabase _database = AppDatabase.instance;

  List<ResguardoRecord> _memoryCache = [];
  bool _cacheLoaded = false;
  Future<List<ResguardoRecord>>? _refreshInFlight;

  Future<List<TicketRecord>> fetchTickets({int limit = 500}) async {
    const pageSize = 200;
    final items = <Map<String, dynamic>>[];
    var start = 0;
    while (items.length < limit) {
      final requested = (limit - items.length).clamp(1, pageSize);
      final page = await GlpiApiService.instance.listItems(
        'Ticket',
        start: start,
        end: start + requested - 1,
        expandDropdowns: false,
      );
      items.addAll(page);
      if (page.length < requested) break;
      start += requested;
    }
    return items.map(TicketRecord.fromMap).toList()
      ..sort((a, b) => b.id.compareTo(a.id));
  }

  Future<List<ResguardoRecord>> fetchResguardos({
    bool forceRefresh = false,
    int limit = 500,
  }) async {
    if (!forceRefresh && _cacheLoaded && _memoryCache.isNotEmpty) {
      unawaited(_refreshInBackground());
      return _memoryCache;
    }

    if (!forceRefresh) {
      final cached = await _readReceiptCacheFromDb();
      if (cached.isNotEmpty) {
        _memoryCache = cached;
        _cacheLoaded = true;
        unawaited(_refreshInBackground());
        return cached;
      }
    }

    return _refreshResguardosDeduplicated(limit: limit);
  }

  Future<List<ResguardoRecord>> fetchCachedResguardos() async {
    final cached = await _readReceiptCacheFromDb();
    if (cached.isNotEmpty) {
      _memoryCache = cached;
      _cacheLoaded = true;
    }
    return cached;
  }

  Future<ResguardoPage> fetchResguardosPage({
    int page = 1,
    int pageSize = 25,
    String search = '',
  }) async {
    final safePage = page < 1 ? 1 : page;
    final safePageSize = pageSize.clamp(10, 100);
    final query = Uri(
      queryParameters: {
        'page': '$safePage',
        'pageSize': '$safePageSize',
        if (search.trim().isNotEmpty) 'search': search.trim(),
      },
    ).query;
    try {
      final response = await GlpiApiService.instance.getPluginJson(
        '/plugins/colaboradores/api/resguardos?$query',
      );
      if (response is! Map || response['items'] is! List) {
        throw const GlpiApiException(
          'GLPI devolvio una pagina de resguardos invalida.',
        );
      }
      final items = (response['items'] as List)
          .whereType<Map>()
          .map((raw) => _recordFromPluginMap(Map<String, dynamic>.from(raw)))
          .toList(growable: false);
      await _upsertReceiptCacheToDb(items);
      if (safePage == 1 && search.trim().isEmpty) {
        _memoryCache = items;
        _cacheLoaded = true;
      }
      return ResguardoPage(
        items: items,
        page: int.tryParse('${response['page']}') ?? safePage,
        pageSize: int.tryParse('${response['pageSize']}') ?? safePageSize,
        total: int.tryParse('${response['total']}') ?? items.length,
        hasMore: response['hasMore'] == true,
      );
    } on GlpiApiException catch (error) {
      if (error.statusCode != 404) rethrow;
      // Compatibilidad temporal mientras se despliega la version nueva del plugin.
      final all = await _fetchAndBuildResguardos(limit: 500);
      final normalized = search.trim().toLowerCase();
      final filtered = normalized.isEmpty
          ? all
          : all.where((record) {
              return record.code.toLowerCase().contains(normalized) ||
                  record.ticket.requester.toLowerCase().contains(normalized) ||
                  record.ticket.description.toLowerCase().contains(normalized);
            }).toList();
      final start = (safePage - 1) * safePageSize;
      final items = start >= filtered.length
          ? <ResguardoRecord>[]
          : filtered.skip(start).take(safePageSize).toList();
      return ResguardoPage(
        items: items,
        page: safePage,
        pageSize: safePageSize,
        total: filtered.length,
        hasMore: start + items.length < filtered.length,
      );
    }
  }

  Future<ResguardoRecord> fetchResguardoDetail(
    int ticketId, {
    ResguardoRecord? fallback,
  }) async {
    try {
      final response = await GlpiApiService.instance.getPluginJson(
        '/plugins/colaboradores/api/resguardos/$ticketId',
      );
      if (response is! Map) {
        throw const GlpiApiException(
          'GLPI devolvio un detalle de resguardo invalido.',
        );
      }
      final record = _recordFromPluginMap(Map<String, dynamic>.from(response));
      await _upsertReceiptCacheToDb([record]);
      return record;
    } catch (_) {
      if (fallback != null) return fallback;
      rethrow;
    }
  }

  Future<void> _refreshInBackground() async {
    try {
      await _refreshResguardosDeduplicated();
    } catch (_) {}
  }

  Future<List<ResguardoRecord>> _refreshResguardosDeduplicated({
    int limit = 500,
  }) {
    final running = _refreshInFlight;
    if (running != null) return running;
    final future = _refreshResguardosNow(limit: limit);
    _refreshInFlight = future;
    return future.whenComplete(() => _refreshInFlight = null);
  }

  Future<List<ResguardoRecord>> _refreshResguardosNow({int limit = 500}) async {
    try {
      final results = await _fetchAndBuildResguardos(limit: limit);
      _memoryCache = results;
      _cacheLoaded = true;
      await _saveReceiptCacheToDb(results);
      return results;
    } catch (e) {
      if (_cacheLoaded) return _memoryCache;
      final cached = await _readReceiptCacheFromDb();
      if (cached.isNotEmpty) {
        _memoryCache = cached;
        _cacheLoaded = true;
        return cached;
      }
      rethrow;
    }
  }

  Future<List<ResguardoRecord>> _fetchAndBuildResguardos({
    int limit = 500,
  }) async {
    final tickets = await fetchTickets(limit: limit);
    final candidates = tickets
        .where(
          (ticket) =>
              ticket.title.contains('RES-') ||
              ticket.description.contains('[RESGUARDO]'),
        )
        .toList();

    final results = List<ResguardoRecord?>.filled(candidates.length, null);
    var nextIndex = 0;
    Future<void> worker() async {
      while (nextIndex < candidates.length) {
        final index = nextIndex++;
        results[index] = await buildResguardoRecord(candidates[index]);
      }
    }

    final workerCount = candidates.length.clamp(0, 4);
    await Future.wait(List.generate(workerCount, (_) => worker()));
    final resguardos = results.whereType<ResguardoRecord>().toList();
    return resguardos..sort((a, b) => b.ticket.id.compareTo(a.ticket.id));
  }

  Future<List<ResguardoRecord>> _readReceiptCacheFromDb() async {
    try {
      final rows = await _database.readReceiptCache();
      return rows.map(GlpiTicketsRepository.recordFromCacheMap).toList();
    } catch (_) {
      return [];
    }
  }

  static ResguardoRecord recordFromCacheMap(Map<String, dynamic> raw) {
    final ticketId = int.tryParse(raw['ticketId']?.toString() ?? '0') ?? 0;
    final ticket = TicketRecord(
      id: ticketId,
      title: '${raw['code'] ?? ''} | ${raw['requester'] ?? ''}',
      description: raw['description']?.toString() ?? '',
      status: '',
      priority: '',
      urgency: '',
      impact: '',
      entity: '',
      requester: raw['requester']?.toString() ?? '',
      requesterId: int.tryParse(raw['requesterId']?.toString() ?? ''),
      date: raw['createdAt']?.toString() ?? '',
      raw: raw,
    );
    final links =
        (raw['assetLinks'] as List?)?.map((item) {
          final map = item is Map<String, dynamic> ? item : <String, dynamic>{};
          return ResguardoAssetLink(
            linkId: int.tryParse(map['linkId']?.toString() ?? '0') ?? 0,
            assetId: int.tryParse(map['assetId']?.toString() ?? '0') ?? 0,
            itemType: map['itemType']?.toString() ?? 'Computer',
            typeLabel: map['typeLabel']?.toString() ?? '',
            name: map['name']?.toString() ?? '',
            serial: map['serial']?.toString() ?? '',
            inventoryNumber: map['inventoryNumber']?.toString() ?? '',
          );
        }).toList() ??
        [];
    final fields = _parseResguardoFields(raw['description']?.toString() ?? '');
    final signatureStatus = fields['Estatus de firma'] == 'Firmado'
        ? SignatureStatus.signed
        : SignatureStatus.pending;
    return ResguardoRecord(
      ticket: ticket,
      code: raw['code']?.toString() ?? '',
      movementType: fields['Tipo de movimiento'] ?? 'Asignacion',
      loanType: fields['Tipo de prestamo'] ?? 'Interno',
      location: fields['Ubicacion'] ?? '',
      department: fields['Departamento'] ?? '',
      position: fields['Puesto'] ?? '',
      site: fields['Sede'] ?? '',
      company: fields['Empresa'] ?? '',
      approvedBy: fields['Aprobado por'] ?? '',
      returnDate: fields['Fecha devolucion'] ?? '',
      observations: fields['Observaciones'] ?? '',
      signatureStatus: signatureStatus,
      receiptStatus: parseReceiptStatus(
        fields['Estatus de resguardo'],
        signatureStatus,
      ),
      assetLinks: links,
    );
  }

  static ResguardoRecord _recordFromPluginMap(Map<String, dynamic> raw) {
    final requesterId = int.tryParse('${raw['requesterId'] ?? ''}');
    final ticket = TicketRecord(
      id: int.tryParse('${raw['id']}') ?? 0,
      title: raw['name']?.toString() ?? '',
      description: raw['content']?.toString() ?? '',
      status: raw['status']?.toString() ?? '',
      priority: raw['priority']?.toString() ?? '',
      urgency: raw['urgency']?.toString() ?? '',
      impact: raw['impact']?.toString() ?? '',
      entity: raw['entities_id']?.toString() ?? '',
      requester: raw['requester']?.toString() ?? 'Sin solicitante',
      requesterId: requesterId,
      date: raw['date']?.toString() ?? '',
      raw: raw,
    );
    final fields = _parseResguardoFields(ticket.description);
    final signatureStatus = fields['Estatus de firma'] == 'Firmado'
        ? SignatureStatus.signed
        : SignatureStatus.pending;
    final links = (raw['assetLinks'] as List? ?? const [])
        .whereType<Map>()
        .map((item) {
          final map = Map<String, dynamic>.from(item);
          final itemType = map['itemType']?.toString() ?? 'Computer';
          return ResguardoAssetLink(
            linkId: int.tryParse('${map['linkId']}') ?? 0,
            assetId: int.tryParse('${map['assetId']}') ?? 0,
            itemType: itemType,
            typeLabel: GlpiTicketsRepository.instance._describeItemType(
              itemType,
            ),
            name: map['name']?.toString() ?? 'Activo',
            serial: map['serial']?.toString() ?? '',
            inventoryNumber: map['inventoryNumber']?.toString() ?? '',
          );
        })
        .toList(growable: false);
    return ResguardoRecord(
      ticket: ticket,
      code: fields['Codigo'] ?? ticket.title.split('|').first.trim(),
      movementType: fields['Tipo de movimiento'] ?? 'Asignacion',
      loanType: fields['Tipo de prestamo'] ?? 'Interno',
      location: fields['Ubicacion'] ?? '',
      department: fields['Departamento'] ?? '',
      position: fields['Puesto'] ?? '',
      site: fields['Sede'] ?? '',
      company: fields['Empresa'] ?? '',
      approvedBy: fields['Aprobado por'] ?? '',
      returnDate: fields['Fecha devolucion'] ?? '',
      observations: fields['Observaciones'] ?? '',
      signatureStatus: signatureStatus,
      receiptStatus: parseReceiptStatus(
        fields['Estatus de resguardo'],
        signatureStatus,
      ),
      assetLinks: links,
    );
  }

  Future<void> _upsertReceiptCacheToDb(List<ResguardoRecord> records) async {
    await _database.upsertReceiptCaches(
      records.map(_recordToCacheMap).toList(growable: false),
    );
  }

  Map<String, dynamic> _recordToCacheMap(ResguardoRecord record) => {
    'id': record.code,
    'ticketId': record.ticket.id,
    'code': record.code,
    'requester': record.ticket.requester,
    'requesterId': record.ticket.requesterId,
    'description': record.ticket.description,
    'assetLinks': record.assetLinks
        .map(
          (link) => {
            'linkId': link.linkId,
            'assetId': link.assetId,
            'itemType': link.itemType,
            'typeLabel': link.typeLabel,
            'name': link.name,
            'serial': link.serial,
            'inventoryNumber': link.inventoryNumber,
          },
        )
        .toList(growable: false),
    'ticketStatus': record.ticket.status,
    'createdAt': record.ticket.date,
  };

  Future<void> _saveReceiptCacheToDb(List<ResguardoRecord> records) async {
    try {
      final rows = records.map((record) {
        final assetLinks = record.assetLinks
            .map(
              (link) => {
                'linkId': link.linkId,
                'assetId': link.assetId,
                'itemType': link.itemType,
                'typeLabel': link.typeLabel,
                'name': link.name,
                'serial': link.serial,
                'inventoryNumber': link.inventoryNumber,
              },
            )
            .toList();
        return <String, dynamic>{
          'id': record.code,
          'ticketId': record.ticket.id,
          'code': record.code,
          'requester': record.ticket.requester,
          'requesterId': record.ticket.requesterId,
          'description': record.ticket.description,
          'assetLinks': assetLinks,
          'ticketStatus': record.ticket.status,
          'createdAt': record.ticket.date,
        };
      }).toList();
      await _database.replaceReceiptCache(rows);
    } catch (_) {}
  }

  Future<Map<String, dynamic>> createResguardo({
    required int requesterUserId,
    required String requesterName,
    required List<InventoryAsset> assets,
    required String movementType,
    required String loanType,
    required String location,
    required String department,
    required String position,
    required String site,
    required String company,
    required String approvedBy,
    required String returnDate,
    required String observations,
    required SignatureStatus signatureStatus,
    String? localUuid,
    String? code,
    DateTime? fieldTimestamp,
    ReceiptSyncDocument? document,
    ManualUserCapture? manualUser,
    Map<String, ManualAssetCapture> manualAssetsByKey = const {},
    bool syncInBackground = false,
  }) async {
    final jobUuid = localUuid ?? const Uuid().v4();
    final receiptCode = code ?? ReceiptFolioGenerator.generate();
    final capturedAt = fieldTimestamp ?? DateTime.now();
    final content = [
      '[RESGUARDO]',
      'Codigo: $receiptCode',
      'Usuario: $requesterName',
      'Tipo de movimiento: $movementType',
      'Tipo de prestamo: $loanType',
      'Ubicacion: $location',
      'Departamento: $department',
      'Puesto: $position',
      'Sede: $site',
      'Empresa: $company',
      'Aprobado por: $approvedBy',
      'Fecha devolucion: $returnDate',
      'Observaciones: $observations',
      'Estatus de firma: ${signatureStatus == SignatureStatus.signed ? 'Firmado' : 'Firma pendiente'}',
      'Estatus de resguardo: ${signatureStatus == SignatureStatus.signed ? ReceiptStatus.active.label : ReceiptStatus.pendingSignature.label}',
      'Activos: ${assets.map((asset) => '${asset.name} (${asset.inventoryNumber.isEmpty ? asset.serial : asset.inventoryNumber})').join(', ')}',
    ].join('\n');

    final title = '$receiptCode | $requesterName | ${assets.length} activo(s)';

    final ticketInput = <String, dynamic>{
      'name': title,
      'content': content,
      'status': 1,
      'urgency': 3,
      'impact': 3,
      'priority': 3,
      'type': 1,
      // GLPI creates Ticket_User(type=requester) from this special field.
      // `users_id_recipient` identifies the author and is not a requester
      // relationship, so it must not be used for receipt history joins.
      '_users_id_requester': requesterUserId,
    };
    final job = ReceiptSyncJob(
      localUuid: jobUuid,
      code: receiptCode,
      ticketInput: ticketInput,
      requesterUserId: requesterUserId,
      requesterName: requesterName,
      assets: assets
          .map(
            (asset) => ReceiptSyncAsset(
              itemType: asset.itemType,
              id: asset.id,
              name: asset.name,
              originalOwnerId: asset.ownerId,
              originalOwnerName: asset.ownerName,
              manualCapture: manualAssetsByKey[asset.assetKey],
            ),
          )
          .toList(growable: false),
      fieldTimestamp: capturedAt,
      createdAt: capturedAt,
      updatedAt: capturedAt,
      document: document,
      manualUser: manualUser,
      stage: manualUser != null || manualAssetsByKey.isNotEmpty
          ? ReceiptSyncStage.pendingValidation
          : ReceiptSyncStage.pending,
    );
    final offlineRepository = GlpiOfflineRepository.instance;
    await offlineRepository.queueReceiptJob(job);
    await _database.upsertReceiptCache({
      'id': job.localUuid,
      'ticketId': 0,
      'code': job.code,
      'requester': job.requesterName,
      'requesterId': job.requesterUserId,
      'description': job.ticketInput['content']?.toString() ?? '',
      'assetLinks': job.assets
          .map(
            (asset) => {
              'linkId': 0,
              'assetId': asset.id,
              'itemType': asset.itemType,
              'typeLabel': asset.itemType,
              'name': asset.name,
              'serial': '',
              'inventoryNumber': '',
            },
          )
          .toList(growable: false),
      'ticketStatus': job.ticketInput['status'] ?? 1,
      'createdAt': job.fieldTimestamp.toIso8601String(),
    });
    _memoryCache = [];
    _cacheLoaded = false;

    if (offlineRepository.isOfflineMode.value || job.pendingValidation) {
      await Future.wait(
        assets.map(
          (asset) => GlpiInventoryRepository.instance.updateAssetOwner(
            asset.itemType,
            asset.id,
            requesterUserId,
            requesterName,
          ),
        ),
      );
      return {
        'ticketId': null,
        'localUuid': jobUuid,
        'code': receiptCode,
        'isOffline': true,
        'syncStage': ReceiptSyncStage.pending.storageValue,
      };
    }

    if (syncInBackground) {
      unawaited(
        _synchronizeQueuedReceipt(
          jobUuid: jobUuid,
          assets: assets,
          requesterUserId: requesterUserId,
          requesterName: requesterName,
        ),
      );
      return {
        'ticketId': null,
        'localUuid': jobUuid,
        'code': receiptCode,
        'isOffline': false,
        'isSyncing': true,
        'localSaved': true,
        'syncStage': ReceiptSyncStage.pending.storageValue,
      };
    }

    final synchronized = await offlineRepository.syncReceiptJob(
      jobUuid,
      manualRetry: true,
    );
    if (synchronized.stage != ReceiptSyncStage.completed ||
        synchronized.remoteTicketId == null) {
      throw GlpiApiException(
        'El resguardo quedo guardado localmente en estado '
        '${synchronized.stage.storageValue}. '
        '${synchronized.lastError ?? 'Puede reanudarse desde sincronizacion.'}',
      );
    }

    await Future.wait(
      assets.map(
        (asset) => GlpiInventoryRepository.instance.updateAssetOwner(
          asset.itemType,
          asset.id,
          requesterUserId,
          requesterName,
        ),
      ),
    );

    _memoryCache = [];
    _cacheLoaded = false;

    return {
      'ticketId': synchronized.remoteTicketId,
      'localUuid': jobUuid,
      'code': receiptCode,
      'syncStage': synchronized.stage.storageValue,
    };
  }

  Future<void> _synchronizeQueuedReceipt({
    required String jobUuid,
    required List<InventoryAsset> assets,
    required int requesterUserId,
    required String requesterName,
  }) async {
    try {
      final synchronized = await GlpiOfflineRepository.instance.syncReceiptJob(
        jobUuid,
        manualRetry: true,
      );
      if (synchronized.stage != ReceiptSyncStage.completed) return;
      await Future.wait(
        assets.map(
          (asset) => GlpiInventoryRepository.instance.updateAssetOwner(
            asset.itemType,
            asset.id,
            requesterUserId,
            requesterName,
          ),
        ),
      );
      _memoryCache = [];
      _cacheLoaded = false;
    } catch (_) {
      // El job durable conserva estado/error/backoff para la siguiente reanudacion.
    }
  }

  Future<void> updateResguardo({
    required ResguardoRecord record,
    required String movementType,
    required String loanType,
    required String location,
    required String department,
    required String position,
    required String site,
    required String company,
    required String approvedBy,
    required String returnDate,
    required String observations,
    required SignatureStatus signatureStatus,
    ReceiptStatus? receiptStatus,
  }) {
    final nextReceiptStatus =
        receiptStatus ?? parseReceiptStatus(null, signatureStatus);
    final content = [
      '[RESGUARDO]',
      'Codigo: ${record.code}',
      'Usuario: ${record.ticket.requester}',
      'Tipo de movimiento: $movementType',
      'Tipo de prestamo: $loanType',
      'Ubicacion: $location',
      'Departamento: $department',
      'Puesto: $position',
      'Sede: $site',
      'Empresa: $company',
      'Aprobado por: $approvedBy',
      'Fecha devolucion: $returnDate',
      'Observaciones: $observations',
      'Estatus de firma: ${signatureStatus == SignatureStatus.signed ? 'Firmado' : 'Firma pendiente'}',
      'Estatus de resguardo: ${nextReceiptStatus.label}',
      'Activos: ${record.assetLinks.map((asset) => asset.name).join(', ')}',
    ].join('\n');

    return updateTicket(
      id: record.ticket.id,
      title:
          '${record.code} | ${record.ticket.requester} | ${record.assetLinks.length} activo(s)',
      description: content,
      status: nextReceiptStatus == ReceiptStatus.returned ? 5 : 1,
      urgency: 3,
      impact: 3,
      priority: 3,
    );
  }

  Future<void> returnResguardo(ResguardoRecord record) async {
    await Future.wait(
      record.assetLinks.where((asset) => asset.assetId != 0).map((asset) async {
        await Future.wait([
          GlpiApiService.instance.updateItem(asset.itemType, asset.assetId, {
            'users_id': 0,
          }),
          GlpiInventoryRepository.instance.updateAssetOwner(
            asset.itemType,
            asset.assetId,
            0,
            '',
          ),
        ]);
      }),
    );

    await updateResguardo(
      record: record,
      movementType: record.movementType,
      loanType: record.loanType,
      location: record.location,
      department: record.department,
      position: record.position,
      site: record.site,
      company: record.company,
      approvedBy: record.approvedBy,
      returnDate: record.returnDate,
      observations: [
        record.observations,
        'Devolucion registrada: ${DateTime.now().toIso8601String().split('T').first}',
      ].where((item) => item.trim().isNotEmpty).join('\n'),
      signatureStatus: record.signatureStatus,
      receiptStatus: ReceiptStatus.returned,
    );

    _memoryCache = [];
    _cacheLoaded = false;
  }

  Future<void> updateTicket({
    required int id,
    required String title,
    required String description,
    required int status,
    required int urgency,
    required int impact,
    required int priority,
  }) {
    return GlpiApiService.instance.updateItem('Ticket', id, {
      'name': title.trim(),
      'content': description.trim(),
      'status': status,
      'urgency': urgency,
      'impact': impact,
      'priority': priority,
    });
  }

  Future<void> cancelResguardo({
    required ResguardoRecord record,
    required String reason,
    required String actor,
    DateTime? cancelledAt,
  }) {
    return PerformanceMetrics.instance.measure(
      'receipt.cancel',
      () => _cancelResguardoNow(
        record: record,
        reason: reason,
        actor: actor,
        cancelledAt: cancelledAt,
      ),
      endpoint: 'Ticket',
    );
  }

  Future<void> _cancelResguardoNow({
    required ResguardoRecord record,
    required String reason,
    required String actor,
    DateTime? cancelledAt,
  }) async {
    final snapshots = await Future.wait(
      record.assetLinks.where((asset) => asset.assetId > 0).map((asset) async {
        final remote = await GlpiApiService.instance.getItem(
          asset.itemType,
          asset.assetId,
          expandDropdowns: false,
        );
        final owner = remote['users_id_dropdown'] ?? remote['users_id'] ?? 0;
        return '${asset.itemType}#${asset.assetId}=$owner';
      }),
    );
    final content = const ReceiptCancellationService().buildContent(
      originalContent: record.ticket.description,
      folio: record.code,
      reason: reason,
      actor: actor,
      cancelledAt: cancelledAt ?? DateTime.now(),
      assetOwnerSnapshots: snapshots,
    );
    await updateTicket(
      id: record.ticket.id,
      title: '[CANCELADO] ${record.ticket.title}',
      description: content,
      status: 5,
      urgency: 3,
      impact: 3,
      priority: 3,
    );
    _memoryCache = [];
    _cacheLoaded = false;
  }

  static Map<String, String> _parseResguardoFields(String content) {
    final result = <String, String>{};
    String? currentKey;
    for (final line in content.split('\n')) {
      final separator = line.indexOf(':');
      if (separator > 0) {
        final key = line.substring(0, separator).trim();
        final value = line.substring(separator + 1).trim();
        if (key.isNotEmpty) {
          currentKey = key;
          result[key] = value;
        }
        continue;
      }
      if (currentKey != null && line.trim().isNotEmpty) {
        final previous = result[currentKey] ?? '';
        result[currentKey] = [
          previous,
          line.trim(),
        ].where((part) => part.isNotEmpty).join('\n');
      }
    }
    return result;
  }

  String _extractCode(String title) {
    final parts = title.split('|');
    return parts.first.trim();
  }

  String _describeItemType(String itemType) {
    switch (itemType) {
      case 'Computer':
        return 'Computadora';
      case 'Monitor':
        return 'Monitor';
      case 'Printer':
        return 'Impresora';
      case 'NetworkEquipment':
        return 'Red';
      case 'Peripheral':
        return 'Periferico';
      case 'Phone':
        return 'Telefono';
      case 'Software':
        return 'Programa';
      case 'Rack':
        return 'Bastidor';
      case 'PDU':
        return 'PDU';
      default:
        return itemType;
    }
  }

  Future<ResguardoRecord?> buildResguardoRecord(TicketRecord ticket) async {
    try {
      final linkedItems = await GlpiApiService.instance
          .getChildItems(
            itemType: 'Ticket',
            id: ticket.id,
            relation: 'Item_Ticket',
          )
          .timeout(const Duration(seconds: 8));

      final assetLinks = linkedItems.map((item) {
        final itemType = item['itemtype']?.toString() ?? 'Computer';
        final name =
            item['items_id_dropdown']?.toString() ??
            item['items_id']?.toString() ??
            'Activo';
        return ResguardoAssetLink(
          linkId: int.tryParse(item['id'].toString()) ?? 0,
          assetId: int.tryParse(item['items_id'].toString()) ?? 0,
          itemType: itemType,
          typeLabel: _describeItemType(itemType),
          name: name,
          serial: item['serial']?.toString() ?? '',
          inventoryNumber: item['otherserial']?.toString() ?? '',
        );
      }).toList();

      final fields = _parseResguardoFields(ticket.description);
      final signatureStatus = fields['Estatus de firma'] == 'Firmado'
          ? SignatureStatus.signed
          : SignatureStatus.pending;
      return ResguardoRecord(
        ticket: ticket,
        code: fields['Codigo'] ?? _extractCode(ticket.title),
        movementType: fields['Tipo de movimiento'] ?? 'Asignacion',
        loanType: fields['Tipo de prestamo'] ?? 'Interno',
        location: fields['Ubicacion'] ?? '',
        department: fields['Departamento'] ?? '',
        position: fields['Puesto'] ?? '',
        site: fields['Sede'] ?? '',
        company: fields['Empresa'] ?? '',
        approvedBy: fields['Aprobado por'] ?? '',
        returnDate: fields['Fecha devolucion'] ?? '',
        observations: fields['Observaciones'] ?? '',
        signatureStatus: signatureStatus,
        receiptStatus: parseReceiptStatus(
          fields['Estatus de resguardo'],
          signatureStatus,
        ),
        assetLinks: assetLinks,
      );
    } on Exception {
      return null;
    }
  }
}
