import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/current_weather.dart';
import '../../domain/usecases/get_current_weather.dart';

sealed class WeatherEvent extends Equatable {
  const WeatherEvent();

  @override
  List<Object?> get props => [];
}

class WeatherRequested extends WeatherEvent {
  const WeatherRequested({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  @override
  List<Object?> get props => [latitude, longitude];
}

enum WeatherStatus { initial, loading, loaded, failure }

class WeatherState extends Equatable {
  const WeatherState({
    this.status = WeatherStatus.initial,
    this.weather,
    this.latitude,
    this.longitude,
    this.errorMessage,
  });

  final WeatherStatus status;
  final CurrentWeather? weather;
  final double? latitude;
  final double? longitude;
  final String? errorMessage;

  WeatherState copyWith({
    WeatherStatus? status,
    CurrentWeather? weather,
    double? latitude,
    double? longitude,
    String? errorMessage,
    bool clearWeather = false,
    bool clearError = false,
  }) {
    return WeatherState(
      status: status ?? this.status,
      weather: clearWeather ? null : weather ?? this.weather,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    weather,
    latitude,
    longitude,
    errorMessage,
  ];
}

class WeatherBloc extends Bloc<WeatherEvent, WeatherState> {
  WeatherBloc(this._getCurrentWeather) : super(const WeatherState()) {
    on<WeatherRequested>(_onRequested);
  }

  final GetCurrentWeather _getCurrentWeather;

  Future<void> _onRequested(
    WeatherRequested event,
    Emitter<WeatherState> emit,
  ) async {
    emit(
      state.copyWith(
        status: WeatherStatus.loading,
        latitude: event.latitude,
        longitude: event.longitude,
        clearError: true,
      ),
    );
    try {
      final weather = await _getCurrentWeather(
        latitude: event.latitude,
        longitude: event.longitude,
      );
      emit(
        state.copyWith(
          status: WeatherStatus.loaded,
          weather: weather,
          clearError: true,
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          status: WeatherStatus.failure,
          clearWeather: true,
          errorMessage: 'No se pudo obtener el clima',
        ),
      );
    }
  }
}
