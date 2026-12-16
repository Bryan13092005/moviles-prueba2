import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rescate_andinista/features/andinista/data/datasources/alert_audio_data_source.dart';
import 'package:rescate_andinista/features/andinista/domain/entities/fall_event.dart';
import 'package:rescate_andinista/features/andinista/domain/repositories/fall_alert_repository.dart';
import 'package:rescate_andinista/features/chat/domain/entities/chat_message.dart';
import 'package:rescate_andinista/features/chat/domain/entities/typing_status.dart';
import 'package:rescate_andinista/features/chat/domain/repositories/chat_repository.dart';
import 'package:rescate_andinista/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:rescate_andinista/features/rescatista/presentation/bloc/rescatista_alert_bloc.dart';

void main() {
  late FakeChatRepository repository;
  late ChatBloc bloc;

  tearDown(() async {
    await bloc.close();
    await repository.close();
  });

  test(
    'loads history in chronological order and merges Realtime messages',
    () async {
      repository = FakeChatRepository(
        history: [
          _message(
            id: 'third',
            content: 'Tercero',
            seconds: 3,
            role: ChatRole.sistema,
          ),
          _message(
            id: 'first',
            content: 'Primero',
            seconds: 1,
            role: ChatRole.andinista,
          ),
        ],
      );
      bloc = ChatBloc(repository, ChatRole.andinista)..add(const ChatStarted());
      await _drainEvents();

      expect(bloc.state.messages.map((message) => message.id), [
        'first',
        'third',
      ]);

      repository.emit(_message(id: 'second', content: 'Segundo', seconds: 2));
      await _drainEvents();

      expect(bloc.state.messages.map((message) => message.id), [
        'first',
        'second',
        'third',
      ]);
      expect(bloc.state.unreadCount, 1);
      expect(bloc.state.latestNotificationId, 'second');

      bloc.add(const ChatNotificationsRead());
      await _drainEvents();
      expect(bloc.state.unreadCount, 0);
    },
  );

  test('does not notify for own messages or historical messages', () async {
    repository = FakeChatRepository(
      history: [_message(id: 'history', content: 'Anterior', seconds: 1)],
    );
    bloc = ChatBloc(repository, ChatRole.andinista)..add(const ChatStarted());
    await _drainEvents();

    repository.emit(
      _message(
        id: 'own',
        content: 'Mi mensaje',
        seconds: 2,
        role: ChatRole.andinista,
      ),
    );
    await _drainEvents();

    expect(bloc.state.unreadCount, 0);
    expect(bloc.state.latestNotificationId, isNull);
  });

  test('shows and clears another participant typing status', () async {
    repository = FakeChatRepository();
    bloc = ChatBloc(repository, ChatRole.andinista)..add(const ChatStarted());
    await _drainEvents();

    repository.emitTyping(
      const TypingStatus(role: ChatRole.rescatista, isTyping: true),
    );
    await _drainEvents();
    expect(bloc.state.typingRole, ChatRole.rescatista);

    repository.emitTyping(
      const TypingStatus(role: ChatRole.rescatista, isTyping: false),
    );
    await _drainEvents();
    expect(bloc.state.typingRole, isNull);
  });

  test('publishes typing state for the current role', () async {
    repository = FakeChatRepository();
    bloc = ChatBloc(repository, ChatRole.andinista)
      ..add(const ChatTypingRequested(true));
    await _drainEvents();

    expect(repository.typingRole, ChatRole.andinista);
    expect(repository.isTyping, isTrue);
  });

  test(
    'rescatista marks a new system fall alert for the visual alarm',
    () async {
      repository = FakeChatRepository();
      bloc = ChatBloc(repository, ChatRole.rescatista)
        ..add(const ChatStarted());
      await _drainEvents();

      repository.emit(
        _message(
          id: 'alert',
          content: 'ALERTA DE CAÍDA: AND-01 no respondió.',
          seconds: 1,
          role: ChatRole.sistema,
        ),
      );
      await _drainEvents();

      expect(bloc.state.latestCriticalAlertId, 'alert');
    },
  );

  test(
    'historical alerts and safe confirmations do not retrigger alarms',
    () async {
      repository = FakeChatRepository(
        history: [
          _message(
            id: 'old-alert',
            content: 'ALERTA DE CAÍDA: alerta histórica.',
            seconds: 1,
            role: ChatRole.sistema,
          ),
        ],
      );
      bloc = ChatBloc(repository, ChatRole.rescatista)
        ..add(const ChatStarted());
      await _drainEvents();

      expect(bloc.state.latestCriticalAlertId, isNull);
      repository.emit(
        _message(
          id: 'safe',
          content: 'ESTOY BIEN: AND-01 confirmó que está bien.',
          seconds: 2,
          role: ChatRole.sistema,
        ),
      );
      await _drainEvents();

      expect(bloc.state.latestCriticalAlertId, isNull);
    },
  );

  test('sends trimmed human messages with the current role', () async {
    repository = FakeChatRepository();
    bloc = ChatBloc(repository, ChatRole.andinista)
      ..add(const ChatSendRequested('  Vamos al refugio  '));
    await _drainEvents();

    expect(repository.sentRole, ChatRole.andinista);
    expect(repository.sentSenderId, 'AND-01');
    expect(repository.sentContent, 'Vamos al refugio');
  });

  test('system fall alert activates rescuer visual state and audio', () async {
    repository = FakeChatRepository();
    bloc = ChatBloc(repository, ChatRole.rescatista);
    final audio = FakeAlertAudioDataSource();
    final alertBloc = RescatistaAlertBloc(FakeFallAlertRepository(), audio);
    addTearDown(alertBloc.close);

    alertBloc.add(
      const RescatistaSystemAlertReceived(
        'ALERTA DE CAÍDA: AND-01 no respondió.',
      ),
    );
    await _drainEvents();

    expect(alertBloc.state.systemAlertMessage, contains('ALERTA DE CAÍDA'));
    expect(alertBloc.state.hasCriticalAlert, isTrue);
    expect(audio.started, 1);
  });
}

