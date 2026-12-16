import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rescate_andinista/features/tracking/domain/entities/tracked_position.dart';
import 'package:rescate_andinista/features/weather/data/datasources/weather_remote_data_source.dart';
import 'package:rescate_andinista/features/weather/domain/entities/current_weather.dart';
import 'package:rescate_andinista/features/weather/domain/repositories/weather_repository.dart';
import 'package:rescate_andinista/features/weather/domain/usecases/get_current_weather.dart';
import 'package:rescate_andinista/features/weather/presentation/bloc/weather_bloc.dart';
import 'package:rescate_andinista/features/weather/presentation/widgets/weather_card.dart';

class FakeWeatherRepository implements WeatherRepository {
  Object? error;
  int requestCount = 0;
  double? latitude;
  double? longitude;

  @override
  Future<CurrentWeather> currentWeather({
    required double latitude,
    required double longitude,
  }) async {
    requestCount++;
    this.latitude = latitude;
    this.longitude = longitude;
    final requestError = error;
    if (requestError != null) {
      throw requestError;
    }
    return CurrentWeather(
      temperatureCelsius: -2.5,
      windSpeedKmh: 18.2,
      observedAt: DateTime.utc(2026, 1, 1, 12),
    );
  }
}

void main() {
  group('WeatherRemoteDataSource', () {
    test('requests Open-Meteo fields for the tracked coordinates', () async {
      late RequestOptions captured;
      final dio = Dio(BaseOptions(baseUrl: 'https://api.open-meteo.com/v1/'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            captured = options;
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'current': {
                    'time': '2026-01-01T12:00',
                    'temperature_2m': -3.5,
                    'wind_speed_10m': 21.2,
                  },
                },
              ),
            );
          },
        ),
      );

      final weather = await WeatherRemoteDataSource(dio)
          .currentWeather(latitude: -0.6772, longitude: -78.4366);

      expect(captured.path, 'forecast');
      expect(captured.queryParameters['latitude'], -0.6772);
      expect(captured.queryParameters['longitude'], -78.4366);
      expect(
        captured.queryParameters['current'],
        'temperature_2m,wind_speed_10m',
      );
      expect(weather.temperatureCelsius, -3.5);
      expect(weather.windSpeedKmh, 21.2);
    });

    test(
      'propagates network failures without converting them to data',
      () async {
        final dio = Dio(BaseOptions(baseUrl: 'https://api.open-meteo.com/v1/'));
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              handler.reject(
                DioException.connectionTimeout(
                  timeout: const Duration(seconds: 10),
                  requestOptions: options,
                ),
              );
            },
          ),
        );

        await expectLater(
          WeatherRemoteDataSource(dio)
              .currentWeather(latitude: -0.6772, longitude: -78.4366),
          throwsA(isA<DioException>()),
        );
      },
    );
  });

  test(
    'WeatherBloc uses the coordinates and exposes a recoverable error',
    () async {
      final repository = FakeWeatherRepository()
        ..error = DioException(
          requestOptions: RequestOptions(path: 'forecast'),
          type: DioExceptionType.connectionError,
        );
      final bloc = WeatherBloc(GetCurrentWeather(repository));
      addTearDown(bloc.close);

      final failed = bloc.stream.firstWhere(
        (state) => state.status == WeatherStatus.failure,
      );
      bloc.add(const WeatherRequested(latitude: -1.4693, longitude: -78.8169));
      await failed;

      expect(repository.latitude, -1.4693);
      expect(repository.longitude, -78.8169);
      expect(bloc.state.errorMessage, 'No se pudo obtener el clima');

      repository.error = null;
      final loaded = bloc.stream.firstWhere(
        (state) => state.status == WeatherStatus.loaded,
      );
      bloc.add(const WeatherRequested(latitude: -1.4693, longitude: -78.8169));
      await loaded;

      expect(repository.requestCount, 2);
      expect(bloc.state.weather?.temperatureCelsius, -2.5);
      expect(bloc.state.errorMessage, isNull);
    },
  );

  testWidgets('weather card retries a failed request without closing the app', (
    tester,
  ) async {
    final repository = FakeWeatherRepository()..error = Exception('offline');
    final bloc = WeatherBloc(GetCurrentWeather(repository));
    addTearDown(bloc.close);
    final position = TrackedPosition(
      latitude: -0.6772,
      longitude: -78.4366,
      recordedAt: DateTime(2026),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider.value(
            value: bloc,
            child: WeatherCard(position: position),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('update-weather-button')));
    await tester.pumpAndSettle();

    expect(find.text('No se pudo obtener el clima'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);

    repository.error = null;
    await tester.tap(find.byKey(const Key('retry-weather-button')));
    await tester.pumpAndSettle();

    expect(find.text('-2.5 °C'), findsOneWidget);
    expect(find.text('18.2 km/h'), findsOneWidget);
    expect(find.text('Actualizar'), findsOneWidget);
    expect(repository.requestCount, 2);
  });
}
