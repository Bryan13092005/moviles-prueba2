import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:rescate_andinista/core/di/injection_container.dart';
import 'package:rescate_andinista/main.dart' as app;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() async => getIt.reset());

  testWidgets('main loads the .env asset before configuring Supabase', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMessageHandler('flutter/assets', (message) async {
      if (message == null ||
          utf8.decode(message.buffer.asUint8List()) != '.env') {
        return null;
      }
      return ByteData.sublistView(
        Uint8List.fromList(
          utf8.encode(
            'SUPABASE_URL=https://example.supabase.co\n'
            'SUPABASE_ANON_KEY=test-anon-key\n',
          ),
        ),
      );
    });
    addTearDown(() => messenger.setMockMessageHandler('flutter/assets', null));

    await tester.runAsync(() async {
      await app.main();
      final client = getIt<SupabaseClient>();
      expect(client.rest.url, 'https://example.supabase.co/rest/v1');
      expect(client.realtime.headers['apikey'], 'test-anon-key');
      await getIt.reset();
    });
    await tester.pump();
    expect(find.text('Entrar como Andinista'), findsOneWidget);
  });

  test('uses dotenv values to configure the Supabase client', () {
    final env = DotEnv()
      ..loadFromString(
        envString: '''
SUPABASE_URL=https://example.supabase.co
SUPABASE_ANON_KEY=test-anon-key
''',
      );

    configureDependencies(environment: env.env);

    final client = getIt<SupabaseClient>();
    expect(client.rest.url, 'https://example.supabase.co/rest/v1');
    expect(client.realtime.headers['apikey'], 'test-anon-key');
  });

  test('rejects missing or blank Supabase configuration', () {
    expect(
      () => configureDependencies(
        environment: {'SUPABASE_ANON_KEY': 'test-anon-key'},
      ),
      throwsA(isA<StateError>()),
    );
    expect(
      () => configureDependencies(
        environment: {
          'SUPABASE_URL': 'https://example.supabase.co',
          'SUPABASE_ANON_KEY': '  ',
        },
      ),
      throwsA(isA<StateError>()),
    );
  });
}
