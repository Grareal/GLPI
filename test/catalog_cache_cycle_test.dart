import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/database/app_database.dart';
import 'package:inventoryfront/services/glpi_lookup_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'catalogos recorren remoto, Drift, offline, TTL y force refresh',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      var now = DateTime.now();
      var revision = 1;
      final calls = <String, int>{};

      Future<List<Map<String, dynamic>>> remote(String itemType) async {
        calls.update(itemType, (value) => value + 1, ifAbsent: () => 1);
        return <Map<String, dynamic>>[
          {'id': revision, 'name': '$itemType UAT v$revision'},
        ];
      }

      final online = GlpiLookupRepository.forTesting(
        database: database,
        fetcher: remote,
        now: () => now,
        cacheTtl: const Duration(minutes: 10),
      );
      final initial = await Future.wait([
        online.fetchLocations(forceRefresh: true),
        online.fetchStates(forceRefresh: true),
        online.fetchManufacturers(forceRefresh: true),
        online.fetchComputerModels(forceRefresh: true),
        online.fetchEntities(forceRefresh: true),
      ]);
      expect(initial.every((items) => items.single.id == 1), isTrue);
      for (final type in const [
        'Location',
        'State',
        'Manufacturer',
        'ComputerModel',
        'Entity',
      ]) {
        expect(await database.readLookupCache(type), isNotEmpty);
      }

      final offline = GlpiLookupRepository.forTesting(
        database: database,
        fetcher: (_) => throw StateError('sin red'),
        now: () => now,
      );
      expect((await offline.fetchLocations()).single.name, 'Location UAT v1');
      expect((await offline.fetchStates()).single.name, 'State UAT v1');
      expect(
        (await offline.fetchManufacturers()).single.name,
        'Manufacturer UAT v1',
      );
      expect(
        (await offline.fetchComputerModels()).single.name,
        'ComputerModel UAT v1',
      );
      expect((await offline.fetchEntities()).single.name, 'Entity UAT v1');

      revision = 2;
      now = now.add(const Duration(minutes: 11));
      final stale = await online.fetchLocations();
      expect(stale.single.name, 'Location UAT v1');
      await _waitUntil(() async {
        final current = await online.fetchLocations();
        return current.single.name == 'Location UAT v2';
      });

      revision = 3;
      final forced = await online.fetchLocations(forceRefresh: true);
      expect(forced.single.name, 'Location UAT v3');
      expect(calls['Location'], 3);
    },
  );

  test(
    'creacion de catalogo evita duplicados y actualiza cache local',
    () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final remoteValues = <Map<String, dynamic>>[
        <String, dynamic>{'id': 7, 'name': 'Fabricante existente'},
      ];
      var createCalls = 0;
      Map<String, dynamic>? createdInput;
      final repository = GlpiLookupRepository.forTesting(
        database: database,
        fetcher: (_) async => remoteValues,
        creator: (itemType, input) async {
          createCalls++;
          expect(itemType, 'Manufacturer');
          createdInput = input;
          return 19;
        },
      );

      final existing = await repository.createLookupValue(
        itemType: 'Manufacturer',
        name: ' fabricante EXISTENTE ',
      );
      expect(existing.id, 7);
      expect(createCalls, 0);

      final created = await repository.createLookupValue(
        itemType: 'Manufacturer',
        name: '  Fabricante nuevo  ',
        extraInput: const <String, dynamic>{'comment': 'UAT'},
      );
      expect(created.id, 19);
      expect(created.name, 'Fabricante nuevo');
      expect(createCalls, 1);
      expect(createdInput, <String, dynamic>{
        'name': 'Fabricante nuevo',
        'comment': 'UAT',
      });
      expect(
        (await repository.fetchManufacturers()).map((value) => value.id),
        contains(19),
      );
      expect(
        (await database.readLookupCache(
          'Manufacturer',
        )).any((value) => value['name'] == 'Fabricante nuevo'),
        isTrue,
      );
    },
  );

  test('no crea a ciegas cuando GLPI niega la lectura del catalogo', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    var createCalls = 0;
    final repository = GlpiLookupRepository.forTesting(
      database: database,
      fetcher: (_) => throw StateError('HTTP 403'),
      creator: (_, _) async {
        createCalls++;
        return 1;
      },
    );

    await expectLater(
      repository.createLookupValue(itemType: 'State', name: 'En uso'),
      throwsStateError,
    );
    expect(createCalls, 0);
  });
}

Future<void> _waitUntil(Future<bool> Function() condition) async {
  for (var attempt = 0; attempt < 50; attempt++) {
    if (await condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('La actualizacion stale-while-revalidate no finalizo.');
}
