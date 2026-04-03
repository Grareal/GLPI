// Servicio para gestionar resguardos
class ReceiptService {
  // Obtener todos los resguardos
  Future<List<Map<String, dynamic>>> getReceipts() async {
    await Future.delayed(const Duration(seconds: 1));
    return [
      {
        'id': '001',
        'user': 'Jose Diaz',
        'date': '2024-04-01',
        'items': 5,
        'status': 'Completado',
      },
      {
        'id': '002',
        'user': 'Maria Lopez',
        'date': '2024-04-02',
        'items': 3,
        'status': 'Pendiente',
      },
    ];
  }

  // Crear un nuevo resguardo
  Future<bool> createReceipt(Map<String, dynamic> receipt) async {
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }

  // Actualizar un resguardo
  Future<bool> updateReceipt(String id, Map<String, dynamic> receipt) async {
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }

  // Eliminar un resguardo
  Future<bool> deleteReceipt(String id) async {
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }
}
