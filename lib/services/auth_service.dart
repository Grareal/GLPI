import 'package:flutter/foundation.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  static const String easterEggUsername = 'PENEDEBURROPELUDO';
  static const String easterEggPassword = 'MOTOTO123';
  static const String easterEggUsernameAlt = 'PARRA';
  static const String easterEggPasswordAlt = '123';

  final ValueNotifier<String?> currentUser = ValueNotifier<String?>(null);
  bool _easterEggUnlocked = false;

  bool get isEasterEggUser =>
      _easterEggUnlocked &&
      (currentUser.value == easterEggUsername ||
          currentUser.value == easterEggUsernameAlt);

  Future<bool> login(String username, String password) async {
    await Future.delayed(const Duration(seconds: 1));

    final trimmedUsername = username.trim();
    final trimmedPassword = password.trim();

    if (trimmedUsername.isEmpty || trimmedPassword.isEmpty) {
      return false;
    }

    _easterEggUnlocked =
        (trimmedUsername == easterEggUsername &&
                trimmedPassword == easterEggPassword) ||
            (trimmedUsername == easterEggUsernameAlt &&
                trimmedPassword == easterEggPasswordAlt);
    currentUser.value = trimmedUsername;
    return true;
  }

  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 250));
    _easterEggUnlocked = false;
    currentUser.value = null;
  }

  bool isAuthenticated() {
    return currentUser.value != null;
  }

  String? getCurrentUser() {
    return currentUser.value;
  }
}
