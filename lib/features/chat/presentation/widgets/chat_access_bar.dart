import 'package:material_ui/material_ui.dart';

class ChatAccessBar extends StatelessWidget {
  const ChatAccessBar({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      elevation: 6,
      color: colors.surface,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(20, 10, 20, 12),
        child: FilledButton.icon(
          key: const Key('open-chat-button'),
          onPressed: onPressed,
          icon: const Icon(Icons.forum_outlined),
          label: const Text(
            'Abrir chat',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
        ),
      ),
    );
  }
}
