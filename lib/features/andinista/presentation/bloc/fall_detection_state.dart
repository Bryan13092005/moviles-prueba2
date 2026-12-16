import 'package:equatable/equatable.dart';

import '../../domain/entities/sensor_mode.dart';

enum FallAlertPhase { monitoring, countdown, confirming, alerted, safe }

class FallDetectionState extends Equatable {
  const FallDetectionState({
    this.magnitude = 9.81,
    this.mode = SensorMode.real,
    this.simulatorMagnitude = 9.81,
    this.remainingSeconds = 20,
    this.phase = FallAlertPhase.monitoring,
    this.errorMessage,
  });

  final double magnitude;
  final SensorMode mode;
  final double simulatorMagnitude;
  final int remainingSeconds;
  final FallAlertPhase phase;
  final String? errorMessage;

  bool get isCountingDown => phase == FallAlertPhase.countdown;

  FallDetectionState copyWith({
    double? magnitude,
    SensorMode? mode,
    double? simulatorMagnitude,
    int? remainingSeconds,
    FallAlertPhase? phase,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FallDetectionState(
      magnitude: magnitude ?? this.magnitude,
      mode: mode ?? this.mode,
      simulatorMagnitude: simulatorMagnitude ?? this.simulatorMagnitude,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      phase: phase ?? this.phase,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    magnitude,
    mode,
    simulatorMagnitude,
    remainingSeconds,
    phase,
    errorMessage,
  ];
}
