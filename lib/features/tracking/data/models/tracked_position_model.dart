import '../../domain/entities/tracked_position.dart';

class TrackedPositionModel extends TrackedPosition {
  const TrackedPositionModel({
    required super.latitude,
    required super.longitude,
    required super.recordedAt,
    super.altitudeMeters,
    super.accuracyMeters,
  });

  factory TrackedPositionModel.fromMap(Map<String, dynamic> data) {
    return TrackedPositionModel(
      latitude: (data['latitude'] as num).toDouble(),
      longitude: (data['longitude'] as num).toDouble(),
      altitudeMeters: (data['altitude_m'] as num?)?.toDouble(),
      accuracyMeters: (data['accuracy_m'] as num?)?.toDouble(),
      recordedAt: DateTime.parse(data['recorded_at'] as String),
    );
  }

  Map<String, dynamic> toDatabaseMap() {
    return {
      'expedition_id': 'EXP-COTOPAXI-01',
      'participant_id': 'AND-01',
      'latitude': latitude,
      'longitude': longitude,
      'altitude_m': altitudeMeters,
      'accuracy_m': accuracyMeters,
      'recorded_at': recordedAt.toUtc().toIso8601String(),
    };
  }
}
