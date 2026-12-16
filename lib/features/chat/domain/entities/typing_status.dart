import 'package:equatable/equatable.dart';

import 'chat_message.dart';

class TypingStatus extends Equatable {
  const TypingStatus({required this.role, required this.isTyping});

  final ChatRole role;
  final bool isTyping;

  @override
  List<Object?> get props => [role, isTyping];
}
