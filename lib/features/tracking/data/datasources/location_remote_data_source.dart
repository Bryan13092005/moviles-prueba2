import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/tracked_position_model.dart';

class LocationRemoteDataSource {
  const LocationRemoteDataSource(this._client);

  final SupabaseClient? _client;

  Future<void> upsertPosition(TrackedPositionModel position) async {
    await _requireClient()
        .from('locations')
        .upsert(
          position.toDatabaseMap(),
          onConflict: 'expedition_id,participant_id',
        );
  }

  Future<TrackedPositionModel?> latestAndinistaPosition() async {
    final data = await _requireClient()
        .from('locations')
        .select()
        .eq('expedition_id', 'EXP-COTOPAXI-01')
        .eq('participant_id', 'AND-01')
        .maybeSingle();
    return data == null ? null : TrackedPositionModel.fromMap(data);
  }

  Stream<TrackedPositionModel> watchAndinistaPosition() {
    final client = _client;
    if (client == null) {
      return Stream<TrackedPositionModel>.error(
        StateError(
          'Supabase no está configurado. Revisa SUPABASE_URL y SUPABASE_ANON_KEY.',
        ),
      );
    }

    late final StreamController<TrackedPositionModel> controller;
    late final RealtimeChannel channel;

    void publish(Map<String, dynamic> data) {
      if (data['expedition_id'] != 'EXP-COTOPAXI-01' ||
          data['participant_id'] != 'AND-01') {
        return;
      }
      try {
        controller.add(TrackedPositionModel.fromMap(data));
      } on Object catch (error, stackTrace) {
        controller.addError(error, stackTrace);
      }
    }

    controller = StreamController<TrackedPositionModel>(
      onCancel: () async {
        await client.removeChannel(channel);
      },
    );
    channel = client.channel('andinista-location-tracking')
      ..onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'locations',
        callback: (payload) => publish(payload.newRecord),
      )
      ..onPostgresChanges(
        event: PostgresChangeEvent.update,
        schema: 'public',
        table: 'locations',
        callback: (payload) => publish(payload.newRecord),
      );
    channel.subscribe((status, error) {
      if (error != null && !controller.isClosed) {
        controller.addError(error);
      }
    });
    return controller.stream;
  }

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw StateError(
        'Supabase no está configurado. Revisa SUPABASE_URL y SUPABASE_ANON_KEY.',
      );
    }
    return client;
  }
}
