part of 'trips_bloc.dart';

sealed class TripsEvent extends Equatable {
  const TripsEvent();

  @override
  List<Object?> get props => [];
}

/// Load the trip list, or load it again after something changed.
final class TripsLoadRequested extends TripsEvent {
  const TripsLoadRequested();
}

final class TripSaved extends TripsEvent {
  const TripSaved(this.trip);

  final Trip trip;

  @override
  List<Object?> get props => [trip];
}

final class TripDeleted extends TripsEvent {
  const TripDeleted(this.tripId);

  final String tripId;

  @override
  List<Object?> get props => [tripId];
}
