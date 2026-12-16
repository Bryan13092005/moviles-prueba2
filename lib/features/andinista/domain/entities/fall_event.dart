import 'package:equatable/equatable.dart';

class FallEvent extends Equatable {
  const FallEvent({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.detectedAt,
  });

  final String id;
  final double latitude;
  final double longitude;
  final DateTime detectedAt;

  @override
  List<Object> get props => [id, latitude, longitude, detectedAt];
}
