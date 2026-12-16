import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/chat_message.dart';
import '../../domain/entities/typing_status.dart';
import '../../domain/repositories/chat_repository.dart';

enum ChatStatus { loading, ready, error }

sealed class ChatEvent extends Equatable {
  const ChatEvent();

  @override
  List<Object?> get props => [];
}

class ChatStarted extends ChatEvent {
  const ChatStarted();
}

class ChatMessageReceived extends ChatEvent {
  const ChatMessageReceived(this.message, {this.fromRealtime = true});

  final ChatMessage message;
  final bool fromRealtime;

  @override
  List<Object?> get props => [message, fromRealtime];
}

class ChatSendRequested extends ChatEvent {
  const ChatSendRequested(this.content);

  final String content;

  @override
  List<Object?> get props => [content];
}

class ChatNotificationsRead extends ChatEvent {
  const ChatNotificationsRead();
}

class ChatTypingRequested extends ChatEvent {
  const ChatTypingRequested(this.isTyping);

  final bool isTyping;

  @override
  List<Object?> get props => [isTyping];
}

class ChatTypingStatusReceived extends ChatEvent {
  const ChatTypingStatusReceived(this.status);

  final TypingStatus status;

  @override
  List<Object?> get props => [status];
}

class ChatFailed extends ChatEvent {
  const ChatFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class ChatState extends Equatable {
  const ChatState({
    required this.messages,
    this.status = ChatStatus.loading,
    this.isSending = false,
    this.errorMessage,
    this.latestCriticalAlertId,
    this.latestNotificationId,
    this.unreadCount = 0,
    this.typingRole,
  });

  final List<ChatMessage> messages;
  final ChatStatus status;
  final bool isSending;
  final String? errorMessage;
  final String? latestCriticalAlertId;
  final String? latestNotificationId;
  final int unreadCount;
  final ChatRole? typingRole;

  ChatState copyWith({
    List<ChatMessage>? messages,
    ChatStatus? status,
    bool? isSending,
    String? errorMessage,
    String? latestCriticalAlertId,
    String? latestNotificationId,
    int? unreadCount,
    ChatRole? typingRole,
    bool clearTypingRole = false,
    bool clearError = false,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      status: status ?? this.status,
      isSending: isSending ?? this.isSending,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      latestCriticalAlertId:
          latestCriticalAlertId ?? this.latestCriticalAlertId,
      latestNotificationId: latestNotificationId ?? this.latestNotificationId,
      unreadCount: unreadCount ?? this.unreadCount,
      typingRole: clearTypingRole ? null : typingRole ?? this.typingRole,
    );
  }

  @override
  List<Object?> get props => [
    messages,
    status,
    isSending,
    errorMessage,
    latestCriticalAlertId,
    latestNotificationId,
    unreadCount,
    typingRole,
  ];
}

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  ChatBloc(this._repository, this.role) : super(const ChatState(messages: [])) {
    on<ChatStarted>(_onStarted);
    on<ChatMessageReceived>(_onMessageReceived);
    on<ChatSendRequested>(_onSendRequested);
    on<ChatNotificationsRead>(_onNotificationsRead);
    on<ChatTypingRequested>(_onTypingRequested);
    on<ChatTypingStatusReceived>(_onTypingStatusReceived);
    on<ChatFailed>(_onFailed);
  }

  final ChatRepository _repository;
  final ChatRole role;
  StreamSubscription<ChatMessage>? _messageSubscription;
  StreamSubscription<TypingStatus>? _typingSubscription;
  Timer? _typingTimeout;

