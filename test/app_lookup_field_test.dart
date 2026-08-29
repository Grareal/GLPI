import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/models/glpi_models.dart';
import 'package:inventoryfront/widgets/app_lookup_field.dart';

void main() {
  testWidgets('filtra opciones mientras el usuario escribe', (tester) async {
    GlpiLookupValue? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppLookupField(
            label: 'Marca / fabricante',
            itemLabel: 'fabricante',
            icon: Icons.business_outlined,
            values: const <GlpiLookupValue>[
              GlpiLookupValue(id: 1, name: 'ACME'),
              GlpiLookupValue(id: 2, name: 'Dell'),
            ],
            selectedId: null,
            onSelected: (value) => selected = value,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(AppLookupField));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField).last, 'del');
    await tester.pump();

    expect(find.text('Dell'), findsOneWidget);
    expect(find.text('ACME'), findsNothing);
    await tester.tap(find.text('Dell'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(selected?.id, 2);
  });

  testWidgets('ofrece crear una opcion inexistente y la selecciona', (
    tester,
  ) async {
    var values = const <GlpiLookupValue>[GlpiLookupValue(id: 1, name: 'ACME')];
    int? selectedId;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return AppLookupField(
                label: 'Marca / fabricante',
                itemLabel: 'fabricante',
                icon: Icons.business_outlined,
                values: values,
                selectedId: selectedId,
                onSelected: (value) => setState(() {
                  selectedId = value?.id;
                }),
                onCreate: (name) async {
                  final created = GlpiLookupValue(id: 3, name: name);
                  setState(
                    () => values = <GlpiLookupValue>[...values, created],
                  );
                  return created;
                },
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.byType(AppLookupField));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField).last, 'Lenovo');
    await tester.pump();
    expect(find.text('Crear "Lenovo"'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('create-lookup-option')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(selectedId, 3);
    expect(find.text('Lenovo'), findsOneWidget);
  });
}
