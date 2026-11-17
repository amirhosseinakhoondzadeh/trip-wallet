import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/core/money/money.dart';
import 'package:trip_wallet/core/storage/key_value_store.dart';
import 'package:trip_wallet/features/expenses/data/expenses_repository_impl.dart';
import 'package:trip_wallet/features/expenses/domain/expense.dart';
import 'package:trip_wallet/features/expenses/domain/expense_category.dart';

import '../../helpers/test_app.dart';

void main() {
  late InMemoryKeyValueStore store;
  late ExpensesRepositoryImpl repository;

  setUp(() async {
    store = InMemoryKeyValueStore();
    await sampleDataFor(store).restore();
    repository = ExpensesRepositoryImpl(store);
  });

  test('returns only the expenses of one trip, newest day first', () async {
    final expenses = await repository.getExpenses('trip-lisbon');
    expect(expenses, hasLength(9));
    expect(expenses.every((e) => e.tripId == 'trip-lisbon'), isTrue);
    expect(expenses.first.date, DateTime(2026, 9, 21));
    expect(expenses.last.date, DateTime(2026, 9, 18));
  });

  test('keeps the entry order inside one day', () async {
    final expenses = await repository.getExpenses('trip-lisbon');
    final firstDay = expenses.where((e) => e.date == DateTime(2026, 9, 18));
    expect(firstDay.map((e) => e.id), ['lisbon-01', 'lisbon-02', 'lisbon-03']);
  });

  test('saves a new expense and edits it', () async {
    final expense = Expense(
      id: 'new',
      tripId: 'trip-bangkok',
      title: 'Hotel deposit',
      amount: const Money(450000, 'THB'),
      date: DateTime(2027, 1, 14),
      category: ExpenseCategory.lodging,
    );
    await repository.saveExpense(expense);
    await repository.saveExpense(expense.copyWith(title: 'Hotel, 3 nights'));

    final stored = await repository.getExpenses('trip-bangkok');
    expect(stored, hasLength(1));
    expect(stored.single.title, 'Hotel, 3 nights');
    expect(stored.single.amount, const Money(450000, 'THB'));
  });

  test('deletes one expense', () async {
    await repository.deleteExpense('lisbon-04');
    final expenses = await repository.getExpenses('trip-lisbon');
    expect(expenses.map((e) => e.id), isNot(contains('lisbon-04')));
    expect(expenses, hasLength(8));
  });
}
