import '../../domain/entities/current_weather.dart';

class CurrentWeatherModel extends CurrentWeather {
  const CurrentWeatherModel({
    required super.temperatureCelsius,
    required super.windSpeedKmh,
    required super.observedAt,
  });

  factory CurrentWeatherModel.fromMap(Map<String, dynamic> data) {
    final current = data['current'];
    if (current is! Map) {
      throw const FormatException('Open-Meteo no devolvió clima actual.');
    }

    final temperature = current['temperature_2m'];
    final windSpeed = current['wind_speed_10m'];
    final time = current['time'];
    if (temperature is! num ||
        windSpeed is! num ||
        time is! String ||
        DateTime.tryParse(time) == null) {
      throw const FormatException('Open-Meteo devolvió datos incompletos.');
    }

    return CurrentWeatherModel(
      temperatureCelsius: temperature.toDouble(),
      windSpeedKmh: windSpeed.toDouble(),
      observedAt: DateTime.parse(time),
    );
  }
}
