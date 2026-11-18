import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/money/money.dart';
import '../../../expenses/domain/expense.dart';
import '../../domain/trip_cost_calculator.dart';

enum TripCostStatus { loading, ready, unavailable }

final class TripCostState extends Equatable {
  const TripCostState.loading() : status = TripCostStatus.loading, total = null;

  const TripCostState.ready(Money this.total) : status = TripCostStatus.ready;

  /// Some rate is missing or could not be loaded: there is no figure.
  const TripCostState.unavailable()
    : status = TripCostStatus.unavailable,
      total = null;

  final TripCostStatus status;

  /// Only set when [status] is [TripCostStatus.ready].
  final Money? total;

  @override
  List<Object?> get props => [status, total];
}

/// The cost of one trip in its home currency.
class TripCostCubit extends Cubit<TripCostState> {
  TripCostCubit(this._calculator) : super(const TripCostState.loading());

  final TripCostCalculator _calculator;
  int _generation = 0;

  /// Works out the total again. A slower, older call never overwrites the
  /// result of a newer one.
  Future<void> load({
    required String homeCurrency,
    required List<Expense> expenses,
  }) async {
    final generation = ++_generation;
    emit(const TripCostState.loading());
    Money? total;
    try {
      total = await _calculator.total(
        homeCurrency: homeCurrency,
        expenses: expenses,
      );
    } on Object {
      total = null;
    }
    if (isClosed || generation != _generation) return;
    emit(
      total == null
          ? const TripCostState.unavailable()
          : TripCostState.ready(total),
    );
  }
}
