import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:trip_wallet/core/storage/key_value_store.dart';
import 'package:trip_wallet/features/trips/data/trips_repository_impl.dart';
import 'package:trip_wallet/features/trips/domain/trip.dart';
import 'package:trip_wallet/features/trips/domain/trips_repository.dart';
import 'package:trip_wallet/features/trips/presentation/bloc/trips_bloc.dart';

import '../../helpers/test_app.dart';

class MockTripsRepository extends Mock implements TripsRepository {}

void main() {
  final trip = Trip(
    id: 'oslo',
    name: 'Oslo',
    destination: 'Norway',
    startDate: DateTime(2027, 2, 1),
    endDate: DateTime(2027, 2, 4),
    homeCurrency: 'EUR',
  );

  setUpAll(() => registerFallbackValue(trip));

  blocTest<TripsBloc, TripsState>(
    'loads the stored trips',
    build: () {
      final store = InMemoryKeyValueStore();
      return TripsBloc(repository: TripsRepositoryImpl(store));
    },
    act: (bloc) => bloc.add(const TripsLoadRequested()),
    expect: () => [
      const TripsState(status: TripsStatus.loading),
      const TripsState(status: TripsStatus.success),
    ],
  );

  late InMemoryKeyValueStore seeded;
  blocTest<TripsBloc, TripsState>(
    'adds a saved trip to the list',
    setUp: () async {
      seeded = InMemoryKeyValueStore();
      await sampleDataFor(seeded).restore();
    },
    build: () => TripsBloc(repository: TripsRepositoryImpl(seeded)),
    act: (bloc) => bloc.add(TripSaved(trip)),
    verify: (bloc) {
      expect(bloc.state.status, TripsStatus.success);
      expect(bloc.state.summaries, hasLength(5));
      expect(bloc.state.tripById('oslo'), trip);
    },
  );

  blocTest<TripsBloc, TripsState>(
    'removes a deleted trip',
    setUp: () async {
      seeded = InMemoryKeyValueStore();
      await sampleDataFor(seeded).restore();
    },
    build: () => TripsBloc(repository: TripsRepositoryImpl(seeded)),
    act: (bloc) => bloc.add(const TripDeleted('trip-lisbon')),
    verify: (bloc) {
      expect(bloc.state.tripById('trip-lisbon'), isNull);
      expect(bloc.state.summaries, hasLength(3));
    },
  );

  group('when storage fails', () {
    late MockTripsRepository repository;

    setUp(() {
      repository = MockTripsRepository();
    });

    blocTest<TripsBloc, TripsState>(
      'reports a failure to read',
      build: () {
        when(() => repository.getTripSummaries()).thenThrow(Exception('disk'));
        return TripsBloc(repository: repository);
      },
      act: (bloc) => bloc.add(const TripsLoadRequested()),
      expect: () => [
        const TripsState(status: TripsStatus.loading),
        const TripsState(
          status: TripsStatus.failure,
          errorMessage: 'Your trips could not be read from this device.',
        ),
      ],
    );

    blocTest<TripsBloc, TripsState>(
      'reports a failure to save',
      build: () {
        when(() => repository.saveTrip(any())).thenThrow(Exception('disk'));
        return TripsBloc(repository: repository);
      },
      act: (bloc) => bloc.add(TripSaved(trip)),
      expect: () => [
        const TripsState(
          status: TripsStatus.failure,
          errorMessage: 'The trip could not be saved.',
        ),
      ],
    );
  });
}
