import 'package:flutter/material.dart';
import '../models/glpi_models.dart';
import '../screens/glpi_history_screen.dart';
import '../screens/glpi_home_screen.dart';
import '../screens/glpi_inventory_screen.dart';
import '../screens/glpi_login_screen.dart';
import '../screens/glpi_new_receipt_screen.dart';
import '../screens/glpi_new_user_screen.dart';
import '../screens/glpi_receipts_screen.dart';
import '../screens/glpi_settings_screen.dart';
import '../screens/glpi_users_screen.dart';
import '../screens/glpi_receipt_detail_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/survivor_game_screen.dart';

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
  static const String receiptDetail = '/receipt_detail';
  static const String survivorGame = '/survivor_game';

  static Route<dynamic> generateRoute(RouteSettings routeSettings) {
    switch (routeSettings.name) {
      case splash:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case login:
        return MaterialPageRoute(builder: (_) => const GlpiLoginScreen());
      case home:
        return MaterialPageRoute(builder: (_) => const GlpiHomeScreen());
      case receipts:
        return MaterialPageRoute(builder: (_) => const GlpiReceiptsScreen());
      case inventory:
        return MaterialPageRoute(builder: (_) => const GlpiInventoryScreen());
      case users:
        return MaterialPageRoute(builder: (_) => const GlpiUsersScreen());
      case newReceipt:
        return MaterialPageRoute(builder: (_) => const GlpiNewReceiptScreen());
      case newUser:
        return MaterialPageRoute(builder: (_) => const GlpiNewUserScreen());
      case history:
        return MaterialPageRoute(builder: (_) => const GlpiHistoryScreen());
      case appSettings:
        return MaterialPageRoute(builder: (_) => const GlpiSettingsScreen());
      case receiptDetail:
        final record = routeSettings.arguments as ResguardoRecord;
        return MaterialPageRoute(
          builder: (_) => GlpiReceiptDetailScreen(record: record),
        );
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
