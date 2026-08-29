import 'offline_reference_models.dart';

class ReceiptSyncException implements Exception {
  const ReceiptSyncException(
    this.message, {
    required this.retryable,
    this.statusCode,
  });

  const ReceiptSyncException.retryable(String message, {int? statusCode})
    : this(message, retryable: true, statusCode: statusCode);

  const ReceiptSyncException.permanent(String message, {int? statusCode})
    : this(message, retryable: false, statusCode: statusCode);

  final String message;
  final bool retryable;
  final int? statusCode;

  @override
  String toString() => message;
}

enum ReceiptSyncStage {
  pendingValidation,
  pending,
  validatingAssets,
  creatingRemote,
  remoteCreated,
  linkingAssets,
  assigningAssets,
  uploadingDocument,
  linkingDocument,
  readyToEmail,
  completed,
  failedRetryable,
  failedPermanent,
  cancelled,
}

extension ReceiptSyncStageStorage on ReceiptSyncStage {
  String get storageValue => switch (this) {
    ReceiptSyncStage.pendingValidation => 'PENDING_VALIDATION',
    ReceiptSyncStage.pending => 'PENDING',
    ReceiptSyncStage.validatingAssets => 'VALIDATING_ASSETS',
    ReceiptSyncStage.creatingRemote => 'CREATING_REMOTE',
    ReceiptSyncStage.remoteCreated => 'REMOTE_CREATED',
    ReceiptSyncStage.linkingAssets => 'LINKING_ASSETS',
    ReceiptSyncStage.assigningAssets => 'ASSIGNING_ASSETS',
    ReceiptSyncStage.uploadingDocument => 'UPLOADING_DOCUMENT',
    ReceiptSyncStage.linkingDocument => 'LINKING_DOCUMENT',
    ReceiptSyncStage.readyToEmail => 'READY_TO_EMAIL',
    ReceiptSyncStage.completed => 'COMPLETED',
    ReceiptSyncStage.failedRetryable => 'FAILED_RETRYABLE',
    ReceiptSyncStage.failedPermanent => 'FAILED_PERMANENT',
    ReceiptSyncStage.cancelled => 'CANCELLED',
  };

  static ReceiptSyncStage parse(Object? value) {
    final normalized = value?.toString().trim().toUpperCase();
    return ReceiptSyncStage.values.firstWhere(
      (stage) => stage.storageValue == normalized,
      orElse: () => ReceiptSyncStage.pending,
    );
  }
}

class ReceiptSyncAsset {
  const ReceiptSyncAsset({
    required this.itemType,
    required this.id,
    required this.name,
    this.originalOwnerId,
    this.originalOwnerName = '',
    this.manualCapture,
  });

  factory ReceiptSyncAsset.fromJson(Map<String, dynamic> json) {
    return ReceiptSyncAsset(
      itemType:
          json['itemType']?.toString() ??
          json['itemtype']?.toString() ??
          'Computer',
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: json['name']?.toString() ?? '',
      originalOwnerId: int.tryParse(json['originalOwnerId']?.toString() ?? ''),
      originalOwnerName: json['originalOwnerName']?.toString() ?? '',
      manualCapture: json['manualCapture'] is Map
          ? ManualAssetCapture.fromJson(
              Map<String, dynamic>.from(json['manualCapture'] as Map),
            )
          : null,
    );
  }

  final String itemType;
  final int id;
  final String name;
  final int? originalOwnerId;
  final String originalOwnerName;
  final ManualAssetCapture? manualCapture;

  bool get pendingValidation => manualCapture?.pendingValidation == true;

  String get key => '$itemType#$id';

  Map<String, dynamic> toJson() => {
    'itemType': itemType,
    'id': id,
    'name': name,
    'originalOwnerId': originalOwnerId,
    'originalOwnerName': originalOwnerName,
    'manualCapture': manualCapture?.toJson(),
  };

  ReceiptSyncAsset reconciled({required String itemType, required int id}) {
    return ReceiptSyncAsset(
      itemType: itemType,
      id: id,
      name: name,
      originalOwnerId: originalOwnerId,
      originalOwnerName: originalOwnerName,
    );
  }
}

class ReceiptSyncDocument {
  const ReceiptSyncDocument({
    required this.filename,
    required this.localPath,
    required this.sha256,
    required this.byteLength,
    this.inlineBase64,
    this.signaturePaths = const <String, String>{},
    this.signatureSha256 = const <String, String>{},
    this.signatureInlineBase64 = const <String, String>{},
  });

