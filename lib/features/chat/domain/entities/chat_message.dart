import 'package:equatable/equatable.dart';

enum ChatRole { andinista, rescatista, sistema }

extension ChatRoleValue on ChatRole {
  String get value => name;

  String get label => switch (this) {
    ChatRole.andinista => 'Andinista',
    ChatRole.rescatista => 'Rescatista',
    ChatRole.sistema => 'Sistema',
  };
}

class ChatMessage extends Equatable {
  const ChatMessage({
    required this.id,
    required this.senderRole,
    required this.senderId,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final ChatRole senderRole;
  final String? senderId;
  final String content;
  final DateTime createdAt;

  bool get isSystem => senderRole == ChatRole.sistema;
  bool get isCriticalAlert => isSystem && content.contains('ALERTA DE CAÍDA');
  bool get isSafeConfirmation => isSystem && content.contains('ESTOY BIEN');

  @override
  List<Object?> get props => [id, senderRole, senderId, content, createdAt];
}
