// Servicio para gestionar inventario
class InventoryService {
  // Obtener todos los artículos
  Future<List<Map<String, dynamic>>> getItems() async {
    await Future.delayed(const Duration(seconds: 1));
    return [
      {
        'id': '1',
        'name': 'Laptop HP',
        'category': 'Electrónica',
        'quantity': 5,
        'status': 'En Stock',
      },
      {
        'id': '2',
        'name': 'Monitor LG 24"',
        'category': 'Electrónica',
        'quantity': 3,
        'status': 'En Stock',
      },
    ];
  }

  // Agregar un nuevo artículo
  Future<bool> addItem(Map<String, dynamic> item) async {
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }

  // Actualizar cantidad
  Future<bool> updateQuantity(String itemId, int newQuantity) async {
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }

  // Eliminar artículo
  Future<bool> deleteItem(String itemId) async {
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }

  // Buscar artículos por nombre o categoría
  Future<List<Map<String, dynamic>>> searchItems(String query) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return [];
  }
}
