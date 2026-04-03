// Modelo de usuario para la app
class User {
  final String id;
  final String username;
  final String email;
  final String role;
  final DateTime lastLogin;

  User({
    required this.id,
    required this.username,
    required this.email,
    required this.role,
    required this.lastLogin,
  });

  factory User.empty() {
    return User(
      id: '',
      username: '',
      email: '',
      role: 'user',
      lastLogin: DateTime.now(),
    );
  }
}
