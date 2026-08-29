import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/database/app_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'operational queue and user history queries use their indexes',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final queuePlan = await database.customSelect('''
      EXPLAIN QUERY PLAN
      SELECT * FROM offline_queue_rows
      WHERE status = 'pending'
      ORDER BY created_at
    ''').get();
      final userHistoryPlan = await database.customSelect('''
      EXPLAIN QUERY PLAN
      SELECT * FROM receipt_cache_rows
      WHERE requester_id = 7
      ORDER BY created_at DESC
      LIMIT 21 OFFSET 0
    ''').get();

      final queueDetails = queuePlan
          .map((row) => row.data['detail']?.toString() ?? '')
          .join(' | ');
      final historyDetails = userHistoryPlan
          .map((row) => row.data['detail']?.toString() ?? '')
          .join(' | ');
      expect(queueDetails, contains('idx_offline_status_created'));
      expect(historyDetails, contains('idx_receipt_requester_created'));
    },
  );

  test(
    'inventario combina texto, tipo, estado y ubicacion antes del limite',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      await database.upsertInventoryBatch(
        itemType: 'Computer',
        generation: 1,
        items: const <Map<String, dynamic>>[
          {
            'id': 1,
            'name': 'Laptop soporte',
            'serial': 'SER-UNO',
            'otherserial': 'INV-UNO',
            'states_id_dropdown': 'En uso',
            'locations_id_dropdown': 'Monterrey',
            'manufacturers_id_dropdown': 'Dell',
            'computermodels_id_dropdown': 'Latitude UAT',
          },
          {
            'id': 2,
            'name': 'Laptop almacen',
            'serial': 'SER-DOS',
            'otherserial': 'INV-DOS',
            'states_id_dropdown': 'Disponible',
            'locations_id_dropdown': 'Merida',
            'manufacturers_id_dropdown': 'Dell',
            'computermodels_id_dropdown': 'Latitude UAT',
          },
        ],
      );
      await database.upsertInventoryBatch(
        itemType: 'Monitor',
        generation: 2,
        items: const <Map<String, dynamic>>[
          {
            'id': 3,
            'name': 'Pantalla soporte',
            'serial': 'SER-TRES',
            'otherserial': 'INV-TRES',
            'states_id_dropdown': 'En uso',
            'locations_id_dropdown': 'Monterrey',
          },
        ],
      );

      final combined = await database.readInventory(
        query: 'Dell Latitude',
        itemType: 'Computer',
        statusFilter: 'En uso',
        locationFilter: 'Monterrey',
        limit: 1,
      );
      expect(combined.map((row) => row['id']), [1]);

      final bySerial = await database.readInventory(query: 'SER-DOS');
      final byInventory = await database.readInventory(query: 'INV-TRES');
      expect(bySerial.single['id'], 2);
      expect(byInventory.single['id'], 3);
    },
  );
}
