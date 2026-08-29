enum GlpiAuthMode { credentials, serviceToken }

class GlpiConfig {
  const GlpiConfig({
    required this.serverUrl,
    required this.userToken,
    required this.appToken,
    required this.alias,
    this.entityId,
    this.lastLoginName,
  });

  factory GlpiConfig.defaults() {
    return const GlpiConfig(
      serverUrl: String.fromEnvironment('GLPI_BASE_URL'),
      userToken: String.fromEnvironment('GLPI_USER_TOKEN'),
      appToken: String.fromEnvironment('GLPI_APP_TOKEN'),
      alias: 'GLPI',
    );
  }

  factory GlpiConfig.fromJson(Map<String, dynamic> json) {
    return GlpiConfig(
      serverUrl: _normalizeServerUrl(json['serverUrl']?.toString() ?? ''),
      userToken: json['userToken']?.toString() ?? '',
      appToken: json['appToken']?.toString() ?? '',
      alias: json['alias']?.toString() ?? 'Administrador GLPI',
      entityId: _tryParseInt(json['entityId']),
      lastLoginName: json['lastLoginName']?.toString(),
    );
  }

  final String serverUrl;
  final String userToken;
  final String appToken;
  final String alias;
  final int? entityId;
  final String? lastLoginName;

  bool get isComplete =>
      serverUrl.trim().isNotEmpty &&
      userToken.trim().isNotEmpty &&
      appToken.trim().isNotEmpty;

  GlpiConfig copyWith({
    String? serverUrl,
    String? userToken,
    String? appToken,
    String? alias,
    int? entityId,
    String? lastLoginName,
    bool clearEntityId = false,
  }) {
    return GlpiConfig(
      serverUrl: serverUrl ?? this.serverUrl,
      userToken: userToken ?? this.userToken,
      appToken: appToken ?? this.appToken,
      alias: alias ?? this.alias,
      entityId: clearEntityId ? null : entityId ?? this.entityId,
      lastLoginName: lastLoginName ?? this.lastLoginName,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'serverUrl': serverUrl,
      'userToken': userToken,
      'appToken': appToken,
      'alias': alias,
      'entityId': entityId,
      'lastLoginName': lastLoginName,
    };
  }

  Map<String, dynamic> toNonSensitiveJson() {
    return {
      'serverUrl': serverUrl,
      'alias': alias,
      'entityId': entityId,
      'lastLoginName': lastLoginName,
    };
  }
}

class GlpiSession {
  const GlpiSession({
    required this.apiUrl,
    required this.sessionToken,
    required this.userId,
    required this.loginName,
    required this.displayName,
    required this.profileName,
    required this.profileId,
    required this.activeEntityName,
    required this.activeEntityId,
    required this.authMode,
    required this.isBootstrap,
    required this.canManageAssets,
    required this.canManageReceipts,
    required this.canManageUsers,
    required this.raw,
  });

  final String apiUrl;
  final String sessionToken;
  final int? userId;
  final String loginName;
  final String displayName;
  final String profileName;
  final int? profileId;
  final String activeEntityName;
  final int? activeEntityId;
  final GlpiAuthMode authMode;
  final bool isBootstrap;
  final bool canManageAssets;
  final bool canManageReceipts;
  final bool canManageUsers;
  final Map<String, dynamic> raw;

  bool get isSuperAdmin => profileName.toLowerCase().contains('super-admin');

  bool get isAdminLike =>
      isSuperAdmin ||
      profileName.toLowerCase().contains('admin') ||
      canManageAssets ||
      canManageReceipts;

  String get roleLabel {
    if (isSuperAdmin) return 'Super-Admin';
    if (isAdminLike) return profileName;
    return profileName.isEmpty ? 'Usuario' : profileName;
  }
}

class GlpiLookupValue {
  const GlpiLookupValue({required this.id, required this.name});

  factory GlpiLookupValue.fromMap(Map<String, dynamic> map) {
    return GlpiLookupValue(
      id: _tryParseInt(map['id']) ?? 0,
      name: _firstNonEmpty([
        map['name'],
        map['completename'],
        map['comment'],
      ], fallback: 'Sin nombre'),
    );
  }

  final int id;
  final String name;
}

enum SignatureStatus { pending, signed }

enum ReceiptStatus {
  active,
  pendingSignature,
  signedDocumentUploaded,
  returned,
  cancelled,
}

extension ReceiptStatusLabels on ReceiptStatus {
  String get label {
    switch (this) {
      case ReceiptStatus.active:
        return 'Activo';
      case ReceiptStatus.pendingSignature:
        return 'Firma pendiente';
      case ReceiptStatus.signedDocumentUploaded:
        return 'Documento firmado';
      case ReceiptStatus.returned:
        return 'Devuelto';
      case ReceiptStatus.cancelled:
        return 'Cancelado';
    }
  }
}

