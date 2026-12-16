import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/alpine_pulse.dart';
import '../../../andinista/domain/entities/fall_event.dart';
import '../../../chat/domain/entities/chat_message.dart';
import '../../../chat/presentation/bloc/chat_bloc.dart';
import '../../../chat/presentation/pages/chat_page.dart';
import '../../../chat/presentation/widgets/chat_access_bar.dart';
import '../../../tracking/domain/entities/tracked_position.dart';
import '../../../tracking/presentation/bloc/rescatista_location_bloc.dart';
import '../../../weather/presentation/bloc/weather_bloc.dart';
import '../../../weather/presentation/widgets/weather_card.dart';
import '../bloc/rescatista_alert_bloc.dart';

class RescatistaPage extends StatelessWidget {
  const RescatistaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              getIt<RescatistaAlertBloc>()..add(const RescatistaAlertStarted()),
        ),
        BlocProvider(
          create: (_) =>
              getIt<RescatistaLocationBloc>()
                ..add(const RescatistaLocationStarted()),
        ),
        BlocProvider(create: (_) => getIt<WeatherBloc>()),
        BlocProvider(
          create: (_) =>
              getIt<ChatBloc>(param1: ChatRole.rescatista)
                ..add(const ChatStarted()),
        ),
      ],
      child: const _RescatistaView(),
    );
  }
}

class _RescatistaView extends StatelessWidget {
  const _RescatistaView();

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<ChatBloc, ChatState>(
          listenWhen: (previous, current) =>
              previous.latestNotificationId != current.latestNotificationId,
          listener: _showChatNotification,
        ),
        BlocListener<ChatBloc, ChatState>(
          listenWhen: (previous, current) =>
              previous.latestCriticalAlertId != current.latestCriticalAlertId,
          listener: (context, state) {
            final alertId = state.latestCriticalAlertId;
            if (alertId == null) {
              return;
            }
            final alert = state.messages.firstWhere(
              (message) => message.id == alertId,
            );
            context.read<RescatistaAlertBloc>().add(
              RescatistaSystemAlertReceived(alert.content),
            );
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Rescatista'),
          leading: IconButton(
            key: const Key('exit-role'),
            tooltip: 'Salir',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(foregroundColor: AppColors.ivory),
              child: const Text('Salir'),
            ),
          ],
        ),
        body: BlocBuilder<RescatistaLocationBloc, RescatistaLocationState>(
          builder: (context, locationState) {
            return BlocBuilder<RescatistaAlertBloc, RescatistaAlertState>(
              builder: (context, state) {
                final event = state.latestEvent;
                return SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.health_and_safety_outlined,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Panel del Rescatista',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      Text(
                        'Expedición EXP-COTOPAXI-01',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _LivePositionMap(
                        position: locationState.position,
                        isLoading: locationState.isLoading,
                        hasEmergency: state.hasCriticalAlert,
                      ),
                      if (locationState.errorMessage != null) ...[
                        const SizedBox(height: 10),
                        _InlineError(locationState.errorMessage!),
                      ],
                      const SizedBox(height: 18),
                      WeatherCard(position: locationState.position),
                      const SizedBox(height: 18),
                      if (state.hasCriticalAlert)
                        _CriticalAlert(
                          event: event,
                          systemMessage: state.systemAlertMessage,
                        )
                      else
                        const _MonitoringCard(),
                      if (state.errorMessage != null) ...[
                        const SizedBox(height: 14),
                        _InlineError(state.errorMessage!),
                      ],
                    ],
                  ),
                );
              },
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
        builder: (_) => const ChatPage(role: ChatRole.rescatista),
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
}

class _LivePositionMap extends StatefulWidget {
  const _LivePositionMap({
    required this.position,
    required this.isLoading,
    required this.hasEmergency,
  });

  final TrackedPosition? position;
  final bool isLoading;
  final bool hasEmergency;

  @override
  State<_LivePositionMap> createState() => _LivePositionMapState();
}

class _LivePositionMapState extends State<_LivePositionMap> {
  static const _mountainCenter = LatLng(-1.0733, -78.6268);
  final MapController _controller = MapController();
  bool _mapReady = false;

