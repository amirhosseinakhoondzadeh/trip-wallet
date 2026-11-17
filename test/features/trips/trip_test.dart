import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/features/trips/domain/trip.dart';

void main() {
  final trip = Trip(
    id: 't',
    name: 'Tokyo',
    destination: 'Japan',
    startDate: DateTime(2026, 10, 3),
    endDate: DateTime(2026, 10, 12),
    homeCurrency: 'EUR',
  );

  test('counts its days with both ends included', () {
    expect(trip.lengthInDays, 10);
  });

  test('includes its first and last day at any time of day', () {
    expect(trip.includes(DateTime(2026, 10, 3, 0, 1)), isTrue);
    expect(trip.includes(DateTime(2026, 10, 12, 23, 59)), isTrue);
    expect(trip.includes(DateTime(2026, 10, 2, 23, 59)), isFalse);
    expect(trip.includes(DateTime(2026, 10, 13)), isFalse);
  });

  test('knows whether it is upcoming, ongoing or past', () {
    expect(trip.phaseOn(DateTime(2026, 10, 1)), TripPhase.upcoming);
    expect(trip.phaseOn(DateTime(2026, 10, 12, 20)), TripPhase.ongoing);
    expect(trip.phaseOn(DateTime(2026, 11, 17)), TripPhase.past);
  });
}
