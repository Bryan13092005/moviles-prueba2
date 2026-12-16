import '../entities/acceleration_reading.dart';
import '../entities/sensor_mode.dart';

abstract interface class AccelerometerRepository {
  Stream<AccelerationReading> get readings;

  Future<void> start(SensorMode mode);

  Future<void> setMode(SensorMode mode);

  void setSimulatorAcceleration(double magnitude);

  Future<void> simulateFall();

  Future<void> dispose();
}
