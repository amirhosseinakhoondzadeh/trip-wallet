import '../../../core/date/dates.dart';
import '../../../core/money/money.dart';
import 'expense.dart';

/// The expenses of one calendar day.
class ExpenseDay {
  const ExpenseDay(this.date, this.expenses);

  final DateTime date;
  final List<Expense> expenses;
}

abstract final class ExpenseGroups {
  /// Groups expenses by calendar day, newest day first. Inside a day the
  /// order of [expenses] is kept.
  static List<ExpenseDay> byDay(List<Expense> expenses) {
    final days = <DateTime, List<Expense>>{};
    for (final expense in expenses) {
      days.putIfAbsent(Dates.dateOnly(expense.date), () => []).add(expense);
    }
    final keys = days.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final day in keys) ExpenseDay(day, days[day]!)];
  }

  /// What was spent in each currency, in the currency itself. Sorted by
  /// currency code.
  static List<Money> spentPerCurrency(List<Expense> expenses) {
    final sums = <String, Money>{};
    for (final expense in expenses) {
      final code = expense.currencyCode;
      sums[code] = (sums[code] ?? Money.zero(code)) + expense.amount;
    }
    final codes = sums.keys.toList()..sort();
    return [for (final code in codes) sums[code]!];
  }
}
