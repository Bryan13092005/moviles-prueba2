import 'package:material_ui/material_ui.dart';

class ChatAccessBar extends StatelessWidget {
  const ChatAccessBar({
    required this.onPressed,
    this.unreadCount = 0,
    super.key,
  });

  final VoidCallback onPressed;
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      elevation: 6,
      color: colors.surface,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(20, 10, 20, 12),
        child: Badge(
          key: unreadCount > 0 ? const Key('chat-notification-badge') : null,
          isLabelVisible: unreadCount > 0,
          label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
          child: FilledButton.icon(
            key: const Key('open-chat-button'),
            onPressed: onPressed,
            icon: const Icon(Icons.forum_outlined),
            label: Text(
              unreadCount == 0
                  ? 'Abrir chat'
                  : 'Abrir chat · $unreadCount ${unreadCount == 1 ? 'nuevo' : 'nuevos'}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
            ),
          ),
        ),
      ),
    );
  }
}
