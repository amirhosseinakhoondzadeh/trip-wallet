import 'expense.dart';

abstract interface class ExpensesRepository {
  /// The trip's expenses, newest date first.
  Future<List<Expense>> getExpenses(String tripId);

  /// Inserts the expense, or replaces the expense with the same id.
  Future<void> saveExpense(Expense expense);

  Future<void> deleteExpense(String id);
}
