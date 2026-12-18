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
    final saved = sameRequest && state.latest != null
        ? null
        : _repository.saved(base: event.base, quotes: event.quotes);
    if (saved != null) {
      // Show the saved rates at once; the fetch below replaces them if the
      // rates service answers.
      emit(
        state.copyWith(
          status: RatesStatus.success,
          base: event.base,
          quotes: event.quotes,
          latest: saved,
          isSaved: true,
        ),
      );
      await _load(emit, quietFailure: true);
      return;
    }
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

  /// Fetches rates for the current request. With [quietFailure] a failure
  /// while saved rates are on screen raises no "could not refresh" message:
  /// the page already says the rates are saved ones.
  Future<void> _load(
    Emitter<RatesState> emit, {
    bool quietFailure = false,
  }) async {
    try {
      final latest = await _repository.latest(
        base: state.base,
        quotes: state.quotes,
      );
      emit(
        state.copyWith(
          status: RatesStatus.success,
          latest: latest,
          isSaved: false,
        ),
      );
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
            refreshFailed: !(quietFailure && state.isSaved),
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