  factory ReceiptSyncDocument.fromJson(Map<String, dynamic> json) {
    return ReceiptSyncDocument(
      filename: json['filename']?.toString() ?? '',
      localPath: json['localPath']?.toString() ?? '',
      sha256: json['sha256']?.toString() ?? '',
      byteLength: int.tryParse(json['byteLength']?.toString() ?? '') ?? 0,
      inlineBase64: json['inlineBase64']?.toString(),
      signaturePaths: _stringMap(json['signaturePaths']),
      signatureSha256: _stringMap(json['signatureSha256']),
      signatureInlineBase64: _stringMap(json['signatureInlineBase64']),
    );
  }

  final String filename;
  final String localPath;
  final String sha256;
  final int byteLength;
  final String? inlineBase64;
  final Map<String, String> signaturePaths;
  final Map<String, String> signatureSha256;
  final Map<String, String> signatureInlineBase64;

  Map<String, dynamic> toJson() => {
    'filename': filename,
    'localPath': localPath,
    'sha256': sha256,
    'byteLength': byteLength,
    'inlineBase64': inlineBase64,
    'signaturePaths': signaturePaths,
    'signatureSha256': signatureSha256,
    'signatureInlineBase64': signatureInlineBase64,
  };
}

class ReceiptSyncJob {
  const ReceiptSyncJob({
    required this.localUuid,
    required this.code,
    required this.ticketInput,
    required this.requesterUserId,
    required this.requesterName,
    required this.assets,
    required this.fieldTimestamp,
    required this.createdAt,
    required this.updatedAt,
    this.document,
    this.manualUser,
    this.shouldSendEmail = false,
    this.stage = ReceiptSyncStage.pending,
    this.resumeStage,
    this.remoteTicketId,
    this.remoteDocumentId,
    this.linkedAssetKeys = const <String>{},
    this.assignedAssetKeys = const <String>{},
    this.documentLinkKeys = const <String>{},
    this.emailSent = false,
    this.attempts = 0,
    this.nextRetryAt,
    this.lastError,
  });

