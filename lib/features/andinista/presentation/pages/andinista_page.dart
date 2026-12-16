import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/alpine_pulse.dart';
import '../../../chat/domain/entities/chat_message.dart';
import '../../../chat/presentation/bloc/chat_bloc.dart';
import '../../../chat/presentation/pages/chat_page.dart';
import '../../../chat/presentation/widgets/chat_access_bar.dart';
import '../../domain/entities/sensor_mode.dart';
import '../../../tracking/presentation/bloc/andinista_location_bloc.dart';
import '../bloc/fall_detection_bloc.dart';
import '../bloc/fall_detection_event.dart';
import '../bloc/fall_detection_state.dart';

class AndinistaPage extends StatelessWidget {
  const AndinistaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<FallDetectionBloc>()),
        BlocProvider(
          create: (_) =>
              getIt<AndinistaLocationBloc>()
                ..add(const AndinistaLocationStarted()),
        ),
        BlocProvider(
          create: (_) =>
              getIt<ChatBloc>(param1: ChatRole.andinista)
                ..add(const ChatStarted()),
        ),
      ],
      child: const _AndinistaView(),
    );
  }
}

class _AndinistaView extends StatelessWidget {
  const _AndinistaView();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return MultiBlocListener(
      listeners: [
        BlocListener<AndinistaLocationBloc, AndinistaLocationState>(
          listenWhen: (previous, current) =>
              previous.status == AndinistaLocationStatus.starting &&
              current.status != AndinistaLocationStatus.starting,
          listener: (context, state) {
            context.read<FallDetectionBloc>().add(
              FallDetectionStarted(
                startNativeSession:
                    state.status == AndinistaLocationStatus.tracking,
              ),
            );
          },
        ),
        BlocListener<ChatBloc, ChatState>(
          listenWhen: (previous, current) =>
              previous.latestNotificationId != current.latestNotificationId,
          listener: _showChatNotification,
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Andinista'),
          leading: IconButton(
            key: const Key('exit-role'),
            tooltip: 'Salir',
            onPressed: () => _exitRole(context),
            icon: const Icon(Icons.arrow_back),
          ),
          actions: [
            TextButton(
              onPressed: () => _exitRole(context),
              style: TextButton.styleFrom(foregroundColor: AppColors.ivory),
              child: const Text('Salir'),
            ),
          ],
        ),
        body: BlocConsumer<FallDetectionBloc, FallDetectionState>(
          listenWhen: (previous, current) => previous.phase != current.phase,
          listener: (context, state) {
            if (state.phase == FallAlertPhase.countdown) {
              HapticFeedback.heavyImpact();
              unawaited(_showFallCountdownDialog(context));
            } else if (ModalRoute.of(context)?.isCurrent == false) {
              Navigator.of(context).pop();
            }
          },
          builder: (context, state) {
            return SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  const _Header(),
                  const SizedBox(height: 14),
                  const _LocationTrackingCard(),
                  const SizedBox(height: 18),
                  _SensorCard(state: state, colorScheme: colorScheme),
                  const SizedBox(height: 14),
                  if (state.mode == SensorMode.simulator)
                    _SimulatorControls(state: state),
                  if (state.phase == FallAlertPhase.confirming) ...[
                    const SizedBox(height: 18),
                    const _ProgressPanel(),
                  ] else if (state.phase == FallAlertPhase.alerted) ...[
                    const SizedBox(height: 18),
                    const _OutcomePanel(
                      icon: Icons.emergency_share,
                      title: 'Alerta enviada al rescatista',
                      message: 'La emergencia y tu última posición quedaron registradas.',
                      isDanger: true,
                    ),
                  ] else if (state.phase == FallAlertPhase.safe) ...[
                    const SizedBox(height: 18),
                    const _OutcomePanel(
                      icon: Icons.check_circle_outline,
                      title: 'Todo está bien',
                      message:
                          'Se informó al equipo que no necesitas asistencia.',
                      isDanger: false,
                    ),
                  ],
                  if (state.errorMessage != null) ...[
                    const SizedBox(height: 14),
                    _ErrorPanel(message: state.errorMessage!),
                  ],
                ],
              ),
            );
          },
        ),
        bottomNavigationBar: BlocBuilder<ChatBloc, ChatState>(
          builder: (context, state) => ChatAccessBar(
            unreadCount: state.unreadCount,
            onPressed: () => _openChat(context),
          ),
        ),
      ),
    );
  }

  void _openChat(BuildContext context) {
    context.read<ChatBloc>().add(const ChatNotificationsRead());
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ChatPage(role: ChatRole.andinista),
      ),
    );
  }

  void _showChatNotification(BuildContext context, ChatState state) {
    final messageId = state.latestNotificationId;
    if (messageId == null) {
      return;
    }
    final message = state.messages.firstWhere(
      (candidate) => candidate.id == messageId,
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('${message.senderRole.label}: ${message.content}'),
          action: SnackBarAction(
            label: 'Abrir',
            onPressed: () => _openChat(context),
          ),
        ),
      );
  }

  Future<void> _showFallCountdownDialog(BuildContext context) {
    final bloc = context.read<FallDetectionBloc>();
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0xB3003D05),
      barrierLabel: 'Alerta de posible caída',
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, _, _) =>
          BlocProvider.value(value: bloc, child: const _FallCountdownDialog()),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curve = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curve,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.88, end: 1).animate(curve),
            child: child,
          ),
        );
      },
    );
  }

  void _exitRole(BuildContext context) {
    context.read<FallDetectionBloc>().add(const AndinistaSessionStopped());
    context.read<AndinistaLocationBloc>().add(const AndinistaLocationStopped());
    Navigator.of(context).pop();
  }
}

