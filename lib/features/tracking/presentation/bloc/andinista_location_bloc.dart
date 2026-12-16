import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/tracked_position.dart';
import '../../domain/repositories/location_tracking_repository.dart';

sealed class AndinistaLocationEvent extends Equatable {
  const AndinistaLocationEvent();

  @override
  List<Object?> get props => [];
}

class AndinistaLocationStarted extends AndinistaLocationEvent {
  const AndinistaLocationStarted();
}

class AndinistaLocationTicked extends AndinistaLocationEvent {
  const AndinistaLocationTicked();
}

class AndinistaLocationStopped extends AndinistaLocationEvent {
  const AndinistaLocationStopped();
}

enum AndinistaLocationStatus {
  starting,
  tracking,
  denied,
  unavailable,
  stopped,
}

class AndinistaLocationState extends Equatable {
  const AndinistaLocationState({
    this.status = AndinistaLocationStatus.starting,
    this.position,
    this.errorMessage,
  });

  final AndinistaLocationStatus status;
  final TrackedPosition? position;
  final String? errorMessage;

  AndinistaLocationState copyWith({
    AndinistaLocationStatus? status,
    TrackedPosition? position,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AndinistaLocationState(
      status: status ?? this.status,
      position: position ?? this.position,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, position, errorMessage];
}

class AndinistaLocationBloc
    extends Bloc<AndinistaLocationEvent, AndinistaLocationState> {
  AndinistaLocationBloc(this._repository)
    : super(const AndinistaLocationState()) {
    on<AndinistaLocationStarted>(_onStarted);
    on<AndinistaLocationTicked>(_onTicked);
    on<AndinistaLocationStopped>(_onStopped);
  }

  static const publishInterval = Duration(seconds: 15);

  final LocationTrackingRepository _repository;
  Timer? _timer;
  bool _publishing = false;

  Future<void> _onStarted(
    AndinistaLocationStarted event,
    Emitter<AndinistaLocationState> emit,
  ) async {
    await _publish(emit);
    if (isClosed || state.status == AndinistaLocationStatus.denied) {
      return;
    }
    _timer ??= Timer.periodic(
      publishInterval,
      (_) => add(const AndinistaLocationTicked()),
    );
  }

  Future<void> _onTicked(
    AndinistaLocationTicked event,
    Emitter<AndinistaLocationState> emit,
  ) {
    return _publish(emit);
  }

  Future<void> _publish(Emitter<AndinistaLocationState> emit) async {
    if (_publishing || state.status == AndinistaLocationStatus.stopped) {
      return;
    }
    _publishing = true;
    try {
      final position = await _repository.publishCurrentPosition();
      emit(
        state.copyWith(
          status: AndinistaLocationStatus.tracking,
          position: position,
          clearError: true,
        ),
      );
    } on LocationPermissionDeniedException catch (error) {
      _timer?.cancel();
      _timer = null;
      emit(
        state.copyWith(
          status: AndinistaLocationStatus.denied,
          errorMessage: error.message,
        ),
      );
    } on TrackingLocationServiceDisabledException catch (error) {
      emit(
        state.copyWith(
          status: AndinistaLocationStatus.unavailable,
          errorMessage: error.message,
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          status: AndinistaLocationStatus.unavailable,
          errorMessage: _message(error),
        ),
      );
    } finally {
      _publishing = false;
    }
  }

  void _onStopped(
    AndinistaLocationStopped event,
    Emitter<AndinistaLocationState> emit,
  ) {
    _timer?.cancel();
    _timer = null;
    emit(state.copyWith(status: AndinistaLocationStatus.stopped));
  }

  String _message(Object error) {
    final message = error.toString();
    return message.startsWith('Bad state: ')
        ? message.substring('Bad state: '.length)
        : message;
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
