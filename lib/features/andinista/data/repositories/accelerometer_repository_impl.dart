import '../../domain/entities/acceleration_reading.dart';
import '../../domain/entities/sensor_mode.dart';
import '../../domain/repositories/accelerometer_repository.dart';
import '../datasources/accelerometer_data_source.dart';

class AccelerometerRepositoryImpl implements AccelerometerRepository {
  AccelerometerRepositoryImpl(this._dataSource);

  final AccelerometerDataSource _dataSource;

  @override
  Stream<AccelerationReading> get readings => _dataSource.readings;

  @override
  Future<void> start(SensorMode mode) => _dataSource.start(mode);

  @override
  Future<void> setMode(SensorMode mode) => _dataSource.setMode(mode);

  @override
  void setSimulatorAcceleration(double magnitude) =>
      _dataSource.setSimulatorAcceleration(magnitude);

  @override
  Future<void> simulateFall() => _dataSource.simulateFall();

  @override
  Future<void> dispose() => _dataSource.dispose();
}
