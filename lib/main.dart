import 'package:material_ui/material_ui.dart';

import 'core/di/injection_container.dart';
import 'features/role_selection/presentation/pages/role_selection_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rescate Andinista',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF176B58),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const RoleSelectionPage(),
    );
  }
}
