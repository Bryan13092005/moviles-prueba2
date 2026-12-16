import '../../../andinista/data/datasources/location_data_source.dart';
import '../../domain/entities/tracked_position.dart';
import '../../domain/repositories/location_tracking_repository.dart';
import '../datasources/location_remote_data_source.dart';
import '../models/tracked_position_model.dart';

class LocationTrackingRepositoryImpl implements LocationTrackingRepository {
  const LocationTrackingRepositoryImpl(
    this._locationDataSource,
    this._remoteDataSource,
  );

  final LocationDataSource _locationDataSource;
  final LocationRemoteDataSource _remoteDataSource;

  @override
  Future<TrackedPosition> publishCurrentPosition() async {
    final current = await _locationDataSource.currentPosition();
    final position = TrackedPositionModel(
      latitude: current.latitude,
      longitude: current.longitude,
      altitudeMeters: current.altitudeMeters,
      accuracyMeters: current.accuracyMeters,
      recordedAt: DateTime.now(),
    );
    await _remoteDataSource.upsertPosition(position);
    return position;
  }

  @override
  Future<TrackedPosition?> latestAndinistaPosition() {
    return _remoteDataSource.latestAndinistaPosition();
  }

  @override
  Stream<TrackedPosition> watchAndinistaPosition() {
    return _remoteDataSource.watchAndinistaPosition();
  }
}
