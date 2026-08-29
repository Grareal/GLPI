import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/models/glpi_models.dart';
import 'package:inventoryfront/screens/glpi_asset_detail_screen.dart';
import 'package:inventoryfront/screens/glpi_user_detail_screen.dart';
import 'package:inventoryfront/services/receipt_history_repository.dart';

void main() {
  testWidgets('detalle de usuario presenta todos los campos requeridos', (
    tester,
  ) async {
    final user = GlpiUserRecord.fromMap(const <String, dynamic>{
      'id': 19,
      'name': 'uat.usuario',
      'firstname': 'Ana',
      'realname': 'Nunez',
      'email': 'ana.uat@example.test',
      'phone': '5550100',
      'entities_id_dropdown': 'Entidad UAT',
      'locations_id_dropdown': 'Ubicacion UAT',
      'profiles_id_dropdown': 'Tecnico limitado',
      'registration_number': 'COL-19',
      'usertitles_id_dropdown': 'Soporte',
      'is_active': 1,
    });
    await tester.pumpWidget(
      MaterialApp(
        home: GlpiUserDetailScreen(
          user: user,
          historyLoader: _emptyHistory,
          detailLoader: () async => user,
        ),
      ),
    );
    await tester.pump();

    for (final label in const [
      'Nombre: Ana Nunez',
      'Login: uat.usuario',
      'Correo: ana.uat@example.test',
      'Entidad: Entidad UAT',
      'Ubicacion: Ubicacion UAT',
      'Perfil: Tecnico limitado',
      'Estado: Activo',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('detalle de activo presenta identidad y relaciones completas', (
    tester,
  ) async {
    final asset = InventoryAsset.fromMap(const <String, dynamic>{
      'id': 300,
      'name': 'Equipo UAT',
      'serial': 'SER-300',
      'otherserial': 'INV-300',
      'computermodels_id_dropdown': 'Latitude UAT',
      'manufacturers_id_dropdown': 'Dell UAT',
      'states_id_dropdown': 'En uso',
      'locations_id_dropdown': 'Ubicacion UAT',
      'users_id_dropdown': 'Ana Nunez',
      'entities_id_dropdown': 'Entidad UAT',
    }, itemType: 'Computer');
    await tester.pumpWidget(
      MaterialApp(
        home: GlpiAssetDetailScreen(
          asset: asset,
          historyLoader: _emptyHistory,
          detailLoader: () async => asset,
        ),
      ),
    );
    await tester.pump();

    for (final label in const [
      'Nombre: Equipo UAT',
      'Tipo: Computadora',
      'Inventario: INV-300',
      'Serie: SER-300',
      'Modelo: Latitude UAT',
      'Marca: Dell UAT',
      'Estado: En uso',
      'Ubicacion: Ubicacion UAT',
      'Asignado a: Ana Nunez',
      'Entidad: Entidad UAT',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}

Future<ReceiptHistoryPage> _emptyHistory(int _) async =>
    const ReceiptHistoryPage(items: [], hasMore: false);
