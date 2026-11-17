import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/trip.dart';
import '../../domain/trip_summary.dart';
import '../../domain/trips_repository.dart';

part 'trips_event.dart';
part 'trips_state.dart';

class TripsBloc extends Bloc<TripsEvent, TripsState> {
  TripsBloc({required this._repository}) : super(const TripsState()) {
    on<TripsLoadRequested>(_onLoadRequested);
    on<TripSaved>(_onSaved);
    on<TripDeleted>(_onDeleted);
  }

  final TripsRepository _repository;

  Future<void> _onLoadRequested(
    TripsLoadRequested event,
    Emitter<TripsState> emit,
  ) async {
    // Keep showing the current list while reloading in the background.
    if (state.status != TripsStatus.success) {
      emit(state.copyWith(status: TripsStatus.loading));
    }
    await _reload(emit);
  }

  Future<void> _onSaved(TripSaved event, Emitter<TripsState> emit) async {
    try {
      await _repository.saveTrip(event.trip);
    } on Object {
      emit(
        state.copyWith(
          status: TripsStatus.failure,
          errorMessage: 'The trip could not be saved.',
        ),
      );
      return;
    }
    await _reload(emit);
  }

  Future<void> _onDeleted(TripDeleted event, Emitter<TripsState> emit) async {
    try {
      await _repository.deleteTrip(event.tripId);
    } on Object {
      emit(
        state.copyWith(
          status: TripsStatus.failure,
          errorMessage: 'The trip could not be deleted.',
        ),
      );
      return;
    }
    await _reload(emit);
  }

  Future<void> _reload(Emitter<TripsState> emit) async {
    try {
      final summaries = await _repository.getTripSummaries();
      emit(TripsState(status: TripsStatus.success, summaries: summaries));
    } on Object {
      emit(
        state.copyWith(
          status: TripsStatus.failure,
          errorMessage: 'Your trips could not be read from this device.',
        ),
      );
    }
  }
}
