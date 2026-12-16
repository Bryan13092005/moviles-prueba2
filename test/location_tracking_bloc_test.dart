import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rescate_andinista/features/tracking/domain/entities/tracked_position.dart';
import 'package:rescate_andinista/features/tracking/domain/repositories/location_tracking_repository.dart';
import 'package:rescate_andinista/features/tracking/presentation/bloc/andinista_location_bloc.dart';
import 'package:rescate_andinista/features/tracking/presentation/bloc/rescatista_location_bloc.dart';

class FakeLocationTrackingRepository implements LocationTrackingRepository {
  FakeLocationTrackingRepository({this.publishError, this.latest});

  Object? publishError;
  final TrackedPosition? latest;
  int publishCount = 0;
  final StreamController<TrackedPosition> positions =
      StreamController<TrackedPosition>.broadcast();

  @override
  Future<TrackedPosition> publishCurrentPosition() async {
    publishCount++;
    final error = publishError;
    if (error != null) {
      throw error;
    }
    return TrackedPosition(
      latitude: -0.6772,
      longitude: -78.4366,
      recordedAt: DateTime.utc(2026, 1, 1, 0, 0, publishCount * 15),
    );
  }

  @override
  Future<TrackedPosition?> latestAndinistaPosition() async => latest;

  @override
  Stream<TrackedPosition> watchAndinistaPosition() => positions.stream;
}

void main() {
  testWidgets('Andinista publishes immediately and every 15 seconds', (
    tester,
  ) async {
    final repository = FakeLocationTrackingRepository();
    final bloc = AndinistaLocationBloc(repository);
    addTearDown(bloc.close);

    bloc.add(const AndinistaLocationStarted());
    await tester.pump();
    expect(repository.publishCount, 1);
    expect(bloc.state.status, AndinistaLocationStatus.tracking);

    await tester.pump(const Duration(seconds: 14));
    expect(repository.publishCount, 1);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(repository.publishCount, 2);
  });

  testWidgets('Salir stops all later GPS publications', (tester) async {
    final repository = FakeLocationTrackingRepository();
    final bloc = AndinistaLocationBloc(repository);
    addTearDown(bloc.close);

    bloc.add(const AndinistaLocationStarted());
    await tester.pump();
    expect(repository.publishCount, 1);

    bloc.add(const AndinistaLocationStopped());
    await tester.pump();
    await tester.pump(const Duration(seconds: 45));
    expect(repository.publishCount, 1);
    expect(bloc.state.status, AndinistaLocationStatus.stopped);
  });

  testWidgets('Denied location permission keeps the role active', (
    tester,
  ) async {
    final repository = FakeLocationTrackingRepository(
      publishError: const LocationPermissionDeniedException(
        'En alta montaña necesitas habilitar la ubicación.',
      ),
    );
    final bloc = AndinistaLocationBloc(repository);
    addTearDown(bloc.close);

    bloc.add(const AndinistaLocationStarted());
    await tester.pump();

    expect(bloc.state.status, AndinistaLocationStatus.denied);
    expect(bloc.state.errorMessage, contains('alta montaña'));
    await tester.pump(const Duration(seconds: 30));
    expect(repository.publishCount, 1);
  });

  testWidgets('Rescatista receives a Realtime location without restart', (
    tester,
  ) async {
    final repository = FakeLocationTrackingRepository(
      latest: TrackedPosition(
        latitude: -0.6772,
        longitude: -78.4366,
        recordedAt: DateTime.utc(2026, 1, 1),
      ),
    );
    final bloc = RescatistaLocationBloc(repository);
    addTearDown(() async {
      await bloc.close();
      await repository.positions.close();
    });

    bloc.add(const RescatistaLocationStarted());
    await tester.pump();
    expect(bloc.state.position?.latitude, -0.6772);

    final moved = TrackedPosition(
      latitude: -0.6790,
      longitude: -78.4350,
      recordedAt: DateTime.utc(2026, 1, 1, 0, 0, 15),
    );
    repository.positions.add(moved);
    await tester.pump();

    expect(bloc.state.position, moved);
    expect(bloc.state.errorMessage, isNull);
  });
}
