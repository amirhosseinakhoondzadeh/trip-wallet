import 'package:equatable/equatable.dart';

import '../../../core/money/money.dart';
import '../../expenses/domain/expense.dart';

/// One expense converted to the home currency, not rounded.
class ConvertedExpense extends Equatable {
  const ConvertedExpense({
    required this.expense,
    required this.homeMinorUnits,
    required this.rate,
    required this.rateDate,
  });

  final Expense expense;

  /// The value in minor units of the home currency, with decimals.
  final double homeMinorUnits;

  /// The rate used, 1 when the expense is already in the home currency.
  final double rate;

  /// The date the API reported for [rate]; null when no rate was needed.
  final DateTime? rateDate;

  @override
  List<Object?> get props => [expense, homeMinorUnits, rate, rateDate];
}

/// What a trip cost, in the home currency.
class TripCost extends Equatable {
  const TripCost({required this.total, required this.expenses});

  /// The sum of every converted expense, rounded once.
  final Money total;
  final List<ConvertedExpense> expenses;

  @override
  List<Object?> get props => [total, expenses];
}

/// At least one expense could not be converted.
class MissingRateException implements Exception {
  const MissingRateException(this.from, this.to, this.date);

  final String from;
  final String to;
  final DateTime date;

  @override
  String toString() => 'No rate from $from to $to for $date';
}
