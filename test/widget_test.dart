import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:rescate_andinista/core/di/injection_container.dart';
import 'package:rescate_andinista/features/andinista/domain/repositories/fall_alert_repository.dart';
import 'package:rescate_andinista/features/andinista/presentation/bloc/fall_detection_bloc.dart';
import 'package:rescate_andinista/features/andinista/presentation/bloc/fall_detection_state.dart';
import 'package:rescate_andinista/features/chat/domain/entities/chat_message.dart';
import 'package:rescate_andinista/features/chat/domain/repositories/chat_repository.dart';
import 'package:rescate_andinista/features/tracking/domain/repositories/location_tracking_repository.dart';
import 'package:rescate_andinista/main.dart';

import 'chat_bloc_test.dart' show FakeChatRepository;
import 'fall_detection_bloc_test.dart' show FakeFallAlertRepository;
import 'location_tracking_bloc_test.dart' show FakeLocationTrackingRepository;

void main() {
  late FakeLocationTrackingRepository locations;
  late FakeChatRepository chat;

  setUp(() {
    locations = FakeLocationTrackingRepository();
    chat = FakeChatRepository(
      history: [
        ChatMessage(
          id: 'human-history',
          senderRole: ChatRole.rescatista,
          senderId: 'RES-01',
          content: 'Mantén la radio disponible.',
          createdAt: DateTime.utc(2026, 1, 1, 12),
        ),
        ChatMessage(
          id: 'safe-history',
          senderRole: ChatRole.sistema,
          senderId: 'AND-01',
          content: 'ESTOY BIEN: El andinista confirmó que está bien.',
          createdAt: DateTime.utc(2026, 1, 1, 12, 1),
        ),
      ],
    );
    getIt.registerSingleton<FallAlertRepository>(FakeFallAlertRepository());
    getIt.registerSingleton<LocationTrackingRepository>(locations);
    getIt.registerSingleton<ChatRepository>(chat);
    configureDependencies(
      environment: {
        'SUPABASE_URL': 'https://example.supabase.co',
        'SUPABASE_ANON_KEY': 'test-anon-key',
      },
    );
  });

  tearDown(() async {
    await getIt.reset();
    await locations.positions.close();
    await chat.close();
  });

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

    await tester.tap(find.text('Entrar como Andinista'));
    await tester.pumpAndSettle();
    expect(find.text('Panel del Andinista'), findsOneWidget);
    expect(find.text('LECTURA REAL'), findsOneWidget);
  });

  testWidgets('Andinista can switch to simulator and trigger a fall', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('Entrar como Andinista'));
    await tester.pumpAndSettle();
    final modeSwitch = find.byKey(const Key('sensor-mode-switch'));
    await tester.ensureVisible(modeSwitch);
    await tester.pumpAndSettle();
    await tester.tap(modeSwitch);
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('LECTURA SIMULADA'), findsOneWidget);
    expect(find.byKey(const Key('simulate-fall-button')), findsOneWidget);

    final simulateButton = find.byKey(const Key('simulate-fall-button'));
    await tester.ensureVisible(simulateButton);
    await tester.pumpAndSettle();
    await tester.tap(simulateButton);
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
    expect(find.text('POSIBLE CAÍDA'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('20s'), findsOneWidget);
    expect(find.text('ESTOY BIEN'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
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

  testWidgets('both roles can open the ordered visual chat', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('Entrar como Andinista'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-chat-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('chat-history')), findsOneWidget);
    expect(find.text('Mantén la radio disponible.'), findsOneWidget);
    expect(find.text('SISTEMA'), findsOneWidget);
    expect(
      find.text('ESTOY BIEN: El andinista confirmó que está bien.'),
      findsOneWidget,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entrar como Rescatista'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-chat-button')));
    await tester.pumpAndSettle();

    chat.emit(
      ChatMessage(
        id: 'critical-realtime',
        senderRole: ChatRole.sistema,
        senderId: 'AND-01',
        content: 'ALERTA DE CAÍDA: AND-01 no respondió.',
        createdAt: DateTime.utc(2026, 1, 1, 12, 2),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('chat-system-critical-alert')), findsOneWidget);
    expect(find.textContaining('ALERTA DE CAÍDA'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('compact screens keep chat content readable without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Entrar como Andinista'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('open-chat-button')));
    await tester.pumpAndSettle();
    chat.emit(
      ChatMessage(
        id: 'long-field-message',
        senderRole: ChatRole.rescatista,
        senderId: 'RES-01',
        content:
            'Coordenada de referencia -1.234567890123456789, '
            '-78.987654321098765432. '
            'Mantener comunicación con el refugio y confirmar cada tramo '
            'del descenso antes de avanzar hacia la siguiente zona segura.',
        createdAt: DateTime.utc(2026, 1, 1, 12, 3),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));

    expect(tester.takeException(), isNull);
    expect(find.textContaining('Coordenada de referencia'), findsWidgets);
  });
}
