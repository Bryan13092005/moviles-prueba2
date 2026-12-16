import 'package:geolocator/geolocator.dart';

import '../../../tracking/domain/repositories/location_tracking_repository.dart';

class EmergencyPosition {
  const EmergencyPosition({
    required this.latitude,
    required this.longitude,
    this.altitudeMeters,
    this.accuracyMeters,
  });

  final double latitude;
  final double longitude;
  final double? altitudeMeters;
  final double? accuracyMeters;
}

class LocationDataSource {
  const LocationDataSource();

  Future<EmergencyPosition> currentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const TrackingLocationServiceDisabledException(
        'Activa la ubicación para compartir tu posición durante la expedición.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationPermissionDeniedException(
        'En alta montaña, tu ubicación permite que el equipo de rescate te encuentre. Activa el permiso para continuar el seguimiento.',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationPermissionDeniedException(
        'La ubicación fue denegada permanentemente. En alta montaña es necesaria para que el equipo de rescate pueda encontrarte; habilítala desde los ajustes del dispositivo.',
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10),
      ),
    );
    return EmergencyPosition(
      latitude: position.latitude,
      longitude: position.longitude,
      altitudeMeters: position.altitude,
      accuracyMeters: position.accuracy,
    );
  }
}
