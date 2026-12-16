import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../tracking/domain/entities/tracked_position.dart';
import '../../domain/entities/current_weather.dart';
import '../bloc/weather_bloc.dart';

class WeatherCard extends StatelessWidget {
  const WeatherCard({required this.position, super.key});

  final TrackedPosition? position;

  void _updateWeather(BuildContext context) {
    final coordinates = position;
    if (coordinates == null) {
      return;
    }
    HapticFeedback.mediumImpact();
    context.read<WeatherBloc>().add(
      WeatherRequested(
        latitude: coordinates.latitude,
        longitude: coordinates.longitude,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final position = this.position;

    return BlocBuilder<WeatherBloc, WeatherState>(
      builder: (context, state) {
        final failed = state.status == WeatherStatus.failure;
        return Container(
          key: const Key('weather-card'),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: failed ? AppColors.flareTint : AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: failed ? AppColors.flare : colors.outlineVariant,
              width: failed ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.cloud_outlined, color: colors.primary, size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Clima en la posición',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (state.status == WeatherStatus.loading)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.4),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                position == null
                    ? 'Esperando una ubicación registrada del andinista.'
                    : '${position.latitude.toStringAsFixed(5)}, '
                          '${position.longitude.toStringAsFixed(5)}',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 18),
              switch (state.status) {
                WeatherStatus.initial => _WeatherInitial(position: position),
                WeatherStatus.loading => const _WeatherLoading(),
                WeatherStatus.loaded => _WeatherValues(weather: state.weather!),
                WeatherStatus.failure => const _WeatherFailure(),
              },
              const SizedBox(height: 18),
              if (state.status == WeatherStatus.failure)
                FilledButton.icon(
                  key: const Key('retry-weather-button'),
                  onPressed: position == null
                      ? null
                      : () => _updateWeather(context),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                )
              else
                FilledButton.icon(
                  key: const Key('update-weather-button'),
                  onPressed:
                      position == null || state.status == WeatherStatus.loading
                      ? null
                      : () => _updateWeather(context),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Actualizar'),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _WeatherInitial extends StatelessWidget {
  const _WeatherInitial({required this.position});

  final TrackedPosition? position;

  @override
  Widget build(BuildContext context) {
    return Text(
      position == null
          ? 'La consulta estará disponible al recibir la posición.'
          : 'Consulta las condiciones actuales con Open-Meteo.',
    );
  }
}

class _WeatherLoading extends StatelessWidget {
  const _WeatherLoading();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: const Text('Consultando temperatura y viento…'),
    );
  }
}

class _WeatherValues extends StatelessWidget {
  const _WeatherValues({required this.weather});

  final CurrentWeather weather;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 300;
        final values = [
          _WeatherValue(
            icon: Icons.thermostat,
            value: '${weather.temperatureCelsius.toStringAsFixed(1)} °C',
            label: 'Temperatura',
          ),
          _WeatherValue(
            icon: Icons.air,
            value: '${weather.windSpeedKmh.toStringAsFixed(1)} km/h',
            label: 'Viento',
          ),
        ];
        if (stacked) {
          return Column(
            children: [
              values[0],
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: colors.outlineVariant),
              ),
              values[1],
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: values[0]),
            Container(width: 1, height: 58, color: colors.outlineVariant),
            Expanded(child: values[1]),
          ],
        );
      },
    );
  }
}

class _WeatherValue extends StatelessWidget {
  const _WeatherValue({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Icon(icon, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          textAlign: TextAlign.center,
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w900,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: textTheme.bodySmall),
      ],
    );
  }
}

class _WeatherFailure extends StatelessWidget {
  const _WeatherFailure();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.cloud_off_outlined, color: colors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'No se pudo obtener el clima',
              style: TextStyle(
                color: AppColors.flareOutline,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
