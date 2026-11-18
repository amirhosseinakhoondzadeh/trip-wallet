import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/money/money.dart';
import '../../../expenses/domain/expense.dart';
import '../../domain/trip_cost_calculator.dart';

enum TripCostStatus { loading, success, failure }

final class TripCostState extends Equatable {
  const TripCostState({this.status = TripCostStatus.loading, this.total});

  final TripCostStatus status;

  /// Set only when [status] is success.
  final Money? total;

  @override
  List<Object?> get props => [status, total];
}

/// The total spent on one trip, in the trip's home currency.
class TripCostCubit extends Cubit<TripCostState> {
  TripCostCubit(this._calculator) : super(const TripCostState());

  final TripCostCalculator _calculator;

  List<Expense>? _expenses;
  String? _homeCurrency;

  /// Bumped for every load, so an answer that arrives after a newer load
  /// started is dropped.
  int _generation = 0;

  /// Loads the figure for these inputs. Does nothing when they are the
  /// inputs of the current figure, whether it is loaded, loading or failed.
  void update({required List<Expense> expenses, required String home}) {
    if (_homeCurrency == home && _sameExpenses(_expenses, expenses)) return;
    _expenses = expenses;
    _homeCurrency = home;
    _load();
  }

  /// The "Try again" button: loads again unless a load is already running.
  void retry() {
    if (state.status == TripCostStatus.failure) _load();
  }

  /// The app came back to the foreground. A figure that failed to load is
  /// loaded again; a figure on screen, or one still loading, is left alone.
  void appResumed() => retry();

  Future<void> _load() async {
    final expenses = _expenses;
    final home = _homeCurrency;
    if (expenses == null || home == null) return;
    final generation = ++_generation;
    if (state.status != TripCostStatus.loading) {
      emit(const TripCostState());
    }
    final Money? total;
    if (expenses.isEmpty) {
      total = Money.zero(home);
    } else {
      total = await _calculator.total(expenses: expenses, homeCurrency: home);
    }
    if (isClosed || generation != _generation) return;
    emit(
      total == null
          ? const TripCostState(status: TripCostStatus.failure)
          : TripCostState(status: TripCostStatus.success, total: total),
    );
  }

  /// Only what the total depends on counts: the amounts and their currencies.
  static bool _sameExpenses(List<Expense>? a, List<Expense> b) {
    if (a == null || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id || a[i].amount != b[i].amount) return false;
    }
    return true;
  }
}
