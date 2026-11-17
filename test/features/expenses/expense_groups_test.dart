import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/core/money/money.dart';
import 'package:trip_wallet/features/expenses/domain/expense.dart';
import 'package:trip_wallet/features/expenses/domain/expense_category.dart';
import 'package:trip_wallet/features/expenses/domain/expense_groups.dart';

Expense _expense(String id, DateTime date, Money amount) => Expense(
  id: id,
  tripId: 't',
  title: id,
  amount: amount,
  date: date,
  category: ExpenseCategory.other,
);

void main() {
  final expenses = [
    _expense('a', DateTime(2026, 10, 5), const Money(1900, 'USD')),
    _expense('b', DateTime(2026, 10, 5), const Money(2800, 'JPY')),
    _expense('c', DateTime(2026, 10, 3), const Money(3070, 'JPY')),
    _expense('d', DateTime(2026, 10, 4), const Money(1350, 'JPY')),
  ];

  test('groups by day, newest day first, keeping the order inside a day', () {
    final days = ExpenseGroups.byDay(expenses);
    expect(days.map((d) => d.date), [
      DateTime(2026, 10, 5),
      DateTime(2026, 10, 4),
      DateTime(2026, 10, 3),
    ]);
    expect(days.first.expenses.map((e) => e.id), ['a', 'b']);
  });

  test('adds up what was spent in each currency, in that currency', () {
    expect(ExpenseGroups.spentPerCurrency(expenses), [
      const Money(7220, 'JPY'),
      const Money(1900, 'USD'),
    ]);
  });

  test('has nothing to show for no expenses', () {
    expect(ExpenseGroups.byDay(const []), isEmpty);
    expect(ExpenseGroups.spentPerCurrency(const []), isEmpty);
  });
}