class _LocationTrackingCard extends StatelessWidget {
  const _LocationTrackingCard();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return BlocBuilder<AndinistaLocationBloc, AndinistaLocationState>(
      builder: (context, state) {
        final denied = state.status == AndinistaLocationStatus.denied;
        final unavailable = state.status == AndinistaLocationStatus.unavailable;
        final active = state.status == AndinistaLocationStatus.tracking;
        final accent = denied || unavailable ? colors.error : colors.primary;
        final icon = denied || unavailable
            ? Icons.location_off_outlined
            : active
            ? Icons.my_location
            : Icons.location_searching;
        final title = denied
            ? 'Se requiere permiso de ubicación'
            : unavailable
            ? 'Seguimiento temporalmente no disponible'
            : active
            ? 'Ubicación compartida'
            : 'Solicitando ubicación';
        final message =
            state.errorMessage ??
            (active
                ? 'El rescatista recibe tu posición automáticamente cada 15 segundos.'
                : 'Necesitamos el GPS para compartir tu posición con el equipo.');

        return Semantics(
          liveRegion: true,
          child: Container(
            key: const Key('location-tracking-status'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: (denied || unavailable)
                  ? colors.errorContainer
                  : colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: accent),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 40,
                  height: 40,
                  child: AlpinePulse(
                    active: active,
                    color: accent,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: active
                            ? AppColors.evergreenTint
                            : AppColors.ivory,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: accent),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: denied || unavailable
                              ? colors.onErrorContainer
                              : colors.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        message,
                        style: TextStyle(
                          color: denied || unavailable
                              ? colors.onErrorContainer
                              : colors.onSurfaceVariant,
                        ),
                      ),
                      if (state.position != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          '${state.position!.latitude.toStringAsFixed(5)}, '
                          '${state.position!.longitude.toStringAsFixed(5)}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.evergreen,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.hiking, color: AppColors.ivory),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Panel del Andinista',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.ivory,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Expedición EXP-COTOPAXI-01',
                  style: TextStyle(color: AppColors.ivory),
                ),
              ],
            ),
          ),
          const Icon(Icons.shield_outlined, color: AppColors.ivory),
        ],
      ),
    );
  }
}

class _SensorCard extends StatelessWidget {
  const _SensorCard({required this.state, required this.colorScheme});

