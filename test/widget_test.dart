import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:rescate_andinista/core/di/injection_container.dart';
import 'package:rescate_andinista/features/andinista/presentation/bloc/fall_detection_bloc.dart';
import 'package:rescate_andinista/features/andinista/presentation/bloc/fall_detection_state.dart';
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
    expect(find.textContaining('m/s²'), findsWidgets);
    expect(find.text('LECTURA REAL'), findsOneWidget);

    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();
    expect(find.text('Entrar como Andinista'), findsOneWidget);
  });

  testWidgets('Andinista can switch to simulator and trigger a fall', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('Entrar como Andinista'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sensor-mode-switch')));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('LECTURA SIMULADA'), findsOneWidget);
    expect(find.byKey(const Key('simulate-fall-button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('simulate-fall-button')));
    for (var sample = 0; sample < 46; sample++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump();
    final bloc = BlocProvider.of<FallDetectionBloc>(
      tester.element(find.byKey(const Key('simulate-fall-button'))),
    );

    expect(
      bloc.state.phase,
      FallAlertPhase.countdown,
      reason: bloc.state.toString(),
    );
    await tester.pump(const Duration(milliseconds: 1));
    await tester.scrollUntilVisible(find.text('POSIBLE CAÍDA'), 500);
    expect(find.text('POSIBLE CAÍDA'), findsOneWidget);
    expect(find.text('20s'), findsOneWidget);
    expect(find.text('ESTOY BIEN'), findsOneWidget);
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