  Future<void> _onStarted(ChatStarted event, Emitter<ChatState> emit) async {
    _messageSubscription ??= _repository.watchMessages().listen(
      (message) => add(ChatMessageReceived(message)),
      onError: (Object error) => add(ChatFailed(_message(error))),
    );
    _typingSubscription ??= _repository.watchTyping().listen(
      (status) => add(ChatTypingStatusReceived(status)),
      onError: (Object error) => add(ChatFailed(_message(error))),
    );

    emit(state.copyWith(status: ChatStatus.loading, clearError: true));
    try {
      final history = await _repository.getHistory();
      emit(
        state.copyWith(
          status: ChatStatus.ready,
          messages: _merge(state.messages, history),
          clearError: true,
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(status: ChatStatus.error, errorMessage: _message(error)),
      );
    }
  }

  void _onMessageReceived(ChatMessageReceived event, Emitter<ChatState> emit) {
    final isNewMessage = !state.messages.any(
      (message) => message.id == event.message.id,
    );
    final messages = _merge(state.messages, [event.message]);
    final isUnread =
        isNewMessage && event.fromRealtime && event.message.senderRole != role;
    emit(
      state.copyWith(
        messages: messages,
        status: ChatStatus.ready,
        unreadCount: isUnread ? state.unreadCount + 1 : state.unreadCount,
        latestNotificationId: isUnread
            ? event.message.id
            : state.latestNotificationId,
        latestCriticalAlertId:
            event.fromRealtime &&
                role == ChatRole.rescatista &&
                event.message.isCriticalAlert
            ? event.message.id
            : state.latestCriticalAlertId,
        clearError: true,
      ),
    );
  }

  void _onNotificationsRead(
    ChatNotificationsRead event,
    Emitter<ChatState> emit,
  ) {
    emit(state.copyWith(unreadCount: 0));
  }

  Future<void> _onTypingRequested(
    ChatTypingRequested event,
    Emitter<ChatState> emit,
  ) async {
    try {
      await _repository.setTyping(senderRole: role, isTyping: event.isTyping);
    } on Object catch (error) {
      emit(
        state.copyWith(
          errorMessage:
              'No se pudo compartir el estado de escritura: '
              '${_message(error)}',
        ),
      );
    }
  }

  void _onTypingStatusReceived(
    ChatTypingStatusReceived event,
    Emitter<ChatState> emit,
  ) {
    if (event.status.role == role) {
      return;
    }

    _typingTimeout?.cancel();
    if (event.status.isTyping) {
      emit(state.copyWith(typingRole: event.status.role));
      _typingTimeout = Timer(
        const Duration(seconds: 4),
        () => add(
          ChatTypingStatusReceived(
            TypingStatus(role: event.status.role, isTyping: false),
          ),
        ),
      );
    } else if (state.typingRole == event.status.role) {
      emit(state.copyWith(clearTypingRole: true));
    }
  }

  Future<void> _onSendRequested(
    ChatSendRequested event,
    Emitter<ChatState> emit,
  ) async {
    final content = event.content.trim();
    if (content.isEmpty || state.isSending) {
      return;
    }

    emit(state.copyWith(isSending: true, clearError: true));
    try {
      await _repository.sendMessage(
        senderRole: role,
        senderId: role == ChatRole.andinista ? 'AND-01' : 'RES-01',
        content: content,
      );
      emit(state.copyWith(isSending: false, clearError: true));
    } on Object catch (error) {
      emit(
        state.copyWith(
          isSending: false,
          errorMessage: 'No se pudo enviar el mensaje: ${_message(error)}',
        ),
      );
    }
  }

  void _onFailed(ChatFailed event, Emitter<ChatState> emit) {
    emit(
      state.copyWith(
        status: state.messages.isEmpty ? ChatStatus.error : ChatStatus.ready,
        errorMessage: event.message,
      ),
    );
  }

  List<ChatMessage> _merge(
    List<ChatMessage> current,
    List<ChatMessage> incoming,
  ) {
    final byId = <String, ChatMessage>{
      for (final message in [...current, ...incoming]) message.id: message,
    };
    final result = byId.values.toList()
      ..sort((a, b) {
        final byTime = a.createdAt.compareTo(b.createdAt);
        return byTime != 0 ? byTime : a.id.compareTo(b.id);
      });
    return List<ChatMessage>.unmodifiable(result);
  }

  String _message(Object error) {
    final message = error.toString();
    return message.startsWith('Exception: ')
        ? message.substring('Exception: '.length)
        : message;
  }

  @override
  Future<void> close() async {
    _typingTimeout?.cancel();
    await _messageSubscription?.cancel();
    await _typingSubscription?.cancel();
    return super.close();
  }
}