class InventoryAsset {
  static const Set<String> classificationItemTypes = {
    'Computer',
    'Monitor',
    'Printer',
    'NetworkEquipment',
    'Peripheral',
    'Phone',
  };

  const InventoryAsset({
    required this.id,
    required this.itemType,
    required this.typeLabel,
    required this.name,
    required this.serial,
    required this.inventoryNumber,
    required this.status,
    required this.statusId,
    required this.entity,
    required this.location,
    required this.locationId,
    required this.manufacturer,
    required this.manufacturerId,
    required this.model,
    required this.modelId,
    required this.ownerName,
    required this.ownerId,
    required this.comment,
    required this.raw,
  });

  factory InventoryAsset.fromMap(
    Map<String, dynamic> map, {
    required String itemType,
  }) {
    return InventoryAsset(
      id: _tryParseInt(map['id']) ?? 0,
      itemType: itemType,
      typeLabel: _describeAssetType(itemType),
      name: _firstNonEmpty([
        map['name'],
        map['designation'],
        map['completename'],
      ], fallback: 'Sin nombre'),
      serial: _stringValue(map['serial']),
      inventoryNumber: _firstNonEmpty([map['otherserial'], map['contact_num']]),
      status: _firstNonEmpty([
        map['states_id_dropdown'],
        map['states_id'],
        map['status'],
      ], fallback: 'Sin estado'),
      statusId: _tryParseInt(map['states_id']),
      entity: _firstNonEmpty([
        map['entities_id_dropdown'],
        map['entities_id'],
      ], fallback: 'Sin entidad'),
      location: _firstNonEmpty([
        map['locations_id_dropdown'],
        map['locations_id'],
      ], fallback: 'Sin ubicacion'),
      locationId: _tryParseInt(map['locations_id']),
      manufacturer: _firstNonEmpty([
        map['manufacturers_id_dropdown'],
        map['manufacturers_id'],
      ], fallback: 'Sin marca'),
      manufacturerId: _tryParseInt(map['manufacturers_id']),
      model: _firstNonEmpty([
        map['computermodels_id_dropdown'],
        map['monitormodels_id_dropdown'],
        map['printermodels_id_dropdown'],
        map['networkequipmentmodels_id_dropdown'],
        map['peripheralmodels_id_dropdown'],
        map['phonemodels_id_dropdown'],
        map['softwareversions_id_dropdown'],
        map['rackmodels_id_dropdown'],
        map['pdumodels_id_dropdown'],
        map['enclosuremodels_id_dropdown'],
        map['models_id_dropdown'],
        map['computermodels_id'],
        map['monitormodels_id'],
        map['printermodels_id'],
        map['networkequipmentmodels_id'],
        map['peripheralmodels_id'],
        map['phonemodels_id'],
        map['softwareversions_id'],
        map['rackmodels_id'],
        map['pdumodels_id'],
        map['enclosuremodels_id'],
        map['models_id'],
      ], fallback: 'Sin modelo'),
      modelId:
          _tryParseInt(map['computermodels_id']) ??
          _tryParseInt(map['monitormodels_id']) ??
          _tryParseInt(map['printermodels_id']) ??
          _tryParseInt(map['networkequipmentmodels_id']) ??
          _tryParseInt(map['peripheralmodels_id']) ??
          _tryParseInt(map['phonemodels_id']) ??
          _tryParseInt(map['softwareversions_id']) ??
          _tryParseInt(map['rackmodels_id']) ??
          _tryParseInt(map['pdumodels_id']) ??
          _tryParseInt(map['enclosuremodels_id']) ??
          _tryParseInt(map['models_id']),
      ownerName: _firstNonEmpty([
        map['users_id_dropdown'],
        map['users_id'],
      ], fallback: 'Sin asignar'),
      ownerId: _tryParseInt(map['users_id']),
      comment: _stringValue(map['comment']),
      raw: Map<String, dynamic>.from(map),
    );
  }

  final int id;
  final String itemType;
  final String typeLabel;
  final String name;
  final String serial;
  final String inventoryNumber;
  final String status;
  final int? statusId;
  final String entity;
  final String location;
  final int? locationId;
  final String manufacturer;
  final int? manufacturerId;
  final String model;
  final int? modelId;
  final String ownerName;
  final int? ownerId;
  final String comment;
  final Map<String, dynamic> raw;

  bool get supportsCrud => itemType == 'Computer';

  bool get supportsClassificationUpdate =>
      classificationItemTypes.contains(itemType);

  String get assetKey => '$itemType#$id';
}

class GlpiUserRecord {
  const GlpiUserRecord({
    required this.id,
    required this.login,
    required this.displayName,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.entity,
    required this.isActive,
    required this.profileName,
    required this.employeeNumber,
    required this.title,
    required this.location,
    required this.department,
    required this.company,
    required this.comment,
    required this.raw,
  });

