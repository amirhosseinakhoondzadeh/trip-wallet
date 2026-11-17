import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/core/storage/key_value_store.dart';
import 'package:trip_wallet/core/storage/storage_keys.dart';
import 'package:trip_wallet/features/trips/data/trips_repository_impl.dart';
import 'package:trip_wallet/features/trips/domain/trip.dart';

import '../../helpers/test_app.dart';

void main() {
  late InMemoryKeyValueStore store;
  late TripsRepositoryImpl repository;

  final porto = Trip(
    id: 'porto',
    name: 'Porto',
    destination: 'Portugal',
    startDate: DateTime(2027, 3, 5),
    endDate: DateTime(2027, 3, 8),
    homeCurrency: 'EUR',
  );

  setUp(() {
    store = InMemoryKeyValueStore();
    repository = TripsRepositoryImpl(store);
  });

  test('starts empty', () async {
    expect(await repository.getTripSummaries(), isEmpty);
  });

  test('saves a trip and reads it back as stored', () async {
    await repository.saveTrip(porto);
    expect(await repository.getTrip('porto'), porto);
    expect(
      store.getString(StorageKeys.trips),
      contains('"start_date":"2027-03-05"'),
    );
  });

  test('replaces a trip with the same id', () async {
    await repository.saveTrip(porto);
    await repository.saveTrip(porto.copyWith(name: 'Porto and Douro'));
    final summaries = await repository.getTripSummaries();
    expect(summaries, hasLength(1));
    expect(summaries.single.trip.name, 'Porto and Douro');
  });

  test('lists the example trips newest first with their counts', () async {
    await sampleDataFor(store).restore();
    final summaries = await repository.getTripSummaries();
    expect(summaries.map((s) => s.trip.id), [
      'trip-bangkok',
      'trip-tokyo-kyoto',
      'trip-lisbon',
      'trip-new-york',
    ]);
    final tokyo = summaries[1];
    expect(tokyo.expenseCount, 17);
    expect(tokyo.currencies, ['EUR', 'JPY', 'USD']);
    expect(summaries.first.expenseCount, 0);
  });

  test('deleting a trip deletes its expenses too', () async {
    await sampleDataFor(store).restore();
    await repository.deleteTrip('trip-lisbon');
    expect(await repository.getTrip('trip-lisbon'), isNull);
    expect(
      store.getString(StorageKeys.expenses),
      isNot(contains('trip-lisbon')),
    );
    expect(store.getString(StorageKeys.expenses), contains('trip-tokyo-kyoto'));
  });
}
