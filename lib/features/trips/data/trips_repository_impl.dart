import '../../../core/storage/json_list_store.dart';
import '../../../core/storage/key_value_store.dart';
import '../../../core/storage/storage_keys.dart';
import '../../expenses/data/expense_json.dart';
import '../domain/trip.dart';
import '../domain/trip_summary.dart';
import '../domain/trips_repository.dart';
import 'trip_json.dart';

class TripsRepositoryImpl implements TripsRepository {
  TripsRepositoryImpl(KeyValueStore store)
    : _trips = JsonListStore(store, StorageKeys.trips),
      _expenses = JsonListStore(store, StorageKeys.expenses);

  final JsonListStore _trips;
  final JsonListStore _expenses;

  List<Trip> _readTrips() => _trips.read().map(TripJson.fromJson).toList();

  @override
  Future<List<TripSummary>> getTripSummaries() async {
    final trips = _readTrips()
      ..sort((a, b) => b.startDate.compareTo(a.startDate));
    final expenses = _expenses.read().map(ExpenseJson.fromJson).toList();

    return [
      for (final trip in trips)
        () {
          final own = expenses.where((e) => e.tripId == trip.id).toList();
          final codes = own.map((e) => e.currencyCode).toSet().toList()..sort();
          return TripSummary(
            trip: trip,
            expenseCount: own.length,
            currencies: codes,
          );
        }(),
    ];
  }

  @override
  Future<Trip?> getTrip(String id) async {
    for (final trip in _readTrips()) {
      if (trip.id == id) return trip;
    }
    return null;
  }

  @override
  Future<void> saveTrip(Trip trip) async {
    final trips = _readTrips();
    final index = trips.indexWhere((existing) => existing.id == trip.id);
    if (index >= 0) {
      trips[index] = trip;
    } else {
      trips.add(trip);
    }
    await _trips.write(trips.map(TripJson.toJson).toList());
  }

  @override
  Future<void> deleteTrip(String id) async {
    final trips = _readTrips()..removeWhere((trip) => trip.id == id);
    await _trips.write(trips.map(TripJson.toJson).toList());
    final expenses = _expenses.read()
      ..removeWhere((json) => json['trip_id'] == id);
    await _expenses.write(expenses);
  }
}