  factory ReceiptSyncJob.fromJson(Map<String, dynamic> json) {
    final assets = (json['assets'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (item) => ReceiptSyncAsset.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
    final documentJson = json['document'];
    return ReceiptSyncJob(
      localUuid: json['localUuid']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      ticketInput: Map<String, dynamic>.from(
        json['ticketInput'] as Map? ?? const <String, dynamic>{},
      ),
      requesterUserId:
          int.tryParse(json['requesterUserId']?.toString() ?? '') ?? 0,
      requesterName: json['requesterName']?.toString() ?? '',
      assets: assets,
      fieldTimestamp:
          DateTime.tryParse(json['fieldTimestamp']?.toString() ?? '') ??
          DateTime.now(),
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
      document: documentJson is Map
          ? ReceiptSyncDocument.fromJson(
              Map<String, dynamic>.from(documentJson),
            )
          : null,
      manualUser: json['manualUser'] is Map
          ? ManualUserCapture.fromJson(
              Map<String, dynamic>.from(json['manualUser'] as Map),
            )
          : null,
      shouldSendEmail: json['shouldSendEmail'] == true,
      stage: ReceiptSyncStageStorage.parse(json['stage']),
      resumeStage: json['resumeStage'] == null
          ? null
          : ReceiptSyncStageStorage.parse(json['resumeStage']),
      remoteTicketId: int.tryParse(json['remoteTicketId']?.toString() ?? ''),
      remoteDocumentId: int.tryParse(
        json['remoteDocumentId']?.toString() ?? '',
      ),
      linkedAssetKeys: _stringSet(json['linkedAssetKeys']),
      assignedAssetKeys: _stringSet(json['assignedAssetKeys']),
      documentLinkKeys: _stringSet(json['documentLinkKeys']),
      emailSent: json['emailSent'] == true,
      attempts: int.tryParse(json['attempts']?.toString() ?? '') ?? 0,
      nextRetryAt: DateTime.tryParse(json['nextRetryAt']?.toString() ?? ''),
      lastError: json['lastError']?.toString(),
    );
  }

  final String localUuid;
  final String code;
  final Map<String, dynamic> ticketInput;
  final int requesterUserId;
  final String requesterName;
  final List<ReceiptSyncAsset> assets;
  final DateTime fieldTimestamp;
  final DateTime createdAt;
  final DateTime updatedAt;
  final ReceiptSyncDocument? document;
  final ManualUserCapture? manualUser;
  final bool shouldSendEmail;
  final ReceiptSyncStage stage;
  final ReceiptSyncStage? resumeStage;
  final int? remoteTicketId;
  final int? remoteDocumentId;
  final Set<String> linkedAssetKeys;
  final Set<String> assignedAssetKeys;
  final Set<String> documentLinkKeys;
  final bool emailSent;
  final int attempts;
  final DateTime? nextRetryAt;
  final String? lastError;

  bool get isTerminal =>
      stage == ReceiptSyncStage.completed ||
      stage == ReceiptSyncStage.failedPermanent ||
      stage == ReceiptSyncStage.cancelled;

  bool get pendingValidation =>
      manualUser?.pendingValidation == true ||
      assets.any((asset) => asset.pendingValidation || asset.id <= 0);

  ReceiptSyncJob copyWith({
    ReceiptSyncStage? stage,
    ReceiptSyncStage? resumeStage,
    bool clearResumeStage = false,
    int? remoteTicketId,
    int? remoteDocumentId,
    Set<String>? linkedAssetKeys,
    Set<String>? assignedAssetKeys,
    Set<String>? documentLinkKeys,
    bool? emailSent,
    int? attempts,
    DateTime? nextRetryAt,
    bool clearNextRetryAt = false,
    String? lastError,
    bool clearLastError = false,
    DateTime? updatedAt,
    ReceiptSyncDocument? document,
    int? requesterUserId,
    ManualUserCapture? manualUser,
    bool clearManualUser = false,
    List<ReceiptSyncAsset>? assets,
    Map<String, dynamic>? ticketInput,
  }) {
    return ReceiptSyncJob(
      localUuid: localUuid,
      code: code,
      ticketInput: ticketInput ?? this.ticketInput,
      requesterUserId: requesterUserId ?? this.requesterUserId,
      requesterName: requesterName,
      assets: assets ?? this.assets,
      fieldTimestamp: fieldTimestamp,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      document: document ?? this.document,
      manualUser: clearManualUser ? null : manualUser ?? this.manualUser,
      shouldSendEmail: shouldSendEmail,
      stage: stage ?? this.stage,
      resumeStage: clearResumeStage ? null : resumeStage ?? this.resumeStage,
      remoteTicketId: remoteTicketId ?? this.remoteTicketId,
      remoteDocumentId: remoteDocumentId ?? this.remoteDocumentId,
      linkedAssetKeys: linkedAssetKeys ?? this.linkedAssetKeys,
      assignedAssetKeys: assignedAssetKeys ?? this.assignedAssetKeys,
      documentLinkKeys: documentLinkKeys ?? this.documentLinkKeys,
      emailSent: emailSent ?? this.emailSent,
      attempts: attempts ?? this.attempts,
      nextRetryAt: clearNextRetryAt ? null : nextRetryAt ?? this.nextRetryAt,
      lastError: clearLastError ? null : lastError ?? this.lastError,
    );
  }

  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'localUuid': localUuid,
    'code': code,
    'ticketInput': ticketInput,
    'requesterUserId': requesterUserId,
    'requesterName': requesterName,
    'assets': assets.map((asset) => asset.toJson()).toList(),
    'fieldTimestamp': fieldTimestamp.toUtc().toIso8601String(),
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'document': document?.toJson(),
    'manualUser': manualUser?.toJson(),
    'shouldSendEmail': shouldSendEmail,
    'stage': stage.storageValue,
    'resumeStage': resumeStage?.storageValue,
    'remoteTicketId': remoteTicketId,
    'remoteDocumentId': remoteDocumentId,
    'linkedAssetKeys': linkedAssetKeys.toList()..sort(),
    'assignedAssetKeys': assignedAssetKeys.toList()..sort(),
    'documentLinkKeys': documentLinkKeys.toList()..sort(),
    'emailSent': emailSent,
    'attempts': attempts,
    'nextRetryAt': nextRetryAt?.toUtc().toIso8601String(),
    'lastError': lastError,
  };
}

Set<String> _stringSet(Object? value) {
  return (value as List? ?? const []).map((item) => item.toString()).toSet();
}

Map<String, String> _stringMap(Object? value) {
  if (value is! Map) return const <String, String>{};
  return value.map((key, item) => MapEntry(key.toString(), item.toString()));
}
