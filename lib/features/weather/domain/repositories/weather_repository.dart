import '../entities/current_weather.dart';

abstract class WeatherRepository {
  Future<CurrentWeather> currentWeather({
    required double latitude,
    required double longitude,
  });
}
