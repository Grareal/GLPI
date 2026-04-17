import '../models/glpi_models.dart';
import 'glpi_api_service.dart';
import 'glpi_inventory_repository.dart';
import 'glpi_offline_repository.dart';

class GlpiTicketsRepository {
  GlpiTicketsRepository._();

  static final GlpiTicketsRepository instance = GlpiTicketsRepository._();

  Future<List<TicketRecord>> fetchTickets() async {
    final items = await GlpiApiService.instance.listItems(
      'Ticket',
      start: 0,
      end: 150,
    );
    return items.map(TicketRecord.fromMap).toList()
      ..sort((a, b) => b.id.compareTo(a.id));
  }

  Future<List<ResguardoRecord>> fetchResguardos() async {
    final tickets = await fetchTickets();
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
      
      // Simulamos un ID de ticket temporal o usamos el timestamp
      final ticketId = DateTime.now().millisecondsSinceEpoch;
      
      // Actualizamos cache local de activos inmediatamente
      for (final asset in assets) {
        await GlpiInventoryRepository.instance.updateAssetOwner(
          asset.itemType,
          asset.id,
          requesterUserId,
          requesterName,
        );
      }
      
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

    for (final asset in assets) {
      await GlpiApiService.instance.createItem('Item_Ticket', {
        'tickets_id': ticketId,
        'itemtype': asset.itemType,
        'items_id': asset.id,
      });
      await GlpiApiService.instance.updateItem(asset.itemType, asset.id, {
        'users_id': requesterUserId,
      });
      // Actualizar cache local inmediatamente
      await GlpiInventoryRepository.instance.updateAssetOwner(
        asset.itemType,
        asset.id,
        requesterUserId,
        requesterName,
      );
    }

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
  }) {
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
      'Activos: ${record.assetLinks.map((asset) => asset.name).join(', ')}',
    ].join('\n');

    return updateTicket(
      id: record.ticket.id,
      title:
          '${record.code} | ${record.ticket.requester} | ${record.assetLinks.length} activo(s)',
      description: content,
      status: 1,
      urgency: 3,
      impact: 3,
      priority: 3,
    );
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
        signatureStatus: fields['Estatus de firma'] == 'Firmado'
            ? SignatureStatus.signed
            : SignatureStatus.pending,
        assetLinks: assetLinks,
      );
    } on Exception {
      return null;
    }
  }
}
