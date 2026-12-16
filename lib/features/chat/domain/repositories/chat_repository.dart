import '../entities/chat_message.dart';

abstract interface class ChatRepository {
  Future<List<ChatMessage>> getHistory();

  Stream<ChatMessage> watchMessages();

  Future<void> sendMessage({
    required ChatRole senderRole,
    required String senderId,
    required String content,
  });
}
