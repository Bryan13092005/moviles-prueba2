import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../andinista/data/datasources/alert_audio_data_source.dart';
import '../../../andinista/domain/entities/fall_event.dart';
import '../../../andinista/domain/repositories/fall_alert_repository.dart';

sealed class RescatistaAlertEvent extends Equatable {
  const RescatistaAlertEvent();

  @override
  List<Object?> get props => [];
}

class RescatistaAlertStarted extends RescatistaAlertEvent {
  const RescatistaAlertStarted();
}

class CriticalFallReceived extends RescatistaAlertEvent {
  const CriticalFallReceived(this.event);

  final FallEvent event;

  @override
  List<Object?> get props => [event];
}

class RescatistaAlertFailed extends RescatistaAlertEvent {
  const RescatistaAlertFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class RescatistaAlertAcknowledged extends RescatistaAlertEvent {
  const RescatistaAlertAcknowledged();
}

class RescatistaSystemAlertReceived extends RescatistaAlertEvent {
  const RescatistaSystemAlertReceived(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class RescatistaAlertState extends Equatable {
  const RescatistaAlertState({
    this.latestEvent,
    this.systemAlertMessage,
    this.errorMessage,
  });

  final FallEvent? latestEvent;
  final String? systemAlertMessage;
  final String? errorMessage;

  bool get hasCriticalAlert =>
      latestEvent != null || systemAlertMessage != null;

  RescatistaAlertState copyWith({
    FallEvent? latestEvent,
    String? systemAlertMessage,
    String? errorMessage,
    bool clearAlert = false,
    bool clearError = false,
  }) {
    return RescatistaAlertState(
      latestEvent: clearAlert ? null : latestEvent ?? this.latestEvent,
      systemAlertMessage: clearAlert
          ? null
          : systemAlertMessage ?? this.systemAlertMessage,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [latestEvent, systemAlertMessage, errorMessage];
}

class RescatistaAlertBloc
    extends Bloc<RescatistaAlertEvent, RescatistaAlertState> {
  RescatistaAlertBloc(this._fallAlertRepository, this._audioDataSource)
    : super(const RescatistaAlertState()) {
    on<RescatistaAlertStarted>(_onStarted);
    on<CriticalFallReceived>(_onCriticalFallReceived);
    on<RescatistaSystemAlertReceived>(_onSystemAlertReceived);
    on<RescatistaAlertFailed>(_onFailed);
    on<RescatistaAlertAcknowledged>(_onAcknowledged);
  }

  final FallAlertRepository _fallAlertRepository;
  final AlertAudioDataSource _audioDataSource;
  StreamSubscription<FallEvent>? _subscription;

  void _onStarted(
    RescatistaAlertStarted event,
    Emitter<RescatistaAlertState> emit,
  ) {
    _subscription ??= _fallAlertRepository.watchFallEvents().listen(
      (fallEvent) => add(CriticalFallReceived(fallEvent)),
      onError: (Object error) => add(RescatistaAlertFailed(error.toString())),
    );
  }

  Future<void> _onCriticalFallReceived(
    CriticalFallReceived event,
    Emitter<RescatistaAlertState> emit,
  ) async {
    emit(state.copyWith(latestEvent: event.event, clearError: true));
    await _startAlarm(emit);
  }

  Future<void> _onSystemAlertReceived(
    RescatistaSystemAlertReceived event,
    Emitter<RescatistaAlertState> emit,
  ) async {
    emit(state.copyWith(systemAlertMessage: event.message, clearError: true));
    await _startAlarm(emit);
  }

  void _onFailed(
    RescatistaAlertFailed event,
    Emitter<RescatistaAlertState> emit,
  ) {
    emit(state.copyWith(errorMessage: event.message));
  }

  Future<void> _onAcknowledged(
    RescatistaAlertAcknowledged event,
    Emitter<RescatistaAlertState> emit,
  ) async {
    try {
      await _audioDataSource.stopAlarm();
      emit(state.copyWith(clearAlert: true, clearError: true));
    } on PlatformException catch (error) {
      emit(
        state.copyWith(
          errorMessage: error.message ?? 'No se pudo detener la alarma.',
        ),
      );
    }
  }

  Future<void> _startAlarm(Emitter<RescatistaAlertState> emit) async {
    try {
      await _audioDataSource.startAlarm();
    } on MissingPluginException {
      emit(
        state.copyWith(
          errorMessage: 'La alarma nativa solo está disponible en Android.',
        ),
      );
    } on PlatformException catch (error) {
      emit(
        state.copyWith(
          errorMessage: error.message ?? 'No se pudo activar la alarma.',
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    try {
      await _audioDataSource.stopAlarm();
    } on MissingPluginException {
      // Android-only channel is unavailable in host-side widget tests.
    }
    return super.close();
  }
}
