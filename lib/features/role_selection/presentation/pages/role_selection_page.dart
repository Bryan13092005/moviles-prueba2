import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../andinista/presentation/pages/andinista_page.dart';
import '../../../rescatista/presentation/pages/rescatista_page.dart';

class RoleSelectionPage extends StatelessWidget {
  const RoleSelectionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxHeight < 650;
          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, compact ? 18 : 30, 20, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: EdgeInsets.all(compact ? 22 : 30),
                        decoration: BoxDecoration(
                          color: AppColors.evergreen,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: compact ? 88 : 112,
                              height: compact ? 88 : 112,
                              padding: const EdgeInsets.all(12),
                              decoration: const BoxDecoration(
                                color: AppColors.ivory,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.terrain_rounded,
                                color: AppColors.evergreen,
                                size: 52,
                              ),
                            ),
                            SizedBox(height: compact ? 16 : 22),
                            Text(
                              'RESCATE\nANDINISTA',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineLarge
                                  ?.copyWith(
                                    color: AppColors.ivory,
                                    fontWeight: FontWeight.w900,
                                    height: 0.98,
                                    letterSpacing: -0.8,
                                  ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'COTOPAXI · CHIMBORAZO',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.ivory,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: compact ? 22 : 30),
                      Text(
                        'Selecciona tu función en la expedición',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        key: const Key('enter-as-andinista'),
                        onPressed: () =>
                            _openRole(context, const AndinistaPage()),
                        icon: const Icon(Icons.hiking),
                        label: const Text('Entrar como Andinista'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(64),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        key: const Key('enter-as-rescatista'),
                        onPressed: () =>
                            _openRole(context, const RescatistaPage()),
                        icon: const Icon(Icons.health_and_safety_outlined),
                        label: const Text('Entrar como Rescatista'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.flare,
                          foregroundColor: AppColors.ivory,
                          minimumSize: const Size.fromHeight(64),
                          textStyle: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _openRole(BuildContext context, Widget page) {
    HapticFeedback.mediumImpact();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }
}
