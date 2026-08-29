import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/database/app_database.dart';
import 'package:inventoryfront/services/glpi_inventory_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'activo creado queda visible de inmediato en inventario local',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      Map<String, dynamic>? sentInput;
      final repository = GlpiInventoryRepository.forTesting(
        database: database,
        itemCreator: (itemType, input) async {
          expect(itemType, 'Computer');
          sentInput = input;
          return 178;
        },
      );

      final id = await repository.createAsset(
        name: 'Laptop Dell',
        serial: 'SERIE-001',
        inventoryNumber: 'INV-001',
        comment: 'Equipo UAT',
        manufacturerId: 10,
        manufacturerName: 'Dell',
        modelId: 20,
        modelName: 'Latitude 5450',
        locationId: 30,
        locationName: 'Oficina TI',
        statusId: 40,
        statusName: 'En uso',
      );

      expect(id, 178);
      expect(sentInput, <String, dynamic>{
        'name': 'Laptop Dell',
        'serial': 'SERIE-001',
        'otherserial': 'INV-001',
        'comment': 'Equipo UAT',
        'manufacturers_id': 10,
        'computermodels_id': 20,
        'locations_id': 30,
        'states_id': 40,
      });

      final inventoryResults = await repository.queryAssets(
        query: 'Laptop Dell',
      );
      expect(inventoryResults, hasLength(1));
      expect(inventoryResults.single.id, 178);
      expect(inventoryResults.single.itemType, 'Computer');
      expect(inventoryResults.single.name, 'Laptop Dell');
      expect(inventoryResults.single.manufacturer, 'Dell');
      expect(inventoryResults.single.model, 'Latitude 5450');
      expect(inventoryResults.single.location, 'Oficina TI');
      expect(inventoryResults.single.status, 'En uso');

      // Nuevo resguardo usa la misma consulta local sin texto.
      final receiptPickerResults = await repository.queryAssets(limit: 200);
      expect(receiptPickerResults.any((asset) => asset.id == 178), isTrue);
      expect(repository.totalAssets.value, 1);
    },
  );
}
