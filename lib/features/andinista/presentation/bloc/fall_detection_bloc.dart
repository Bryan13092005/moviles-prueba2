import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/alert_audio_data_source.dart';
import '../../domain/entities/sensor_mode.dart';
import '../../domain/repositories/accelerometer_repository.dart';
import '../../domain/repositories/fall_alert_repository.dart';
import 'fall_detection_event.dart';
import 'fall_detection_state.dart';

class FallDetectionBloc extends Bloc<FallDetectionEvent, FallDetectionState> {
  FallDetectionBloc(
    this._accelerometerRepository,
    this._fallAlertRepository,
    this._audioDataSource,
  ) : super(const FallDetectionState()) {
    on<FallDetectionStarted>(_onStarted);
    on<AndinistaSessionStopped>(_onSessionStopped);
    on<FallSensorModeChanged>(_onModeChanged);
    on<SimulatorAccelerationChanged>(_onSimulatorAccelerationChanged);
    on<FallSimulationRequested>(_onSimulationRequested);
    on<FallDetectionReadingUpdated>(_onReadingUpdated);
    on<FallSensorFailed>(_onSensorFailed);
    on<AndinistaConfirmedSafe>(_onConfirmedSafe);
    on<FallCountdownTicked>(_onCountdownTicked);
    on<FallAlarmFailed>(_onAlarmFailed);
  }

  static const int _countdownDurationSeconds = 20;

  final AccelerometerRepository _accelerometerRepository;
  final FallAlertRepository _fallAlertRepository;
  final AlertAudioDataSource _audioDataSource;
  StreamSubscription<Object>? _sensorSubscription;
  Timer? _countdownTimer;

  Future<void> _onStarted(
    FallDetectionStarted event,
    Emitter<FallDetectionState> emit,
  ) async {
    if (event.startNativeSession) {
      unawaited(_startNativeSession());
    }
    _sensorSubscription ??= _accelerometerRepository.readings.listen(
      (reading) => add(FallDetectionReadingUpdated(reading)),
      onError: (Object error) => add(FallSensorFailed(error.toString())),
    );
    try {
      await _accelerometerRepository.start(state.mode);
    } on Object catch (error) {
      emit(state.copyWith(errorMessage: _message(error)));
    }
  }

  Future<void> _startNativeSession() async {
    try {
      await _audioDataSource.startAndinistaSession();
    } on MissingPluginException {
      // The native foreground service is Android-only.
    } on PlatformException catch (error) {
      add(
        FallSensorFailed(error.message ?? 'No se pudo activar el monitoreo.'),
      );
    }
  }

  Future<void> _onSessionStopped(
    AndinistaSessionStopped event,
    Emitter<FallDetectionState> emit,
  ) async {
    _countdownTimer?.cancel();
    try {
      await _audioDataSource.stopAndinistaSession();
    } on MissingPluginException {
      // The native foreground service is Android-only.
    } on PlatformException catch (error) {
      add(
        FallSensorFailed(
          error.message ?? 'No se pudo detener el monitoreo nativo.',
        ),
      );
    } finally {
      event.completion?.complete();
    }
    emit(
      state.copyWith(
        phase: FallAlertPhase.monitoring,
        remainingSeconds: _countdownDurationSeconds,
        clearError: true,
      ),
    );
  }

  Future<void> _onModeChanged(
    FallSensorModeChanged event,
    Emitter<FallDetectionState> emit,
  ) async {
    emit(
      state.copyWith(
        mode: event.mode,
        simulatorMagnitude: 9.81,
        clearError: true,
      ),
    );
    try {
      await _accelerometerRepository.setMode(event.mode);
    } on Object catch (error) {
      emit(state.copyWith(errorMessage: _message(error)));
    }
  }

  void _onSimulatorAccelerationChanged(
    SimulatorAccelerationChanged event,
    Emitter<FallDetectionState> emit,
  ) {
    emit(state.copyWith(simulatorMagnitude: event.magnitude));
    _accelerometerRepository.setSimulatorAcceleration(event.magnitude);
  }

