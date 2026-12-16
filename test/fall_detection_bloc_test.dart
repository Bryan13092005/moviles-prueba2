import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rescate_andinista/features/andinista/data/datasources/accelerometer_data_source.dart';
import 'package:rescate_andinista/features/andinista/data/datasources/alert_audio_data_source.dart';
import 'package:rescate_andinista/features/andinista/domain/entities/acceleration_reading.dart';
import 'package:rescate_andinista/features/andinista/domain/entities/fall_event.dart';
import 'package:rescate_andinista/features/andinista/domain/entities/sensor_mode.dart';
import 'package:rescate_andinista/features/andinista/domain/repositories/accelerometer_repository.dart';
import 'package:rescate_andinista/features/andinista/domain/repositories/fall_alert_repository.dart';
import 'package:rescate_andinista/features/andinista/presentation/bloc/fall_detection_bloc.dart';
import 'package:rescate_andinista/features/andinista/presentation/bloc/fall_detection_event.dart';
import 'package:rescate_andinista/features/andinista/presentation/bloc/fall_detection_state.dart';

void main() {
  late FakeAccelerometerRepository accelerometer;
  late FakeFallAlertRepository alerts;
  late FakeAlertAudioDataSource audio;
  late FallDetectionBloc bloc;

  setUp(() async {
    accelerometer = FakeAccelerometerRepository();
    alerts = FakeFallAlertRepository();
    audio = FakeAlertAudioDataSource();
    bloc = FallDetectionBloc(accelerometer, alerts, audio);
    bloc.add(const FallDetectionStarted());
    await _drainEvents();
  });

  tearDown(() async {
    await bloc.close();
  });

  test('starts a 20 second countdown and confirms the user is safe', () async {
    accelerometer.emitFall();
    await _drainEvents();

    expect(bloc.state.phase, FallAlertPhase.countdown);
    expect(bloc.state.remainingSeconds, 20);
    expect(audio.started, 1);

    bloc.add(const AndinistaConfirmedSafe());
    await _drainEvents();

    expect(bloc.state.phase, FallAlertPhase.safe);
    expect(audio.stopped, 1);
    expect(alerts.safeMessages, 1);
    expect(alerts.reportedFalls, 0);
  });

  test('reports one fall when the 20 second countdown expires', () async {
    accelerometer.emitFall();
    await _drainEvents();

    for (var second = 0; second < 20; second++) {
      bloc.add(const FallCountdownTicked());
    }
    await _drainEvents();

    expect(bloc.state.phase, FallAlertPhase.alerted);
    expect(bloc.state.remainingSeconds, 0);
    expect(alerts.reportedFalls, 1);
    expect(alerts.safeMessages, 0);
  });

  test('switches simulator mode and forwards manual acceleration', () async {
    bloc.add(const FallSensorModeChanged(SensorMode.simulator));
    bloc.add(const SimulatorAccelerationChanged(24.5));
    await _drainEvents();

    expect(accelerometer.mode, SensorMode.simulator);
    expect(accelerometer.manualMagnitude, 24.5);
    expect(bloc.state.mode, SensorMode.simulator);
    expect(bloc.state.simulatorMagnitude, 24.5);
  });

  test('simulator applies a moving average of 10 samples', () async {
    final dataSource = AccelerometerDataSource();
    final readings = <AccelerationReading>[];
    final subscription = dataSource.readings.listen(readings.add);
    await dataSource.setMode(SensorMode.simulator);

    for (var sample = 0; sample < 10; sample++) {
      dataSource.setSimulatorAcceleration(20);
    }
    await _drainEvents();

    expect(readings.last.magnitude, closeTo(20, 0.001));
    expect(readings.length, greaterThanOrEqualTo(11));

    await subscription.cancel();
    await dataSource.dispose();
  });
}

Future<void> _drainEvents() async {
  for (var i = 0; i < 8; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

class FakeAccelerometerRepository implements AccelerometerRepository {
  final StreamController<AccelerationReading> _controller =
      StreamController<AccelerationReading>.broadcast();

  SensorMode mode = SensorMode.real;
  double manualMagnitude = 9.81;

  @override
  Stream<AccelerationReading> get readings => _controller.stream;

  void emitFall() {
    _controller.add(
      AccelerationReading(magnitude: 9.81, mode: mode, fallDetected: true),
    );
  }

  @override
  Future<void> start(SensorMode mode) async {
    this.mode = mode;
  }

  @override
  Future<void> setMode(SensorMode mode) async {
    this.mode = mode;
  }

  @override
  void setSimulatorAcceleration(double magnitude) {
    manualMagnitude = magnitude;
  }

  @override
  Future<void> simulateFall() async {
    mode = SensorMode.simulator;
  }

  @override
  Future<void> dispose() => _controller.close();
}

class FakeFallAlertRepository implements FallAlertRepository {
  int reportedFalls = 0;
  int safeMessages = 0;

  @override
  Future<void> confirmSafe() async {
    safeMessages++;
  }

  @override
  Future<void> reportFall() async {
    reportedFalls++;
  }

  @override
  Stream<FallEvent> watchFallEvents() => const Stream<FallEvent>.empty();
}

class FakeAlertAudioDataSource implements AlertAudioDataSource {
  int started = 0;
  int stopped = 0;
  int sessionsStarted = 0;
  int sessionsStopped = 0;

  @override
  Future<void> startAlarm() async {
    started++;
  }

  @override
  Future<void> stopAlarm() async {
    stopped++;
  }

  @override
  Future<void> startAndinistaSession() async {
    sessionsStarted++;
  }

  @override
  Future<void> stopAndinistaSession() async {
    sessionsStopped++;
  }
}
