import '../../domain/entities/current_weather.dart';
import '../../domain/repositories/weather_repository.dart';
import '../datasources/weather_remote_data_source.dart';

class WeatherRepositoryImpl implements WeatherRepository {
  const WeatherRepositoryImpl(this._remoteDataSource);

  final WeatherRemoteDataSource _remoteDataSource;

  @override
  Future<CurrentWeather> currentWeather({
    required double latitude,
    required double longitude,
  }) {
    return _remoteDataSource.currentWeather(
      latitude: latitude,
      longitude: longitude,
    );
  }
}
