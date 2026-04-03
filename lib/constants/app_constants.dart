// Constantes de la aplicación

class AppConstants {
  // App Info
  static const String appName = 'Inventory Management';
  static const String appVersion = '1.0.0';

  // Durations
  static const Duration animationDuration = Duration(milliseconds: 300);
  static const Duration splashDuration = Duration(seconds: 2);

  // Strings - Authentication
  static const String welcome = '¡Bienvenido!';
  static const String loginSuccess = 'Sesión iniciada correctamente';
  static const String loginError = 'Error al iniciar sesión';
  static const String logoutSuccess = 'Sesión cerrada';

  // Strings - General
  static const String noData = 'Sin datos disponibles';
  static const String loading = 'Cargando...';
  static const String error = 'Ocurrió un error';
  static const String success = 'Operación exitosa';

  // Validation
  static const int minPasswordLength = 6;
  static const int maxNameLength = 50;
}
