import '../entities/fall_event.dart';

abstract interface class FallAlertRepository {
  Future<void> reportFall();

  Future<void> confirmSafe();

  Stream<FallEvent> watchFallEvents();
}