  Future<void> _onSimulationRequested(
    FallSimulationRequested event,
    Emitter<FallDetectionState> emit,
  ) async {
    emit(
      state.copyWith(
        mode: SensorMode.simulator,
        simulatorMagnitude: 36,
        clearError: true,
      ),
    );
    try {
      await _accelerometerRepository.simulateFall();
    } on Object catch (error) {
      emit(state.copyWith(errorMessage: _message(error)));
    }
  }

  void _onReadingUpdated(
    FallDetectionReadingUpdated event,
    Emitter<FallDetectionState> emit,
  ) {
    emit(
      state.copyWith(
        magnitude: event.reading.magnitude,
        mode: event.reading.mode,
      ),
    );
    if (event.reading.fallDetected &&
        state.phase != FallAlertPhase.countdown &&
        state.phase != FallAlertPhase.confirming) {
      _startCountdown(emit);
    }
  }

  void _startCountdown(Emitter<FallDetectionState> emit) {
    emit(
      state.copyWith(
        phase: FallAlertPhase.countdown,
        remainingSeconds: _countdownDurationSeconds,
        clearError: true,
      ),
    );
    _scheduleCountdown();
    unawaited(startAlarmForCountdown());
  }

  void _onSensorFailed(
    FallSensorFailed event,
    Emitter<FallDetectionState> emit,
  ) {
    emit(state.copyWith(errorMessage: event.message));
  }

  Future<void> _onConfirmedSafe(
    AndinistaConfirmedSafe event,
    Emitter<FallDetectionState> emit,
  ) async {
    if (!state.isCountingDown) {
      return;
    }

    _countdownTimer?.cancel();
    emit(state.copyWith(phase: FallAlertPhase.confirming));
    try {
      await _audioDataSource.stopAlarm();
      await _fallAlertRepository.confirmSafe();
      emit(
        state.copyWith(
          phase: FallAlertPhase.safe,
          remainingSeconds: _countdownDurationSeconds,
          clearError: true,
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          phase: FallAlertPhase.countdown,
          errorMessage: _message(error),
        ),
      );
      _scheduleCountdown();
    }
  }

  Future<void> _onCountdownTicked(
    FallCountdownTicked event,
    Emitter<FallDetectionState> emit,
  ) async {
    if (!state.isCountingDown) {
      return;
    }

    if (state.remainingSeconds > 1) {
      emit(state.copyWith(remainingSeconds: state.remainingSeconds - 1));
      return;
    }

    _countdownTimer?.cancel();
    emit(state.copyWith(remainingSeconds: 0, phase: FallAlertPhase.confirming));
    try {
      await _audioDataSource.stopAlarm();
      await _fallAlertRepository.reportFall();
      emit(
        state.copyWith(
          phase: FallAlertPhase.alerted,
          remainingSeconds: 0,
          clearError: true,
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          phase: FallAlertPhase.alerted,
          errorMessage: _message(error),
        ),
      );
    }
  }

  void _onAlarmFailed(FallAlarmFailed event, Emitter<FallDetectionState> emit) {
    emit(state.copyWith(errorMessage: event.message));
  }

  void _scheduleCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => add(const FallCountdownTicked()),
    );
  }

  Future<void> startAlarmForCountdown() async {
    try {
      await _audioDataSource.startAlarm();
    } on MissingPluginException {
      add(
        const FallAlarmFailed(
          'La alarma nativa solo está disponible en Android.',
        ),
      );
    } on PlatformException catch (error) {
      add(FallAlarmFailed(error.message ?? 'No se pudo activar la alarma.'));
    }
  }

  String _message(Object error) {
    final message = error.toString();
    return message.startsWith('Exception: ')
        ? message.substring('Exception: '.length)
        : message;
  }

  @override
  Future<void> close() async {
    _countdownTimer?.cancel();
    final sensorDisposal = _accelerometerRepository.dispose();
    await _sensorSubscription?.cancel();
    try {
      await _audioDataSource.stopAlarm();
    } on MissingPluginException {
      // Android-only channel is unavailable in host-side widget tests.
    }
    await sensorDisposal;
    return super.close();
  }
}
