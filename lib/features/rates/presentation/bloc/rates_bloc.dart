import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/money/amount_parser.dart';
import '../../../../core/money/money.dart';
import '../../../../core/network/api_exception.dart';
import '../../domain/latest_rates.dart';
import '../../domain/rates_repository.dart';

part 'rates_event.dart';
part 'rates_state.dart';

class RatesBloc extends Bloc<RatesEvent, RatesState> {
  RatesBloc({required this._repository}) : super(const RatesState()) {
    on<RatesRequested>(_onRequested);
    on<RatesReloaded>(_onReloaded);
    on<ConverterAmountChanged>(_onAmountChanged);
  }

  final RatesRepository _repository;

  Future<void> _onRequested(
    RatesRequested event,
    Emitter<RatesState> emit,
  ) async {
    final sameRequest =
        event.base == state.base && _sameList(event.quotes, state.quotes);
    emit(
      state.copyWith(
        status: RatesStatus.loading,
        base: event.base,
        quotes: event.quotes,
        clearLatest: !sameRequest,
      ),
    );
    await _load(emit);
  }

  Future<void> _onReloaded(
    RatesReloaded event,
    Emitter<RatesState> emit,
  ) async {
    try {
      if (state.latest == null) {
        emit(state.copyWith(status: RatesStatus.loading));
      }
      await _load(emit);
    } finally {
      event.done?.complete();
    }
  }

  void _onAmountChanged(
    ConverterAmountChanged event,
    Emitter<RatesState> emit,
  ) {
    emit(state.copyWith(amountText: event.text));
  }

  Future<void> _load(Emitter<RatesState> emit) async {
    try {
      final latest = await _repository.latest(
        base: state.base,
        quotes: state.quotes,
      );
      emit(state.copyWith(status: RatesStatus.success, latest: latest));
    } on ApiException catch (error) {
      final message = switch (error) {
        NetworkException() =>
          'Could not reach the rates service. Check your connection.',
        ServerException() => 'The rates service had a problem.',
        FormatApiException() => error.message,
      };
      if (state.latest != null) {
        emit(
          state.copyWith(
            status: RatesStatus.success,
            refreshFailed: true,
            errorMessage: message,
          ),
        );
      } else {
        emit(
          state.copyWith(status: RatesStatus.failure, errorMessage: message),
        );
      }
    }
  }

  static bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
