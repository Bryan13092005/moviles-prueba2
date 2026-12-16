import 'package:material_ui/material_ui.dart';

class AndinistaPage extends StatelessWidget {
  const AndinistaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _RolePage(
      title: 'Andinista',
      description: 'Panel del Andinista',
      icon: Icons.hiking,
    );
  }
}

class _RolePage extends StatelessWidget {
  const _RolePage({
    required this.title,
    required this.description,
    required this.icon,
  });

  final String title;
  final String description;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          key: const Key('exit-role'),
          tooltip: 'Salir',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Salir'),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(description, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              'Expedición EXP-COTOPAXI-01',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
