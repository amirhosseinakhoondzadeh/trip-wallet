part of 'trips_bloc.dart';

enum TripsStatus { initial, loading, success, failure }

final class TripsState extends Equatable {
  const TripsState({
    this.status = TripsStatus.initial,
    this.summaries = const [],
    this.errorMessage,
  });

  final TripsStatus status;
  final List<TripSummary> summaries;
  final String? errorMessage;

  Trip? tripById(String id) {
    for (final summary in summaries) {
      if (summary.trip.id == id) return summary.trip;
    }
    return null;
  }

  TripsState copyWith({
    TripsStatus? status,
    List<TripSummary>? summaries,
    String? errorMessage,
  }) {
    return TripsState(
      status: status ?? this.status,
      summaries: summaries ?? this.summaries,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, summaries, errorMessage];
}
