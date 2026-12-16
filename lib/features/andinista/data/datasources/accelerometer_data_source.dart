import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:sensors_plus/sensors_plus.dart';

import '../../domain/entities/acceleration_reading.dart';
import '../../domain/entities/sensor_mode.dart';

class AccelerometerDataSource {
  AccelerometerDataSource();

  static const int _windowSize = 10;
  static const double _impactThreshold = 34;
  static const double _freeFallImpactThreshold = 28;
  static const double _freeFallThreshold = 6;
  static const int _freeFallWindowMs = 700;
  static const double _stillnessMin = 8.2;
  static const double _stillnessMax = 11.2;

  final StreamController<AccelerationReading> _controller =
      StreamController<AccelerationReading>.broadcast();
  final Queue<double> _magnitudes = Queue<double>();
  StreamSubscription<AccelerometerEvent>? _realSubscription;
  Timer? _simulatorTimer;
  Timer? _fallTimer;
  SensorMode _mode = SensorMode.real;
  double _simulatorMagnitude = 9.81;
  DateTime? _lastFreeFallAt;
  DateTime? _impactAt;
  List<double>? _impactDirection;
  bool _fallInProgress = false;
  bool _disposed = false;

  Stream<AccelerationReading> get readings => _controller.stream;

  Future<void> start(SensorMode mode) async {
    await setMode(mode);
  }

  Future<void> setMode(SensorMode mode) async {
    if (_disposed) {
      return;
    }
    if (!_controller.isClosed && _mode == mode && _isSourceActive) {
      return;
    }

    _mode = mode;
    _resetDetection();
    await _realSubscription?.cancel();
    _realSubscription = null;
    if (_disposed) {
      return;
    }
    _simulatorTimer?.cancel();
    _fallTimer?.cancel();

    if (mode == SensorMode.real) {
      _realSubscription =
          accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval)
              .listen(
                (event) => _processVector(event.x, event.y, event.z),
                onError: _controller.addError,
              );
      return;
    }

    _emitSimulator();
    _simulatorTimer = Timer.periodic(
      const Duration(milliseconds: 100),
      (_) => _emitSimulator(),
    );
  }

  void setSimulatorAcceleration(double magnitude) {
    if (_mode != SensorMode.simulator) {
      return;
    }
    _simulatorMagnitude = magnitude;
    _emitSimulator();
  }

  Future<void> simulateFall() async {
    if (_disposed) {
      return;
    }
    await setMode(SensorMode.simulator);
    if (_disposed) {
      return;
    }
    _fallInProgress = true;
    _fallTimer?.cancel();
    _simulatorTimer?.cancel();
    _processMagnitude(36);

    var samples = 0;
    _simulatorTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      samples++;
      _processMagnitude(9.81);
      if (samples >= 42) {
        timer.cancel();
        _fallInProgress = false;
        _controller.add(
          const AccelerationReading(
            magnitude: 9.81,
            mode: SensorMode.simulator,
            fallDetected: true,
          ),
        );
        _startContinuousSimulator();
      }
    });
  }

  bool get _isSourceActive =>
      _realSubscription != null || _simulatorTimer != null;

  void _startContinuousSimulator() {
    if (_disposed || _mode != SensorMode.simulator || _controller.isClosed) {
      return;
    }
    _simulatorTimer = Timer.periodic(
      const Duration(milliseconds: 100),
      (_) => _emitSimulator(),
    );
  }

  void _emitSimulator() {
    _processMagnitude(_fallInProgress ? 9.81 : _simulatorMagnitude);
  }

  void _processVector(double x, double y, double z) {
    final magnitude = sqrt(x * x + y * y + z * z);
    _processMagnitude(magnitude, direction: [x, y, z]);
  }

  void _processMagnitude(
    double magnitude, {
    List<double>? direction,
    DateTime? sampledAt,
  }) {
    if (_controller.isClosed) {
      return;
    }

    final now = sampledAt ?? DateTime.now();
    _magnitudes.addLast(magnitude);
    if (_magnitudes.length > _windowSize) {
      _magnitudes.removeFirst();
    }
    final smoothed =
        _magnitudes.reduce((value, element) => value + element) /
        _magnitudes.length;

    if (smoothed < _freeFallThreshold) {
      _lastFreeFallAt = now;
    }

    final hasRecentFreeFall =
        _lastFreeFallAt != null &&
        now.difference(_lastFreeFallAt!).inMilliseconds <= _freeFallWindowMs;
    final impactDetected =
        smoothed > _impactThreshold ||
        (hasRecentFreeFall && smoothed > _freeFallImpactThreshold);

    if (impactDetected && _impactAt == null) {
      _impactAt = now;
      _impactDirection = direction == null ? null : _normalized(direction);
    }

    var fallDetected = false;
    if (_impactAt != null &&
        smoothed >= _stillnessMin &&
        smoothed <= _stillnessMax) {
      final orientationChanged = direction != null && _impactDirection != null
          ? _angleDegrees(_impactDirection!, _normalized(direction)) >= 55
          : false;
      final stillnessRequired = orientationChanged ? 1200 : 2000;
      fallDetected =
          now.difference(_impactAt!).inMilliseconds >= stillnessRequired;
    }

    _controller.add(
      AccelerationReading(
        magnitude: smoothed,
        mode: _mode,
        fallDetected: fallDetected,
      ),
    );

    if (fallDetected) {
      _impactAt = null;
      _impactDirection = null;
      _lastFreeFallAt = null;
    }
  }

  List<double> _normalized(List<double> vector) {
    final length = sqrt(
      vector[0] * vector[0] + vector[1] * vector[1] + vector[2] * vector[2],
    );
    if (length == 0) {
      return const [0, 0, 0];
    }
    return [vector[0] / length, vector[1] / length, vector[2] / length];
  }

  double _angleDegrees(List<double> first, List<double> second) {
    final dot =
        (first[0] * second[0]) +
        (first[1] * second[1]) +
        (first[2] * second[2]);
    final clamped = dot.clamp(-1.0, 1.0);
    return acos(clamped) * 180 / pi;
  }

  void _resetDetection() {
    _magnitudes.clear();
    _lastFreeFallAt = null;
    _impactAt = null;
    _impactDirection = null;
    _fallInProgress = false;
  }

  Future<void> dispose() async {
    _disposed = true;
    _simulatorTimer?.cancel();
    _fallTimer?.cancel();
    _simulatorTimer = null;
    _fallTimer = null;
    await _realSubscription?.cancel();
    await _controller.close();
  }
}
