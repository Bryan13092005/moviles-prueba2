import '../../domain/entities/fall_event.dart';
import '../../domain/repositories/fall_alert_repository.dart';
import '../datasources/fall_remote_data_source.dart';
import '../datasources/location_data_source.dart';

class FallAlertRepositoryImpl implements FallAlertRepository {
  const FallAlertRepositoryImpl(
    this._locationDataSource,
    this._remoteDataSource,
  );

  final LocationDataSource _locationDataSource;
  final FallRemoteDataSource _remoteDataSource;

  @override
  Future<void> reportFall() async {
    final position = await _locationDataSource.currentPosition();
    await _remoteDataSource.insertFallEvent(
      latitude: position.latitude,
      longitude: position.longitude,
    );
    await _remoteDataSource.insertSystemMessage(
      'ALERTA DE CAÍDA: AND-01 no respondió tras 20 segundos.',
    );
  }

  @override
  Future<void> confirmSafe() => _remoteDataSource.insertSystemMessage(
    'ESTOY BIEN: El andinista AND-01 confirmó que no necesita asistencia.',
  );

  @override
  Stream<FallEvent> watchFallEvents() => _remoteDataSource.watchFallEvents();
}
