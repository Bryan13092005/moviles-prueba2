import '../entities/chat_message.dart';
import '../entities/typing_status.dart';

abstract interface class ChatRepository {
  Future<List<ChatMessage>> getHistory();

  Stream<ChatMessage> watchMessages();

  Stream<TypingStatus> watchTyping();

  Future<void> setTyping({
    required ChatRole senderRole,
    required bool isTyping,
  });

  Future<void> sendMessage({
    required ChatRole senderRole,
    required String senderId,
    required String content,
  });
}
