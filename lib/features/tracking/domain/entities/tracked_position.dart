import 'package:equatable/equatable.dart';

class TrackedPosition extends Equatable {
  const TrackedPosition({
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
    this.altitudeMeters,
    this.accuracyMeters,
  });

  final double latitude;
  final double longitude;
  final double? altitudeMeters;
  final double? accuracyMeters;
  final DateTime recordedAt;

  @override
  List<Object?> get props => [
    latitude,
    longitude,
    altitudeMeters,
    accuracyMeters,
    recordedAt,
  ];
}
