import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/fall_event.dart';

class FallRemoteDataSource {
  const FallRemoteDataSource(this._client);

  final SupabaseClient? _client;

  Future<void> insertFallEvent({
    required double latitude,
    required double longitude,
  }) async {
    final client = _requireClient();
    await client.from('fall_events').insert({
      'expedition_id': 'EXP-COTOPAXI-01',
      'andinista_id': 'AND-01',
      'latitude': latitude,
      'longitude': longitude,
      'detected_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<void> insertSystemMessage(String content) async {
    final client = _requireClient();
    await client.from('messages').insert({
      'expedition_id': 'EXP-COTOPAXI-01',
      'sender_role': 'sistema',
      'sender_id': 'AND-01',
      'content': content,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Stream<FallEvent> watchFallEvents() {
    final client = _client;
    if (client == null) {
      return Stream<FallEvent>.error(
        const SupabaseConfigurationException(
          'Supabase no está configurado. Revisa SUPABASE_URL y SUPABASE_ANON_KEY.',
        ),
      );
    }

    late final StreamController<FallEvent> controller;
    late final RealtimeChannel channel;
    controller = StreamController<FallEvent>(
      onCancel: () async {
        await client.removeChannel(channel);
        await controller.close();
      },
    );
    channel = client.channel('rescatista-fall-alerts')
      ..onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'fall_events',
        callback: (payload) {
          try {
            controller.add(_eventFromMap(payload.newRecord));
          } on Object catch (error, stackTrace) {
            controller.addError(error, stackTrace);
          }
        },
      );
    channel.subscribe((status, error) {
      if (error != null) {
        controller.addError(error);
      }
    });
    return controller.stream;
  }

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw const SupabaseConfigurationException(
        'Supabase no está configurado. Revisa SUPABASE_URL y SUPABASE_ANON_KEY.',
      );
    }
    return client;
  }

  FallEvent _eventFromMap(Map<String, dynamic> data) {
    return FallEvent(
      id: data['id'] as String,
      latitude: (data['latitude'] as num).toDouble(),
      longitude: (data['longitude'] as num).toDouble(),
      detectedAt: DateTime.parse(data['detected_at'] as String),
    );
  }
}

class SupabaseConfigurationException implements Exception {
  const SupabaseConfigurationException(this.message);

  final String message;

  @override
  String toString() => message;
}