  factory GlpiUserRecord.fromMap(Map<String, dynamic> map) {
    final login = _stringValue(map['name']);
    final firstName = _stringValue(map['firstname']);
    final lastName = _stringValue(map['realname']);
    final displayName = _firstNonEmpty([
      '${firstName.trim()} ${lastName.trim()}'.trim(),
      map['completename'],
      login,
    ], fallback: 'Sin nombre');

    return GlpiUserRecord(
      id: _tryParseInt(map['id']) ?? 0,
      login: login,
      displayName: displayName,
      firstName: firstName,
      lastName: lastName,
      email: _firstNonEmpty([map['email'], map['email1']]),
      phone: _firstNonEmpty([map['phone'], map['phone2'], map['mobile']]),
      entity: _firstNonEmpty([
        map['entities_id_dropdown'],
        map['entities_id'],
      ], fallback: 'Sin entidad'),
      isActive: _stringValue(map['is_active']) != '0',
      profileName: _firstNonEmpty([
        map['profiles_id'],
        map['profiles_id_dropdown'],
      ]),
      employeeNumber: _stringValue(map['registration_number']),
      title: _firstNonEmpty([
        map['usertitles_id'],
        map['usertitles_id_dropdown'],
      ]),
      location: _firstNonEmpty([
        map['locations_id_dropdown'],
        map['locations_id'],
      ]),
      department: _firstNonEmpty([map['groups_id_dropdown'], map['groups_id']]),
      company: _firstNonEmpty([
        map['entities_id_dropdown'],
        map['entities_id'],
      ], fallback: 'Sin entidad'),
      comment: _stringValue(map['comment']),
      raw: Map<String, dynamic>.from(map),
    );
  }

  final int id;
  final String login;
  final String displayName;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String entity;
  final bool isActive;
  final String profileName;
  final String employeeNumber;
  final String title;
  final String location;
  final String department;
  final String company;
  final String comment;
  final Map<String, dynamic> raw;
}

class ResguardoAssetLink {
  const ResguardoAssetLink({
    required this.linkId,
    required this.assetId,
    required this.itemType,
    required this.typeLabel,
    required this.name,
    required this.serial,
    required this.inventoryNumber,
  });

  final int linkId;
  final int assetId;
  final String itemType;
  final String typeLabel;
  final String name;
  final String serial;
  final String inventoryNumber;
}

class TicketRecord {
  const TicketRecord({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    required this.urgency,
    required this.impact,
    required this.entity,
    required this.requester,
    required this.requesterId,
    required this.date,
    required this.raw,
  });

  factory TicketRecord.fromMap(Map<String, dynamic> map) {
    return TicketRecord(
      id: _tryParseInt(map['id']) ?? 0,
      title: _firstNonEmpty([map['name']], fallback: 'Ticket sin titulo'),
      description: _stringValue(map['content']),
      status: _describeTicketStatus(map['status']),
      priority: _describeTicketScale(map['priority']),
      urgency: _describeTicketScale(map['urgency']),
      impact: _describeTicketScale(map['impact']),
      entity: _firstNonEmpty([
        map['entities_id_dropdown'],
        map['entities_id'],
      ], fallback: 'Sin entidad'),
      requester: _firstNonEmpty([
        map['users_id_recipient_dropdown'],
        map['users_id_recipient'],
        map['users_id_lastupdater_dropdown'],
      ], fallback: 'Sin solicitante'),
      requesterId: _tryParseInt(
        _firstNonEmpty([
          map['users_id_recipient'],
          map['users_id'],
          map['users_id_lastupdater'],
        ]),
      ),
      date: _firstNonEmpty([map['date'], map['date_creation']]),
      raw: Map<String, dynamic>.from(map),
    );
  }

  final int id;
  final String title;
  final String description;
  final String status;
  final String priority;
  final String urgency;
  final String impact;
  final String entity;
  final String requester;
  final int? requesterId;
  final String date;
  final Map<String, dynamic> raw;
}

class ResguardoRecord {
  const ResguardoRecord({
    required this.ticket,
    required this.code,
    required this.movementType,
    required this.loanType,
    required this.location,
    required this.department,
    required this.position,
    required this.site,
    required this.company,
    required this.approvedBy,
    required this.returnDate,
    required this.observations,
    required this.assetLinks,
    required this.signatureStatus,
    required this.receiptStatus,
  });

  final TicketRecord ticket;
  final String code;
  final String movementType;
  final String loanType;
  final String location;
  final String department;
  final String position;
  final String site;
  final String company;
  final String approvedBy;
  final String returnDate;
  final String observations;
  final List<ResguardoAssetLink> assetLinks;
  final SignatureStatus signatureStatus;
  final ReceiptStatus receiptStatus;

