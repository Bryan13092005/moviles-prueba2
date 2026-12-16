import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/tracked_position.dart';
import '../../domain/repositories/location_tracking_repository.dart';

sealed class RescatistaLocationEvent extends Equatable {
  const RescatistaLocationEvent();

  @override
  List<Object?> get props => [];
}

class RescatistaLocationStarted extends RescatistaLocationEvent {
  const RescatistaLocationStarted();
}

class RescatistaLocationReceived extends RescatistaLocationEvent {
  const RescatistaLocationReceived(this.position);

  final TrackedPosition position;

  @override
  List<Object?> get props => [position];
}

class RescatistaLocationFailed extends RescatistaLocationEvent {
  const RescatistaLocationFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class RescatistaLocationState extends Equatable {
  const RescatistaLocationState({
    this.position,
    this.isLoading = true,
    this.errorMessage,
  });

  final TrackedPosition? position;
  final bool isLoading;
  final String? errorMessage;

  RescatistaLocationState copyWith({
    TrackedPosition? position,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return RescatistaLocationState(
      position: position ?? this.position,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [position, isLoading, errorMessage];
}

class RescatistaLocationBloc
    extends Bloc<RescatistaLocationEvent, RescatistaLocationState> {
  RescatistaLocationBloc(this._repository)
    : super(const RescatistaLocationState()) {
    on<RescatistaLocationStarted>(_onStarted);
    on<RescatistaLocationReceived>(_onReceived);
    on<RescatistaLocationFailed>(_onFailed);
  }

  final LocationTrackingRepository _repository;
  StreamSubscription<TrackedPosition>? _subscription;

  Future<void> _onStarted(
    RescatistaLocationStarted event,
    Emitter<RescatistaLocationState> emit,
  ) async {
    _subscription ??= _repository.watchAndinistaPosition().listen(
      (position) => add(RescatistaLocationReceived(position)),
      onError: (Object error) => add(RescatistaLocationFailed(_message(error))),
    );
    try {
      final position = await _repository.latestAndinistaPosition();
      if (position != null && _isNewerThanState(position)) {
        emit(
          state.copyWith(
            position: position,
            isLoading: false,
            clearError: true,
          ),
        );
      } else {
        emit(state.copyWith(isLoading: false));
      }
    } on Object catch (error) {
      emit(state.copyWith(isLoading: false, errorMessage: _message(error)));
    }
  }

  void _onReceived(
    RescatistaLocationReceived event,
    Emitter<RescatistaLocationState> emit,
  ) {
    if (_isNewerThanState(event.position)) {
      emit(
        state.copyWith(
          position: event.position,
          isLoading: false,
          clearError: true,
        ),
      );
    }
  }

  void _onFailed(
    RescatistaLocationFailed event,
    Emitter<RescatistaLocationState> emit,
  ) {
    emit(state.copyWith(isLoading: false, errorMessage: event.message));
  }

  bool _isNewerThanState(TrackedPosition position) {
    final current = state.position;
    return current == null || !position.recordedAt.isBefore(current.recordedAt);
  }

  String _message(Object error) {
    final message = error.toString();
    return message.startsWith('Bad state: ')
        ? message.substring('Bad state: '.length)
        : message;
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
