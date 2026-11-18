import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/money/money.dart';
import '../../../expenses/domain/expense.dart';
import '../../domain/trip_cost_calculator.dart';

enum TripCostStatus { idle, loading, success, failure }

final class TripCostState extends Equatable {
  const TripCostState({this.status = TripCostStatus.idle, this.total});

  final TripCostStatus status;

  /// Only set when [status] is success. There is never a figure for a trip
  /// where even one expense could not be converted.
  final Money? total;

  @override
  List<Object?> get props => [status, total];
}

/// The total spent on one trip, in its home currency.
class TripCostCubit extends Cubit<TripCostState> {
  TripCostCubit(this._calculator) : super(const TripCostState());

  final TripCostCalculator _calculator;

  List<Expense>? _expenses;
  String? _homeCurrency;

  /// Bumped for every load so an answer that arrives after newer input is
  /// dropped.
  int _generation = 0;

  /// Sets what to add up and loads the figure. Does nothing when the input
  /// is the same as before and the figure is loaded or being loaded.
  void update({required List<Expense> expenses, required String home}) {
    final same =
        home == _homeCurrency && _sameExpenses(expenses, _expenses ?? const []);
    _expenses = List.unmodifiable(expenses);
    _homeCurrency = home;
    final settled =
        state.status == TripCostStatus.success ||
        state.status == TripCostStatus.loading;
    if (same && settled) return;
    _load();
  }

  /// Loads the figure again after a failure, for a tap or for the user
  /// coming back to the app. A figure that is on screen or on its way is
  /// left alone.
  void retry() {
    if (state.status != TripCostStatus.failure) return;
    _load();
  }

  Future<void> _load() async {
    final expenses = _expenses;
    final home = _homeCurrency;
    if (expenses == null || home == null) return;
    final generation = ++_generation;
    emit(const TripCostState(status: TripCostStatus.loading));
    TripCostState result;
    try {
      final cost = await _calculator.total(expenses, home);
      result = TripCostState(status: TripCostStatus.success, total: cost.total);
    } on Object {
      result = const TripCostState(status: TripCostStatus.failure);
    }
    if (isClosed || generation != _generation) return;
    emit(result);
  }

  static bool _sameExpenses(List<Expense> a, List<Expense> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
