import 'package:equatable/equatable.dart';

import 'trip.dart';

/// A trip with the counts the trip list shows.
class TripSummary extends Equatable {
  const TripSummary({
    required this.trip,
    required this.expenseCount,
    required this.currencies,
  });

  final Trip trip;
  final int expenseCount;

  /// Currency codes used by the trip's expenses, sorted.
  final List<String> currencies;

  @override
  List<Object?> get props => [trip, expenseCount, currencies];
}
