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
import '../../features/rescatista/presentation/bloc/rescatista_alert_bloc.dart';
import '../../features/rescatista/presentation/pages/rescatista_page.dart';
import '../../features/tracking/data/datasources/location_remote_data_source.dart';
import '../../features/tracking/data/repositories/location_tracking_repository_impl.dart';
import '../../features/tracking/domain/repositories/location_tracking_repository.dart';
import '../../features/tracking/presentation/bloc/andinista_location_bloc.dart';
import '../../features/tracking/presentation/bloc/rescatista_location_bloc.dart';

final getIt = GetIt.instance;

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

void configureDependencies() {
  final client = _supabaseUrl.isEmpty || _supabaseAnonKey.isEmpty
      ? null
      : SupabaseClient(_supabaseUrl, _supabaseAnonKey);

  if (!getIt.isRegistered<AlertAudioDataSource>()) {
    getIt.registerLazySingleton<AlertAudioDataSource>(
      () => const MethodChannelAlertAudioDataSource(),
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
        FallRemoteDataSource(client),
      ),
    );
  }

  if (!getIt.isRegistered<LocationTrackingRepository>()) {
    getIt.registerLazySingleton<LocationTrackingRepository>(
      () => LocationTrackingRepositoryImpl(
        const LocationDataSource(),
        LocationRemoteDataSource(client),
      ),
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

  if (!getIt.isRegistered<AndinistaPage>()) {
    getIt.registerFactory<AndinistaPage>(() => const AndinistaPage());
  }
  if (!getIt.isRegistered<RescatistaPage>()) {
    getIt.registerFactory<RescatistaPage>(() => const RescatistaPage());
  }
}