  final FallDetectionState state;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    final isSimulator = state.mode == SensorMode.simulator;
    return Container(
      key: const Key('accelerometer-reading-card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isSimulator
                      ? 'Simulador de movimiento'
                      : 'Sensor del dispositivo',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              _ModeBadge(mode: state.mode),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            state.magnitude.toStringAsFixed(2),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.displayMedium?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            'm/s² · promedio móvil de 10 muestras',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 22),
          Material(
            color: colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: SwitchListTile(
                key: const Key('sensor-mode-switch'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Modo Simulador'),
                subtitle: Text(
                  isSimulator ? 'Lectura controlada' : 'Acelerómetro real',
                ),
                value: isSimulator,
                onChanged: (enabled) {
                  context.read<FallDetectionBloc>().add(
                    FallSensorModeChanged(
                      enabled ? SensorMode.simulator : SensorMode.real,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeBadge extends StatelessWidget {
  const _ModeBadge({required this.mode});

  final SensorMode mode;

  @override
  Widget build(BuildContext context) {
    final simulator = mode == SensorMode.simulator;
    final color = simulator ? AppColors.flare : AppColors.evergreen;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: simulator ? AppColors.flareTint : color,
        borderRadius: BorderRadius.circular(999),
        border: simulator ? Border.all(color: color, width: 1.5) : null,
      ),
      child: Text(
        'LECTURA ${mode.label}',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: simulator ? AppColors.flareOutline : AppColors.ivory,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _SimulatorControls extends StatelessWidget {
  const _SimulatorControls({required this.state});

  final FallDetectionState state;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Aceleración manual',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                '${state.simulatorMagnitude.toStringAsFixed(1)} m/s²',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          Slider(
            key: const Key('simulator-acceleration-slider'),
            value: state.simulatorMagnitude.clamp(0, 40).toDouble(),
            min: 0,
            max: 40,
            divisions: 80,
            label: state.simulatorMagnitude.toStringAsFixed(1),
            onChanged: (value) => context.read<FallDetectionBloc>().add(
              SimulatorAccelerationChanged(value),
            ),
          ),
          FilledButton.icon(
            key: const Key('simulate-fall-button'),
            onPressed: () => context.read<FallDetectionBloc>().add(
              const FallSimulationRequested(),
            ),
            icon: const Icon(Icons.report_problem_outlined),
            label: const Text('SIMULAR CAÍDA'),
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
              minimumSize: const Size.fromHeight(52),
              textStyle: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FallCountdownDialog extends StatelessWidget {
  const _FallCountdownDialog();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FallDetectionBloc, FallDetectionState>(
      builder: (context, state) {
        final progress = (state.remainingSeconds / 20).clamp(0.0, 1.0);
        return AlertDialog(
          key: const Key('fall-countdown'),
          backgroundColor: AppColors.flare,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: AppColors.ivory, width: 2),
          ),
          insetPadding: const EdgeInsets.all(18),
          contentPadding: const EdgeInsets.fromLTRB(22, 24, 22, 16),
          content: Semantics(
            liveRegion: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 52,
                  color: AppColors.ivory,
                ),
                const SizedBox(height: 8),
                Text(
                  'POSIBLE CAÍDA',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppColors.ivory,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'La alerta se enviará automáticamente en',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.ivory,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  key: const Key('countdown-seconds'),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: Tween<double>(begin: 0.78, end: 1).animate(
                        CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutCubic,
                        ),
                      ),
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: Text(
                      '${state.remainingSeconds}s',
                      key: ValueKey(state.remainingSeconds),
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        color: AppColors.ivory,
                        fontWeight: FontWeight.w900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    color: AppColors.ivory,
                    backgroundColor: AppColors.flareOutline,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  key: const Key('confirm-safe-button'),
                  onPressed: () => context.read<FallDetectionBloc>().add(
                    const AndinistaConfirmedSafe(),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.ivory,
                    foregroundColor: AppColors.evergreen,
                    minimumSize: const Size.fromHeight(64),
                  ),
                  child: const Text(
                    'ESTOY BIEN',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProgressPanel extends StatelessWidget {
  const _ProgressPanel();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Expanded(child: Text('Registrando el estado de la emergencia…')),
          ],
        ),
      ),
    );
  }
}

class _OutcomePanel extends StatelessWidget {
  const _OutcomePanel({
    required this.icon,
    required this.title,
    required this.message,
    required this.isDanger,
  });

  final IconData icon;
  final String title;
  final String message;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final color = isDanger
        ? Theme.of(context).colorScheme.error
        : AppColors.evergreen;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: color, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(message),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: colorScheme.onErrorContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: colorScheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}
