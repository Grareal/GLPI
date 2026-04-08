import 'package:flutter/material.dart';
import '../screens/index.dart';

class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String home = '/home';
  static const String receipts = '/receipts';
  static const String inventory = '/inventory';
  static const String users = '/users';
  static const String newReceipt = '/new_receipt';
  static const String newUser = '/new_user';
  static const String history = '/history';
  static const String appSettings = '/settings';
  static const String secretGame = '/secret_game';
  static const String survivorGame = '/survivor_game';

  static Route<dynamic> generateRoute(RouteSettings routeSettings) {
    switch (routeSettings.name) {
      case splash:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case home:
        return MaterialPageRoute(builder: (_) => const HomeScreen());
      case receipts:
        return MaterialPageRoute(builder: (_) => const ReceiptsScreen());
      case inventory:
        return MaterialPageRoute(builder: (_) => const InventoryScreen());
      case users:
        return MaterialPageRoute(builder: (_) => const UsersScreen());
      case newReceipt:
        return MaterialPageRoute(builder: (_) => const NewReceiptScreen());
      case newUser:
        return MaterialPageRoute(builder: (_) => const NewUserScreen());
      case history:
        return MaterialPageRoute(builder: (_) => const HistoryScreen());
      case appSettings:
        return MaterialPageRoute(builder: (_) => const SettingsScreen());
      case secretGame:
        return MaterialPageRoute(builder: (_) => const SecretGameScreen());
      case survivorGame:
        return MaterialPageRoute(builder: (_) => const SurvivorGameScreen());
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('No route defined for ${routeSettings.name}'),
            ),
          ),
        );
    }
  }
}
