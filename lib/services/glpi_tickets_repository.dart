import '../models/glpi_models.dart';
import 'glpi_api_service.dart';

class GlpiTicketsRepository {
  GlpiTicketsRepository._();

  static final GlpiTicketsRepository instance = GlpiTicketsRepository._();

  Future<List<TicketRecord>> fetchTickets() async {
    final items = await GlpiApiService.instance.listItems(
      'Ticket',
      start: 0,
      end: 400,
    );
    return items.map(TicketRecord.fromMap).toList()
      ..sort((a, b) => b.id.compareTo(a.id));
  }

  Future<List<ResguardoRecord>> fetchResguardos() async {
    final tickets = await fetchTickets();
    final resguardos = <ResguardoRecord>[];

    for (final ticket in tickets) {
      if (!ticket.title.contains('RES-') &&
          !ticket.description.contains('[RESGUARDO]')) {
        continue;
      }

      final linkedItems = await GlpiApiService.instance.getChildItems(
        itemType: 'Ticket',
        id: ticket.id,
        relation: 'Item_Ticket',
      );

      final assetLinks = linkedItems.map((item) {
        final name =
            item['items_id_dropdown']?.toString() ??
            item['items_id']?.toString() ??
            'Activo';
        return ResguardoAssetLink(
          linkId: int.tryParse(item['id'].toString()) ?? 0,
          assetId: int.tryParse(item['items_id'].toString()) ?? 0,
          name: name,
          serial: item['serial']?.toString() ?? '',
          inventoryNumber: item['otherserial']?.toString() ?? '',
        );
      }).toList();

      final fields = _parseResguardoFields(ticket.description);
      resguardos.add(
        ResguardoRecord(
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
          assetLinks: assetLinks,
        ),
      );
    }

    return resguardos..sort((a, b) => b.ticket.id.compareTo(a.ticket.id));
  }

  Future<int> createResguardo({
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
      'Activos: ${assets.map((asset) => '${asset.name} (${asset.inventoryNumber.isEmpty ? asset.serial : asset.inventoryNumber})').join(', ')}',
    ].join('\n');

    final title = '$code | $requesterName | ${assets.length} activo(s)';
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
        'itemtype': 'Computer',
        'items_id': asset.id,
      });
      await GlpiApiService.instance.updateItem('Computer', asset.id, {
        'users_id': requesterUserId,
      });
    }

    return ticketId;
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
}
