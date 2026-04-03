// Modelo para artículos del inventario
class InventoryItem {
  final String id;
  final String name;
  final String description;
  final int quantity;
  final String category;
  final DateTime dateAdded;
  final String? location;

  InventoryItem({
    required this.id,
    required this.name,
    required this.description,
    required this.quantity,
    required this.category,
    required this.dateAdded,
    this.location,
  });
}
