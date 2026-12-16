import 'package:equatable/equatable.dart';

import 'dart:async';

import '../../domain/entities/acceleration_reading.dart';
import '../../domain/entities/sensor_mode.dart';

sealed class FallDetectionEvent extends Equatable {
  const FallDetectionEvent();

  @override
  List<Object?> get props => [];
}

class FallDetectionStarted extends FallDetectionEvent {
  const FallDetectionStarted({this.startNativeSession = true});

  final bool startNativeSession;

  @override
  List<Object?> get props => [startNativeSession];
}

class AndinistaSessionStopped extends FallDetectionEvent {
  const AndinistaSessionStopped([this.completion]);

  final Completer<void>? completion;
}

class FallSensorModeChanged extends FallDetectionEvent {
  const FallSensorModeChanged(this.mode);

  final SensorMode mode;

  @override
  List<Object?> get props => [mode];
}

class SimulatorAccelerationChanged extends FallDetectionEvent {
  const SimulatorAccelerationChanged(this.magnitude);

  final double magnitude;

  @override
  List<Object?> get props => [magnitude];
}

class FallSimulationRequested extends FallDetectionEvent {
  const FallSimulationRequested();
}

class FallDetectionReadingUpdated extends FallDetectionEvent {
  const FallDetectionReadingUpdated(this.reading);

  final AccelerationReading reading;

  @override
  List<Object?> get props => [reading];
}

class FallSensorFailed extends FallDetectionEvent {
  const FallSensorFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class AndinistaConfirmedSafe extends FallDetectionEvent {
  const AndinistaConfirmedSafe();
}

class FallCountdownTicked extends FallDetectionEvent {
  const FallCountdownTicked();
}

class FallAlarmFailed extends FallDetectionEvent {
  const FallAlarmFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
