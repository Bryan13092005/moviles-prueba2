import 'package:flutter_test/flutter_test.dart';

import 'package:rescate_andinista/core/di/injection_container.dart';
import 'package:rescate_andinista/main.dart';

void main() {
  setUp(configureDependencies);

  testWidgets('Andinista can enter and leave their role', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('Entrar como Andinista'));
    await tester.pumpAndSettle();
    expect(find.text('Panel del Andinista'), findsOneWidget);

    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();
    expect(find.text('Entrar como Andinista'), findsOneWidget);
  });

  testWidgets('Rescatista can enter and leave their role', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('Entrar como Rescatista'));
    await tester.pumpAndSettle();
    expect(find.text('Panel del Rescatista'), findsOneWidget);

    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();
    expect(find.text('Entrar como Rescatista'), findsOneWidget);
  });
}