  DateTime? get returnDateValue => DateTime.tryParse(returnDate);

  bool get isReturned => receiptStatus == ReceiptStatus.returned;

  bool get isOverdue {
    final date = returnDateValue;
    if (date == null || isReturned) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return date.isBefore(today);
  }

  bool get isDueSoon {
    final date = returnDateValue;
    if (date == null || isReturned || isOverdue) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return !date.isBefore(today) &&
        !date.isAfter(today.add(const Duration(days: 7)));
  }
}

class HistoryRecord {
  const HistoryRecord({
    required this.id,
    required this.label,
    required this.description,
    required this.itemType,
    required this.itemId,
    required this.userName,
    required this.date,
    required this.entitiesId,
    required this.raw,
  });

  factory HistoryRecord.fromMap(Map<String, dynamic> map) {
    return HistoryRecord(
      id: _tryParseInt(map['id']) ?? 0,
      label: _firstNonEmpty([
        map['linked_action'],
        map['itemtype'],
        map['id_search_option'],
      ], fallback: 'Movimiento'),
      description: _firstNonEmpty([
        map['new_value'],
        map['old_value'],
        map['itemtype_link'],
      ], fallback: 'Sin descripcion'),
      itemType: _stringValue(map['itemtype']),
      itemId: _tryParseInt(map['items_id']),
      userName: _firstNonEmpty([
        map['user_name'],
        map['users_id'],
      ], fallback: 'Sistema'),
      date: _firstNonEmpty([map['date_mod'], map['date_creation']]),
      entitiesId: _tryParseInt(map['entities_id']),
      raw: Map<String, dynamic>.from(map),
    );
  }

  final int id;
  final String label;
  final String description;
  final String itemType;
  final int? itemId;
  final String userName;
  final String date;
  final int? entitiesId;
  final Map<String, dynamic> raw;
}

String _normalizeServerUrl(String value) {
  var normalized = value.trim();
  if (normalized.isEmpty) return normalized;
  if (!normalized.startsWith('http://') && !normalized.startsWith('https://')) {
    final lower = normalized.toLowerCase();
    final isLoopback =
        lower.startsWith('localhost') ||
        lower.startsWith('127.0.0.1') ||
        lower.startsWith('[::1]');
    normalized = '${isLoopback ? 'http' : 'https'}://$normalized';
  }

  return normalized;
}

String _describeAssetType(String itemType) {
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
    case 'Enclosure':
      return 'Recinto';
    case 'PassiveDCEquipment':
      return 'Equipo pasivo';
    case 'Cable':
      return 'Cable';
    case 'Consumable':
      return 'Consumible';
    case 'Cartridge':
      return 'Cartucho';
    default:
      return itemType;
  }
}

int? _tryParseInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  return int.tryParse(value.toString());
}

String _stringValue(Object? value) {
  if (value == null) return '';
  return value.toString().trim();
}

String _firstNonEmpty(Iterable<Object?> values, {String fallback = ''}) {
  for (final value in values) {
    final text = _stringValue(value);
    if (text.isNotEmpty && text.toLowerCase() != 'null') {
      return text;
    }
  }
  return fallback;
}

String _describeTicketStatus(Object? value) {
  switch (_tryParseInt(value)) {
    case 1:
      return 'Nuevo';
    case 2:
      return 'En proceso';
    case 3:
      return 'Pendiente';
    case 4:
      return 'Resuelto';
    case 5:
      return 'Cerrado';
    case 6:
      return 'Aceptado';
    default:
      return _stringValue(value).isEmpty ? 'Sin estado' : _stringValue(value);
  }
}

String _describeTicketScale(Object? value) {
  switch (_tryParseInt(value)) {
    case 1:
      return 'Muy baja';
    case 2:
      return 'Baja';
    case 3:
      return 'Media';
    case 4:
      return 'Alta';
    case 5:
      return 'Muy alta';
    case 6:
      return 'Critica';
    default:
      return _stringValue(value).isEmpty ? 'N/D' : _stringValue(value);
  }
}

ReceiptStatus parseReceiptStatus(
  Object? value,
  SignatureStatus signatureStatus,
) {
  final normalized = _stringValue(value).toLowerCase();
  if (normalized.contains('devuelto')) return ReceiptStatus.returned;
  if (normalized.contains('cancel')) return ReceiptStatus.cancelled;
  if (normalized.contains('documento') || normalized.contains('escaneado')) {
    return ReceiptStatus.signedDocumentUploaded;
  }
  if (normalized.contains('firma pendiente')) {
    return ReceiptStatus.pendingSignature;
  }
  if (signatureStatus == SignatureStatus.pending) {
    return ReceiptStatus.pendingSignature;
  }
  return ReceiptStatus.active;
}
