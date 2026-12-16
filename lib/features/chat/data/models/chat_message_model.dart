import '../../domain/entities/chat_message.dart';

class ChatMessageModel extends ChatMessage {
  const ChatMessageModel({
    required super.id,
    required super.senderRole,
    required super.senderId,
    required super.content,
    required super.createdAt,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    final roleValue = json['sender_role'] as String;
    return ChatMessageModel(
      id: json['id'] as String,
      senderRole: ChatRole.values.firstWhere(
        (role) => role.value == roleValue,
        orElse: () =>
            throw FormatException('Rol de remitente no reconocido: $roleValue'),
      ),
      senderId: json['sender_id'] as String?,
      content: json['content'] as String,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    );
  }
}
