import '../entities/current_weather.dart';
import '../repositories/weather_repository.dart';

class GetCurrentWeather {
  const GetCurrentWeather(this._repository);

  final WeatherRepository _repository;

  Future<CurrentWeather> call({
    required double latitude,
    required double longitude,
  }) {
    return _repository.currentWeather(latitude: latitude, longitude: longitude);
  }
}
