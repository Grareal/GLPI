// Modelo para Assets de GLPI, compatible con InventoryItem
import 'inventory_item.dart';

class GlpiAsset {
  final int id;
  final String name;
  final String? serial;
  final String? otherserial;
  final String entitiesId;
  final String statesId;
  final String? location;
  final String? description;

  GlpiAsset({
    required this.id,
    required this.name,
    this.serial,
    this.otherserial,
    required this.entitiesId,
    required this.statesId,
    this.location,
    this.description,
  });

  factory GlpiAsset.fromJson(Map<String, dynamic> json) {
    return GlpiAsset(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      serial: json['serial'],
      otherserial: json['otherserial'],
      entitiesId: json['entities_id']?.toString() ?? '',
      statesId: json['states_id']?.toString() ?? '',
      location: json['locations_id']?.toString(),
      description: json['comment'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'input': {
        'name': name,
        'serial': serial,
        'otherserial': otherserial,
        'entities_id': entitiesId,
        'states_id': statesId,
        'locations_id': location,
        'comment': description,
      }
    };
  }

  // Map to InventoryItem
  InventoryItem toInventoryItem(String itemId) {
    return InventoryItem(
      id: itemId,
      name: name,
      description: description ?? '',
      quantity: 1, // GLPI assets son únicos
      category: 'GLPI Asset',
      dateAdded: DateTime.now(),
      location: location,
    );
  }
}
