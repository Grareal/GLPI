class ManualUserCapture {
  const ManualUserCapture({
    required this.name,
    required this.employeeNumber,
    required this.email,
    required this.location,
    required this.entity,
    required this.observations,
    this.pendingValidation = true,
  });

  factory ManualUserCapture.fromJson(Map<String, dynamic> json) {
    return ManualUserCapture(
      name: json['name']?.toString() ?? '',
      employeeNumber: json['employeeNumber']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      entity: json['entity']?.toString() ?? '',
      observations: json['observations']?.toString() ?? '',
      pendingValidation: json['pendingValidation'] != false,
    );
  }

  final String name;
  final String employeeNumber;
  final String email;
  final String location;
  final String entity;
  final String observations;
  final bool pendingValidation;

  Map<String, dynamic> toJson() => {
    'name': name,
    'employeeNumber': employeeNumber,
    'email': email,
    'location': location,
    'entity': entity,
    'observations': observations,
    'pendingValidation': pendingValidation,
  };
}

class ManualAssetCapture {
  const ManualAssetCapture({
    required this.inventoryNumber,
    required this.serial,
    required this.type,
    required this.manufacturer,
    required this.model,
    required this.location,
    required this.observations,
    this.pendingValidation = true,
  });

  factory ManualAssetCapture.fromJson(Map<String, dynamic> json) {
    return ManualAssetCapture(
      inventoryNumber: json['inventoryNumber']?.toString() ?? '',
      serial: json['serial']?.toString() ?? '',
      type: json['type']?.toString() ?? 'Computer',
      manufacturer: json['manufacturer']?.toString() ?? '',
      model: json['model']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      observations: json['observations']?.toString() ?? '',
      pendingValidation: json['pendingValidation'] != false,
    );
  }

  final String inventoryNumber;
  final String serial;
  final String type;
  final String manufacturer;
  final String model;
  final String location;
  final String observations;
  final bool pendingValidation;

  Map<String, dynamic> toJson() => {
    'inventoryNumber': inventoryNumber,
    'serial': serial,
    'type': type,
    'manufacturer': manufacturer,
    'model': model,
    'location': location,
    'observations': observations,
    'pendingValidation': pendingValidation,
  };
}

enum ReconciliationStatus { exact, possible, ambiguous, conflict, notFound }

class ReconciliationCandidate {
  const ReconciliationCandidate({
    required this.id,
    required this.label,
    required this.matchedBy,
  });

  final int id;
  final String label;
  final String matchedBy;
}

class ReconciliationResult {
  const ReconciliationResult({
    required this.status,
    this.match,
    this.candidates = const [],
    this.message = '',
  });

  final ReconciliationStatus status;
  final ReconciliationCandidate? match;
  final List<ReconciliationCandidate> candidates;
  final String message;

  bool get canLinkAutomatically =>
      status == ReconciliationStatus.exact && match != null;
}
