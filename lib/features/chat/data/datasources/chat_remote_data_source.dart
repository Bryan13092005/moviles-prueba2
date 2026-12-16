import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/chat_message.dart';
import '../../domain/entities/typing_status.dart';
import '../models/chat_message_model.dart';

class ChatRemoteDataSource {
  const ChatRemoteDataSource(this._client);

  static const expeditionId = 'EXP-COTOPAXI-01';

  final SupabaseClient _client;

  Future<List<ChatMessageModel>> getHistory() async {
    final rows = await _client
        .from('messages')
        .select()
        .eq('expedition_id', expeditionId)
        .order('created_at', ascending: true);

    return rows
        .map((row) => ChatMessageModel.fromJson(row))
        .toList(growable: false);
  }

  Future<void> insertMessage({
    required String senderRole,
    required String senderId,
    required String content,
  }) async {
    await _client.from('messages').insert({
      'expedition_id': expeditionId,
      'sender_role': senderRole,
      'sender_id': senderId,
      'content': content,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Stream<ChatMessageModel> watchMessages() {
    late final StreamController<ChatMessageModel> controller;
    late final RealtimeChannel channel;

    controller = StreamController<ChatMessageModel>(
      onListen: () {
        channel = _client.channel('expedition-chat-$expeditionId')
          ..onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'messages',
            filter: const PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'expedition_id',
              value: expeditionId,
            ),
            callback: (payload) {
              try {
                controller.add(ChatMessageModel.fromJson(payload.newRecord));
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
      },
      onCancel: () async {
        await _client.removeChannel(channel);
        await controller.close();
      },
    );
    return controller.stream;
  }

  Stream<TypingStatus> watchTyping() {
    late final StreamController<TypingStatus> controller;
    late final RealtimeChannel channel;

    controller = StreamController<TypingStatus>(
      onListen: () {
        channel = _client.channel('expedition-typing-$expeditionId')
          ..onBroadcast(
            event: 'typing',
            callback: (payload) {
              try {
                final roleValue = payload['sender_role'] as String;
                controller.add(
                  TypingStatus(
                    role: ChatRole.values.firstWhere(
                      (role) => role.value == roleValue,
                    ),
                    isTyping: payload['is_typing'] == true,
                  ),
                );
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
      },
      onCancel: () async {
        await _client.removeChannel(channel);
        await controller.close();
      },
    );
    return controller.stream;
  }

  Future<void> setTyping({
    required String senderRole,
    required bool isTyping,
  }) async {
    final channel = _client.channel('expedition-typing-$expeditionId');
    final subscribed = Completer<void>();
    try {
      channel.subscribe((status, error) {
        if (!subscribed.isCompleted &&
            status == RealtimeSubscribeStatus.subscribed) {
          subscribed.complete();
        } else if (!subscribed.isCompleted && error != null) {
          subscribed.completeError(error);
        }
      });
      await subscribed.future.timeout(const Duration(seconds: 10));
      await channel.sendBroadcastMessage(
        event: 'typing',
        payload: {'sender_role': senderRole, 'is_typing': isTyping},
      );
    } finally {
      await _client.removeChannel(channel);
    }
  }
}
