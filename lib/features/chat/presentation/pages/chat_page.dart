import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../rescatista/presentation/bloc/rescatista_alert_bloc.dart';
import '../../domain/entities/chat_message.dart';
import '../bloc/chat_bloc.dart';

class ChatPage extends StatelessWidget {
  const ChatPage({required this.role, super.key});

  final ChatRole role;

  @override
  Widget build(BuildContext context) {
    final providers = <BlocProvider<dynamic>>[
      BlocProvider<ChatBloc>(
        create: (_) => getIt<ChatBloc>(param1: role)..add(const ChatStarted()),
      ),
      if (role == ChatRole.rescatista)
        BlocProvider<RescatistaAlertBloc>(
          create: (_) =>
              getIt<RescatistaAlertBloc>()..add(const RescatistaAlertStarted()),
        ),
    ];

    return MultiBlocProvider(
      providers: providers,
      child: _ChatView(role: role),
    );
  }
}

class _ChatView extends StatefulWidget {
  const _ChatView({required this.role});

  final ChatRole role;

  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _typingStopTimer;
  Timer? _typingKeepaliveTimer;
  bool _isReportingTyping = false;

  @override
  void dispose() {
    _typingStopTimer?.cancel();
    _typingKeepaliveTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat de la expedición'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(30),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.ivory,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  'En vivo · ${widget.role.label}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.ivory,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: MultiBlocListener(
        listeners: [
          BlocListener<ChatBloc, ChatState>(
            listenWhen: (previous, current) =>
                previous.messages.length != current.messages.length,
            listener: (_, _) => _scrollToLatest(),
          ),
          BlocListener<ChatBloc, ChatState>(
            listenWhen: (previous, current) =>
                previous.latestCriticalAlertId != current.latestCriticalAlertId,
            listener: (context, state) {
              if (widget.role != ChatRole.rescatista ||
                  state.latestCriticalAlertId == null) {
                return;
              }
              final alert = state.messages.firstWhere(
                (message) => message.id == state.latestCriticalAlertId,
              );
              context.read<RescatistaAlertBloc>().add(
                RescatistaSystemAlertReceived(alert.content),
              );
            },
          ),
        ],
        child: Column(
          children: [
            if (widget.role == ChatRole.rescatista) const _RescuerChatAlert(),
            Expanded(
              child: BlocBuilder<ChatBloc, ChatState>(
                builder: (context, state) {
                  if (state.status == ChatStatus.loading &&
                      state.messages.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state.status == ChatStatus.error &&
                      state.messages.isEmpty) {
                    return _ChatError(
                      message:
                          state.errorMessage ??
                          'No se pudo cargar el historial.',
                    );
                  }
                  if (state.messages.isEmpty) {
                    return const _EmptyChat();
                  }
                  return ListView.separated(
                    key: const Key('chat-history'),
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(14, 18, 14, 24),
                    itemCount: state.messages.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final message = state.messages[index];
                      return TweenAnimationBuilder<double>(
                        key: ValueKey('message-entry-${message.id}'),
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 320),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) => Opacity(
                          opacity: value,
                          child: Transform.translate(
                            offset: Offset(0, 14 * (1 - value)),
                            child: child,
                          ),
                        ),
                        child: _MessageBubble(
                          message: message,
                          currentRole: widget.role,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            BlocBuilder<ChatBloc, ChatState>(
              buildWhen: (previous, current) =>
                  previous.typingRole != current.typingRole,
              builder: (context, state) =>
                  _TypingIndicator(role: state.typingRole),
            ),
            BlocBuilder<ChatBloc, ChatState>(
              builder: (context, state) {
                return _MessageComposer(
                  controller: _messageController,
                  isSending: state.isSending,
                  errorMessage: state.errorMessage,
                  onChanged: _handleTextChanged,
                  onSend: () {
                    final text = _messageController.text;
                    context.read<ChatBloc>().add(ChatSendRequested(text));
                    if (text.trim().isNotEmpty) {
                      _messageController.clear();
                      _stopTyping();
                    }
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _handleTextChanged(String text) {
    final bloc = context.read<ChatBloc>();
    if (text.trim().isEmpty) {
      _stopTyping();
      return;
    }

    if (!_isReportingTyping) {
      _isReportingTyping = true;
      bloc.add(const ChatTypingRequested(true));
      _typingKeepaliveTimer = Timer.periodic(
        const Duration(seconds: 2),
        (_) => bloc.add(const ChatTypingRequested(true)),
      );
    }

    _typingStopTimer?.cancel();
    _typingStopTimer = Timer(const Duration(milliseconds: 1400), _stopTyping);
  }

  void _stopTyping() {
    if (!_isReportingTyping) {
      return;
    }
    _isReportingTyping = false;
    _typingStopTimer?.cancel();
    _typingKeepaliveTimer?.cancel();
    context.read<ChatBloc>().add(const ChatTypingRequested(false));
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) {
        return;
      }
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    });
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.currentRole});

  final ChatMessage message;
  final ChatRole currentRole;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final time = DateFormat.Hm().format(message.createdAt);

    if (message.isSystem) {
      final danger = message.isCriticalAlert;
      final safe = message.isSafeConfirmation;
      final accent = danger
          ? AppColors.flare
          : safe
          ? AppColors.evergreen
          : colors.primary;
      return Align(
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Semantics(
            label: 'Mensaje automático del sistema: ${message.content}',
            child: Container(
              key: Key('system-message-${message.id}'),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: danger ? AppColors.flareTint : AppColors.evergreenTint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: accent, width: danger ? 2 : 1),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    danger
                        ? Icons.emergency
                        : safe
                        ? Icons.verified_user_outlined
                        : Icons.smart_toy_outlined,
                    color: accent,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'SISTEMA',
                              style: textTheme.labelSmall?.copyWith(
                                color: accent,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              time,
                              style: textTheme.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          message.content,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final mine = message.senderRole == currentRole;
    final alignment = mine ? Alignment.centerRight : Alignment.centerLeft;
    final andinista = message.senderRole == ChatRole.andinista;
    final bubbleColor = andinista ? AppColors.evergreen : AppColors.flareTint;
    final foreground = andinista ? AppColors.ivory : AppColors.evergreen;
    final roleColor = andinista ? AppColors.evergreen : AppColors.flareOutline;
    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 470),
        child: Container(
          key: Key('human-message-${message.id}'),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 9),
          decoration: BoxDecoration(
            color: bubbleColor,
            border: andinista
                ? null
                : Border.all(color: AppColors.flare, width: 1.5),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(14),
              topRight: const Radius.circular(14),
              bottomLeft: Radius.circular(mine ? 14 : 4),
              bottomRight: Radius.circular(mine ? 4 : 14),
            ),
          ),
          child: Column(
            crossAxisAlignment: mine
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Text(
                message.senderRole.label,
                style: textTheme.labelSmall?.copyWith(
                  color: andinista ? foreground : roleColor,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                message.content,
                style: textTheme.bodyLarge?.copyWith(color: foreground),
              ),
              const SizedBox(height: 4),
              Text(
                time,
                style: textTheme.labelSmall?.copyWith(
                  color: andinista
                      ? AppColors.ivory.withValues(alpha: 0.82)
                      : AppColors.evergreenMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.isSending,
    required this.errorMessage,
    required this.onChanged,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool isSending;
  final String? errorMessage;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      elevation: 6,
      color: colors.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    errorMessage!,
                    style: TextStyle(color: colors.error),
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('chat-message-input'),
                      controller: controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onChanged: onChanged,
                      onSubmitted: (_) => onSend(),
                      decoration: const InputDecoration(
                        hintText: 'Escribe un mensaje',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    key: const Key('send-chat-message'),
                    onPressed: isSending ? null : onSend,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(52, 52),
                      padding: EdgeInsets.zero,
                    ),
                    child: isSending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator({required this.role});

  final ChatRole? role;

  @override
  Widget build(BuildContext context) {
    if (role == null) {
      return const SizedBox.shrink();
    }
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      label: '${role!.label} está escribiendo',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            '${role!.label} está escribiendo...',
            key: const Key('chat-typing-indicator'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _RescuerChatAlert extends StatelessWidget {
  const _RescuerChatAlert();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RescatistaAlertBloc, RescatistaAlertState>(
      builder: (context, state) {
        if (!state.hasCriticalAlert) {
          return const SizedBox.shrink();
        }
        final colors = Theme.of(context).colorScheme;
        return Container(
          key: const Key('chat-system-critical-alert'),
          width: double.infinity,
          color: colors.error,
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          child: Row(
            children: [
              Icon(Icons.emergency, color: colors.onError),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  state.systemAlertMessage ??
                      'ALERTA DE CAÍDA: revisa la ubicación de AND-01.',
                  style: TextStyle(
                    color: colors.onError,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.read<RescatistaAlertBloc>().add(
                  const RescatistaAlertAcknowledged(),
                ),
                style: TextButton.styleFrom(foregroundColor: colors.onError),
                child: const Text('DETENER'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.forum_outlined,
              size: 48,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 14),
            Text(
              'Aún no hay mensajes',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'El canal ya está conectado y listo para coordinar la expedición.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatError extends StatelessWidget {
  const _ChatError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 42,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () =>
                  context.read<ChatBloc>().add(const ChatStarted()),
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
