import 'package:flutter_test/flutter_test.dart';

import 'package:inventoryfront/main.dart';

void main() {
  testWidgets('app shows splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('INVENTORY FLOW'), findsOneWidget);
    expect(find.text('Preparando entorno...'), findsOneWidget);
  });
}
