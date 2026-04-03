// Servicio de autenticación (mock sin base de datos)
class AuthService {
  // Simular login
  Future<bool> login(String username, String password) async {
    await Future.delayed(const Duration(seconds: 1));
    
    // Validación simple para demostración
    if (username.isNotEmpty && password.isNotEmpty) {
      return true;
    }
    return false;
  }

  // Simular logout
  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 500));
  }

  // Verificar si el usuario está autenticado
  bool isAuthenticated() {
    // En una app real, verificarías el token en SharedPreferences o similar
    return false;
  }

  // Obtener el usuario actual
  String? getCurrentUser() {
    // Mock data
    return null;
  }
}
