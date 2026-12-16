import '../entities/tracked_position.dart';

abstract interface class LocationTrackingRepository {
  Future<TrackedPosition> publishCurrentPosition();

  Future<TrackedPosition?> latestAndinistaPosition();

  Stream<TrackedPosition> watchAndinistaPosition();
}

class LocationPermissionDeniedException implements Exception {
  const LocationPermissionDeniedException(this.message);

  final String message;

  @override
  String toString() => message;
}

class TrackingLocationServiceDisabledException implements Exception {
  const TrackingLocationServiceDisabledException(this.message);

  final String message;

  @override
  String toString() => message;
}