ChatMessage _message({
  required String id,
  required String content,
  required int seconds,
  ChatRole role = ChatRole.rescatista,
}) {
  return ChatMessage(
    id: id,
    senderRole: role,
    senderId: role == ChatRole.andinista
        ? 'AND-01'
        : role == ChatRole.rescatista
        ? 'RES-01'
        : null,
    content: content,
    createdAt: DateTime.utc(2026, 1, 1).add(Duration(seconds: seconds)),
  );
}

Future<void> _drainEvents() async {
  for (var i = 0; i < 8; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

class FakeChatRepository implements ChatRepository {
  FakeChatRepository({List<ChatMessage> history = const []})
    : history = List.of(history);

  final List<ChatMessage> history;
  final StreamController<ChatMessage> _messages =
      StreamController<ChatMessage>.broadcast();
  final StreamController<TypingStatus> _typing =
      StreamController<TypingStatus>.broadcast();

  ChatRole? sentRole;
  String? sentSenderId;
  String? sentContent;
  ChatRole? typingRole;
  bool? isTyping;

  void emit(ChatMessage message) => _messages.add(message);
  void emitTyping(TypingStatus status) => _typing.add(status);

  @override
  Future<List<ChatMessage>> getHistory() async => List.of(history);

  @override
  Future<void> sendMessage({
    required ChatRole senderRole,
    required String senderId,
    required String content,
  }) async {
    sentRole = senderRole;
    sentSenderId = senderId;
    sentContent = content;
  }

  @override
  Stream<ChatMessage> watchMessages() => _messages.stream;

  @override
  Future<void> setTyping({
    required ChatRole senderRole,
    required bool isTyping,
  }) async {
    typingRole = senderRole;
    this.isTyping = isTyping;
  }

  @override
  Stream<TypingStatus> watchTyping() => _typing.stream;

  Future<void> close() async {
    await _messages.close();
    await _typing.close();
  }
}

class FakeFallAlertRepository implements FallAlertRepository {
  @override
  Future<void> confirmSafe() async {}

  @override
  Future<void> reportFall() async {}

  @override
  Stream<FallEvent> watchFallEvents() => const Stream.empty();
}

class FakeAlertAudioDataSource implements AlertAudioDataSource {
  int started = 0;
  int stopped = 0;

  @override
  Future<void> startAlarm() async {
    started++;
  }

  @override
  Future<void> stopAlarm() async {
    stopped++;
  }

  @override
  Future<void> startAndinistaSession() async {}

  @override
  Future<void> stopAndinistaSession() async {}
}
