import 'package:equatable/equatable.dart';

class CurrentWeather extends Equatable {
  const CurrentWeather({
    required this.temperatureCelsius,
    required this.windSpeedKmh,
    required this.observedAt,
  });

  final double temperatureCelsius;
  final double windSpeedKmh;
  final DateTime observedAt;

  @override
  List<Object?> get props => [temperatureCelsius, windSpeedKmh, observedAt];
}
