import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/andinista/data/datasources/accelerometer_data_source.dart';
import '../../features/andinista/data/datasources/alert_audio_data_source.dart';
import '../../features/andinista/data/datasources/fall_remote_data_source.dart';
import '../../features/andinista/data/datasources/location_data_source.dart';
import '../../features/andinista/data/repositories/accelerometer_repository_impl.dart';
import '../../features/andinista/data/repositories/fall_alert_repository_impl.dart';
import '../../features/andinista/domain/repositories/accelerometer_repository.dart';
import '../../features/andinista/domain/repositories/fall_alert_repository.dart';
import '../../features/andinista/presentation/bloc/fall_detection_bloc.dart';
import '../../features/andinista/presentation/pages/andinista_page.dart';
import '../../features/chat/data/datasources/chat_remote_data_source.dart';
import '../../features/chat/data/repositories/chat_repository_impl.dart';
import '../../features/chat/domain/entities/chat_message.dart';
import '../../features/chat/domain/repositories/chat_repository.dart';
import '../../features/chat/presentation/bloc/chat_bloc.dart';
import '../../features/rescatista/presentation/bloc/rescatista_alert_bloc.dart';
import '../../features/rescatista/presentation/pages/rescatista_page.dart';
import '../../features/tracking/data/datasources/location_remote_data_source.dart';
import '../../features/tracking/data/repositories/location_tracking_repository_impl.dart';
import '../../features/tracking/domain/repositories/location_tracking_repository.dart';
import '../../features/tracking/presentation/bloc/andinista_location_bloc.dart';
import '../../features/tracking/presentation/bloc/rescatista_location_bloc.dart';
import '../../features/weather/data/datasources/weather_remote_data_source.dart';
import '../../features/weather/data/repositories/weather_repository_impl.dart';
import '../../features/weather/domain/repositories/weather_repository.dart';
import '../../features/weather/domain/usecases/get_current_weather.dart';
import '../../features/weather/presentation/bloc/weather_bloc.dart';

final getIt = GetIt.instance;

void configureDependencies({required Map<String, String> environment}) {
  final supabaseUrl = _requiredEnvironmentValue(environment, 'SUPABASE_URL');
  final supabaseAnonKey = _requiredEnvironmentValue(
    environment,
    'SUPABASE_ANON_KEY',
  );

  if (!getIt.isRegistered<SupabaseClient>()) {
    getIt.registerLazySingleton<SupabaseClient>(
      () => SupabaseClient(
        supabaseUrl,
        supabaseAnonKey,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      ),
      dispose: (client) => client.dispose(),
    );
  }

  if (!getIt.isRegistered<Dio>()) {
    getIt.registerLazySingleton<Dio>(
      () => Dio(
        BaseOptions(
          baseUrl: 'https://api.open-meteo.com/v1/',
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          sendTimeout: const Duration(seconds: 10),
        ),
      ),
    );
  }

  if (!getIt.isRegistered<AlertAudioDataSource>()) {
    getIt.registerLazySingleton<AlertAudioDataSource>(
      () => MethodChannelAlertAudioDataSource(
        supabaseUrl: supabaseUrl,
        supabaseAnonKey: supabaseAnonKey,
      ),
    );
  }

  if (!getIt.isRegistered<AccelerometerRepository>()) {
    getIt.registerFactory<AccelerometerRepository>(
      () => AccelerometerRepositoryImpl(AccelerometerDataSource()),
    );
  }

  if (!getIt.isRegistered<FallAlertRepository>()) {
    getIt.registerLazySingleton<FallAlertRepository>(
      () => FallAlertRepositoryImpl(
        const LocationDataSource(),
        FallRemoteDataSource(getIt<SupabaseClient>()),
      ),
    );
  }

  if (!getIt.isRegistered<LocationTrackingRepository>()) {
    getIt.registerLazySingleton<LocationTrackingRepository>(
      () => LocationTrackingRepositoryImpl(
        const LocationDataSource(),
        LocationRemoteDataSource(getIt<SupabaseClient>()),
      ),
    );
  }

  if (!getIt.isRegistered<WeatherRepository>()) {
    getIt.registerLazySingleton<WeatherRepository>(
      () => WeatherRepositoryImpl(WeatherRemoteDataSource(getIt<Dio>())),
    );
  }

  if (!getIt.isRegistered<ChatRepository>()) {
    getIt.registerLazySingleton<ChatRepository>(
      () => ChatRepositoryImpl(ChatRemoteDataSource(getIt<SupabaseClient>())),
    );
  }

  if (!getIt.isRegistered<FallDetectionBloc>()) {
    getIt.registerFactory<FallDetectionBloc>(
      () => FallDetectionBloc(
        getIt<AccelerometerRepository>(),
        getIt<FallAlertRepository>(),
        getIt<AlertAudioDataSource>(),
      ),
    );
  }

  if (!getIt.isRegistered<RescatistaAlertBloc>()) {
    getIt.registerFactory<RescatistaAlertBloc>(
      () => RescatistaAlertBloc(
        getIt<FallAlertRepository>(),
        getIt<AlertAudioDataSource>(),
      ),
    );
  }

  if (!getIt.isRegistered<AndinistaLocationBloc>()) {
    getIt.registerFactory<AndinistaLocationBloc>(
      () => AndinistaLocationBloc(getIt<LocationTrackingRepository>()),
    );
  }

  if (!getIt.isRegistered<RescatistaLocationBloc>()) {
    getIt.registerFactory<RescatistaLocationBloc>(
      () => RescatistaLocationBloc(getIt<LocationTrackingRepository>()),
    );
  }

  if (!getIt.isRegistered<WeatherBloc>()) {
    getIt.registerFactory<WeatherBloc>(
      () => WeatherBloc(GetCurrentWeather(getIt<WeatherRepository>())),
    );
  }

  if (!getIt.isRegistered<ChatBloc>()) {
    getIt.registerFactoryParam<ChatBloc, ChatRole, void>(
      (role, _) => ChatBloc(getIt<ChatRepository>(), role),
    );
  }

  if (!getIt.isRegistered<AndinistaPage>()) {
    getIt.registerFactory<AndinistaPage>(() => const AndinistaPage());
  }
  if (!getIt.isRegistered<RescatistaPage>()) {
    getIt.registerFactory<RescatistaPage>(() => const RescatistaPage());
  }
}

String _requiredEnvironmentValue(Map<String, String> environment, String name) {
  final value = environment[name]?.trim();
  if (value == null || value.isEmpty) {
    throw StateError('Falta $name en el archivo .env.');
  }
  return value;
}
