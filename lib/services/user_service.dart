// Servicio para gestionar usuarios
class UserService {
  // Obtener todos los usuarios
  Future<List<Map<String, dynamic>>> getUsers() async {
    await Future.delayed(const Duration(seconds: 1));
    return [
      {
        'id': '1',
        'name': 'Jose Diaz',
        'email': 'jose@example.com',
        'role': 'Administrador',
        'status': 'Activo',
      },
      {
        'id': '2',
        'name': 'Maria Lopez',
        'email': 'maria@example.com',
        'role': 'Usuario',
        'status': 'Activo',
      },
    ];
  }

  // Crear nuevo usuario
  Future<bool> createUser(Map<String, dynamic> user) async {
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }

  // Actualizar usuario
  Future<bool> updateUser(String userId, Map<String, dynamic> user) async {
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }

  // Eliminar usuario
  Future<bool> deleteUser(String userId) async {
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }

  // Obtener usuario por ID
  Future<Map<String, dynamic>?> getUserById(String userId) async {
    await Future.delayed(const Duration(seconds: 1));
    return null;
  }
}
