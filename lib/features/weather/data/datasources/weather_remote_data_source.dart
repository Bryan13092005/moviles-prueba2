import 'package:dio/dio.dart';

import '../models/current_weather_model.dart';

class WeatherRemoteDataSource {
  const WeatherRemoteDataSource(this._dio);

  final Dio _dio;

  Future<CurrentWeatherModel> currentWeather({
    required double latitude,
    required double longitude,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      'forecast',
      queryParameters: {
        'latitude': latitude,
        'longitude': longitude,
        'current': 'temperature_2m,wind_speed_10m',
        'temperature_unit': 'celsius',
        'wind_speed_unit': 'kmh',
      },
    );

    final data = response.data;
    if (data == null) {
      throw const FormatException('Open-Meteo devolvió una respuesta vacía.');
    }
    return CurrentWeatherModel.fromMap(data);
  }
}
