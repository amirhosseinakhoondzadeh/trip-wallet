import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip_wallet/core/money/money.dart';
import 'package:trip_wallet/core/storage/key_value_store.dart';
import 'package:trip_wallet/features/expenses/data/expenses_repository_impl.dart';
import 'package:trip_wallet/features/expenses/domain/expense.dart';
import 'package:trip_wallet/features/expenses/domain/expense_category.dart';
import 'package:trip_wallet/features/expenses/presentation/bloc/expenses_bloc.dart';

import '../../helpers/test_app.dart';

void main() {
  late InMemoryKeyValueStore store;

  setUp(() async {
    store = InMemoryKeyValueStore();
    await sampleDataFor(store).restore();
  });

  ExpensesBloc build(String tripId) =>
      ExpensesBloc(tripId: tripId, repository: ExpensesRepositoryImpl(store));

  blocTest<ExpensesBloc, ExpensesState>(
    'loads the expenses of its trip',
    build: () => build('trip-new-york'),
    act: (bloc) => bloc.add(const ExpensesLoadRequested()),
    verify: (bloc) {
      expect(bloc.state.status, ExpensesStatus.success);
      expect(bloc.state.expenses, hasLength(9));
      expect(bloc.state.spentPerCurrency.map((m) => m.currencyCode), [
        'GBP',
        'USD',
      ]);
      expect(bloc.state.lastUsedCurrency, 'USD');
    },
  );

  blocTest<ExpensesBloc, ExpensesState>(
    'shows an empty trip as loaded with no expenses',
    build: () => build('trip-bangkok'),
    act: (bloc) => bloc.add(const ExpensesLoadRequested()),
    expect: () => [
      const ExpensesState(status: ExpensesStatus.loading),
      const ExpensesState(status: ExpensesStatus.success),
    ],
  );

  blocTest<ExpensesBloc, ExpensesState>(
    'saves, then deletes an expense',
    build: () => build('trip-bangkok'),
    act: (bloc) async {
      bloc.add(
        ExpenseSaved(
          Expense(
            id: 'x',
            tripId: 'trip-bangkok',
            title: 'Street food',
            amount: const Money(12000, 'THB'),
            date: DateTime(2027, 1, 15),
            category: ExpenseCategory.food,
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      bloc.add(const ExpenseDeleted('x'));
    },
    verify: (bloc) => expect(bloc.state.expenses, isEmpty),
  );

  blocTest<ExpensesBloc, ExpensesState>(
    'ignores an expense that belongs to another trip',
    build: () => build('trip-bangkok'),
    act: (bloc) => bloc.add(
      ExpenseSaved(
        Expense(
          id: 'y',
          tripId: 'trip-lisbon',
          title: 'Coffee',
          amount: const Money(150, 'EUR'),
          date: DateTime(2026, 9, 19),
          category: ExpenseCategory.food,
        ),
      ),
    ),
    expect: () => <ExpensesState>[],
  );
}
