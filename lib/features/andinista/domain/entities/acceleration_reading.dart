import 'package:equatable/equatable.dart';

import 'sensor_mode.dart';

class AccelerationReading extends Equatable {
  const AccelerationReading({
    required this.magnitude,
    required this.mode,
    required this.fallDetected,
  });

  final double magnitude;
  final SensorMode mode;
  final bool fallDetected;

  @override
  List<Object> get props => [magnitude, mode, fallDetected];
}
