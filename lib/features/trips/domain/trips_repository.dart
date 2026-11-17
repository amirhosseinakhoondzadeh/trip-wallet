import 'trip.dart';
import 'trip_summary.dart';

abstract interface class TripsRepository {
  /// Every trip, newest start date first.
  Future<List<TripSummary>> getTripSummaries();

  Future<Trip?> getTrip(String id);

  /// Inserts the trip, or replaces the trip with the same id.
  Future<void> saveTrip(Trip trip);

  /// Removes the trip and all of its expenses.
  Future<void> deleteTrip(String id);
}
