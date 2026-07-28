import 'dart:async';
import 'dart:convert';

import '../database/app_database.dart';
import '../models/glpi_models.dart';
import 'glpi_api_service.dart';
import 'glpi_inventory_repository.dart';
import 'glpi_offline_repository.dart';

class GlpiTicketsRepository {
  GlpiTicketsRepository._();

  static final GlpiTicketsRepository instance = GlpiTicketsRepository._();

  final AppDatabase _database = AppDatabase.instance;

  List<ResguardoRecord> _memoryCache = [];
  bool _cacheLoaded = false;

  Future<List<TicketRecord>> fetchTickets({int limit = 500}) async {
    final items = await GlpiApiService.instance.listItems(
      'Ticket',
      start: 0,
      end: limit,
      expandDropdowns: false,
    );
    return items.map(TicketRecord.fromMap).toList()
      ..sort((a, b) => b.id.compareTo(a.id));
  }

  Future<List<ResguardoRecord>> fetchResguardos({bool forceRefresh = false, int limit = 500}) async {
    if (!forceRefresh && _cacheLoaded && _memoryCache.isNotEmpty) {
      unawaited(_refreshInBackground());
      return _memoryCache;
    }

    if (!forceRefresh && _cacheLoaded) {
      final cached = await _readReceiptCacheFromDb();
      if (cached.isNotEmpty) {
        _memoryCache = cached;
        _cacheLoaded = true;
        unawaited(_refreshInBackground());
        return cached;
      }
    }

    return _refreshResguardosNow(limit: limit);
  }

  Future<void> _refreshInBackground() async {
    try {
      final fresh = await _fetchAndBuildResguardos();
      if (fresh.isNotEmpty) {
        _memoryCache = fresh;
        await _saveReceiptCacheToDb(fresh);
      }
    } catch (_) {}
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

  Future<List<ResguardoRecord>> _fetchAndBuildResguardos({int limit = 500}) async {
    final tickets = await fetchTickets(limit: limit);
    final candidates = tickets
        .where(
          (ticket) =>
              ticket.title.contains('RES-') ||
              ticket.description.contains('[RESGUARDO]'),
        )
        .toList();

    final results = await Future.wait(
      candidates.map(_buildResguardoRecord),
      eagerError: false,
    );
    final resguardos = results.whereType<ResguardoRecord>().toList();
    return resguardos..sort((a, b) => b.ticket.id.compareTo(a.ticket.id));
  }

  Future<List<ResguardoRecord>> _readReceiptCacheFromDb() async {
    try {
      final rows = await _database.readReceiptCache();
      return rows.map((raw) {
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
          requesterId: 0,
          date: raw['createdAt']?.toString() ?? '',
          raw: raw,
        );
        final links = (raw['assetLinks'] as List?)?.map((item) {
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
        }).toList() ?? [];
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
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveReceiptCacheToDb(List<ResguardoRecord> records) async {
    try {
      await _database.clearReceiptCache();
      for (final record in records) {
        final assetLinks = record.assetLinks.map((link) => {
          'linkId': link.linkId,
          'assetId': link.assetId,
          'itemType': link.itemType,
          'typeLabel': link.typeLabel,
          'name': link.name,
          'serial': link.serial,
          'inventoryNumber': link.inventoryNumber,
        }).toList();
        await _database.upsertReceiptCache({
          'id': record.code,
          'ticketId': record.ticket.id,
          'code': record.code,
          'requester': record.ticket.requester,
          'description': record.ticket.description,
          'assetLinks': assetLinks,
          'ticketStatus': record.ticket.status,
          'createdAt': record.ticket.date,
        });
      }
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
  }) async {
    final code = _generateCode();
    final content = [
      '[RESGUARDO]',
      'Codigo: $code',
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

    final title = '$code | $requesterName | ${assets.length} activo(s)';
    
    // Si estamos en modo offline, guardamos localmente
    if (GlpiOfflineRepository.instance.isOfflineMode.value) {
      final offlineData = {
        'name': title,
        'content': content,
        'status': 1,
        'urgency': 3,
        'impact': 3,
        'priority': 3,
        'type': 1,
        'users_id_recipient': requesterUserId,
        'assets': assets.map((a) => {
          'id': a.id,
          'itemtype': a.itemType,
          'name': a.name
        }).toList(),
      };
      
      await GlpiOfflineRepository.instance.queueAction(
        OfflineActionType.createResguardo, 
        offlineData
      );
      
      final ticketId = DateTime.now().millisecondsSinceEpoch;
      
      await Future.wait(assets.map((asset) =>
        GlpiInventoryRepository.instance.updateAssetOwner(
          asset.itemType,
          asset.id,
          requesterUserId,
          requesterName,
        )
      ));
      
      return {'ticketId': ticketId, 'code': code, 'isOffline': true};
    }

    final ticketId = await GlpiApiService.instance.createItem('Ticket', {
      'name': title,
      'content': content,
      'status': 1,
      'urgency': 3,
      'impact': 3,
      'priority': 3,
      'type': 1,
      'users_id_recipient': requesterUserId,
    });

    await Future.wait(assets.map((asset) async {
      await Future.wait([
        GlpiApiService.instance.createItem('Item_Ticket', {
          'tickets_id': ticketId,
          'itemtype': asset.itemType,
          'items_id': asset.id,
        }),
        GlpiApiService.instance.updateItem(asset.itemType, asset.id, {
          'users_id': requesterUserId,
        }),
      ]);
      await GlpiInventoryRepository.instance.updateAssetOwner(
        asset.itemType,
        asset.id,
        requesterUserId,
        requesterName,
      );
    }));

    _memoryCache = [];
    _cacheLoaded = false;

    return {'ticketId': ticketId, 'code': code};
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
    await Future.wait(record.assetLinks
        .where((asset) => asset.assetId != 0)
        .map((asset) async {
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
    }));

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

  Future<void> deleteTicket(int id) {
    return GlpiApiService.instance.deleteItem('Ticket', id);
  }

  Map<String, String> _parseResguardoFields(String content) {
    final result = <String, String>{};
    for (final line in content.split('\n')) {
      final separator = line.indexOf(':');
      if (separator <= 0) continue;
      final key = line.substring(0, separator).trim();
      final value = line.substring(separator + 1).trim();
      if (key.isNotEmpty && value.isNotEmpty) {
        result[key] = value;
      }
    }
    return result;
  }

  String _extractCode(String title) {
    final parts = title.split('|');
    return parts.first.trim();
  }

  String _generateCode() {
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    return 'RES-$stamp';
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

  Future<ResguardoRecord?> _buildResguardoRecord(TicketRecord ticket) async {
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