  @override
  void didUpdateWidget(covariant _LivePositionMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final position = widget.position;
    if (position != null &&
        (oldWidget.position == null ||
            oldWidget.position!.latitude != position.latitude ||
            oldWidget.position!.longitude != position.longitude)) {
      _moveTo(position);
    }
  }

  void _moveTo(TrackedPosition position) {
    if (!_mapReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _mapReady) {
          _controller.move(LatLng(position.latitude, position.longitude), 14);
        }
      });
      return;
    }
    _controller.move(LatLng(position.latitude, position.longitude), 14);
  }

  @override
  Widget build(BuildContext context) {
    final position = widget.position;
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: const Key('live-location-map'),
          height: 390,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Stack(
            children: [
              FlutterMap(
                mapController: _controller,
                options: MapOptions(
                  initialCenter: position == null
                      ? _mountainCenter
                      : LatLng(position.latitude, position.longitude),
                  initialZoom: position == null ? 9 : 14,
                  minZoom: 6,
                  maxZoom: 18,
                  onMapReady: () {
                    _mapReady = true;
                    if (widget.position != null) {
                      _moveTo(widget.position!);
                    }
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.rescate_andinista',
                  ),
                  if (position != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(position.latitude, position.longitude),
                          width: 58,
                          height: 58,
                          child: AlpinePulse(
                            key: const Key('andinista-map-marker'),
                            active: true,
                            color: widget.hasEmergency
                                ? AppColors.flare
                                : AppColors.evergreen,
                            maxScale: 1.7,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: widget.hasEmergency
                                    ? AppColors.flare
                                    : AppColors.evergreen,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.ivory,
                                  width: 4,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x59003D05),
                                    blurRadius: 10,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const SizedBox(
                                width: 58,
                                height: 58,
                                child: Icon(
                                  Icons.hiking,
                                  color: AppColors.ivory,
                                  size: 28,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              Positioned(
                right: 8,
                bottom: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.ivory.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.all(Radius.circular(6)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                    child: Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.evergreen,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            if (widget.isLoading)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Icon(
                position == null ? Icons.location_searching : Icons.my_location,
                size: 18,
                color: colors.primary,
              ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                position == null
                    ? 'Esperando la primera ubicación del andinista…'
                    : 'AND-01 · ${position.latitude.toStringAsFixed(5)}, '
                          '${position.longitude.toStringAsFixed(5)} · '
                          'actualizado ${DateFormat.Hm().format(position.recordedAt.toLocal())}',
                style: Theme.of(context).textTheme.bodyMedium,
                softWrap: true,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(padding: const EdgeInsets.all(16), child: Text(message)),
    );
  }
}

class _MonitoringCard extends StatelessWidget {
  const _MonitoringCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: const Row(
        children: [
          Icon(Icons.radar, size: 30),
          SizedBox(width: 14),
          Expanded(
            child: Text(
              'Monitoreando alertas críticas del andinista en tiempo real.',
            ),
          ),
        ],
      ),
    );
  }
}

class _CriticalAlert extends StatelessWidget {
  const _CriticalAlert({required this.event, required this.systemMessage});

  final FallEvent? event;
  final String? systemMessage;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('critical-fall-alert'),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.flare,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.flareOutline, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.emergency, color: AppColors.ivory),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'ALERTA CRÍTICA: POSIBLE CAÍDA',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.ivory,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            systemMessage ?? 'Andinista AND-01 no respondió en 20 segundos.',
            style: const TextStyle(
              color: AppColors.ivory,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (event != null) ...[
            const SizedBox(height: 8),
            Text(
              'Coordenadas: ${event!.latitude.toStringAsFixed(5)}, '
              '${event!.longitude.toStringAsFixed(5)}',
              style: const TextStyle(
                color: AppColors.ivory,
                fontSize: 19,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () => context.read<RescatistaAlertBloc>().add(
              const RescatistaAlertAcknowledged(),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.ivory,
              foregroundColor: AppColors.evergreen,
            ),
            child: const Text('ENTENDIDO · DETENER ALARMA'),
          ),
        ],
      ),
    );
  }
}
