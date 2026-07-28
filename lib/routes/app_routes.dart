import 'package:flutter/material.dart';
import '../models/glpi_models.dart';
import '../models/legacy_models.dart';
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
import '../screens/legacy_articulo_detail_screen.dart';
import '../screens/legacy_employee_screen.dart';
import '../screens/legacy_facturas_screen.dart';
import '../screens/legacy_home_screen.dart';
import '../screens/legacy_inventory_screen.dart';
import '../screens/legacy_resguardos_screen.dart';
import '../screens/splash_screen.dart';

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

  static const String legacyHome = '/legacy';
  static const String legacyInventory = '/legacy/inventory';
  static const String legacyResguardos = '/legacy/resguardos';
  static const String legacyEmployee = '/legacy/employee';
  static const String legacyFacturas = '/legacy/facturas';
  static const String legacyArticuloDetail = '/legacy/articulo';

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
      case legacyHome:
        return MaterialPageRoute(builder: (_) => const LegacyHomeScreen());
      case legacyInventory:
        return MaterialPageRoute(builder: (_) => const LegacyInventoryScreen());
      case legacyResguardos:
        return MaterialPageRoute(builder: (_) => const LegacyResguardosScreen());
      case legacyEmployee:
        return MaterialPageRoute(builder: (_) => const LegacyEmployeeScreen());
      case legacyFacturas:
        return MaterialPageRoute(builder: (_) => const LegacyFacturasScreen());
      case legacyArticuloDetail:
        final articulo = routeSettings.arguments as LegacyArticulo;
        return MaterialPageRoute(
          builder: (_) => LegacyArticuloDetailScreen(articulo: articulo),
        );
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