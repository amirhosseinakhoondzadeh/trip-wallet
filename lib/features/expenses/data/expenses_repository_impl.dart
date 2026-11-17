import '../../../core/storage/json_list_store.dart';
import '../../../core/storage/key_value_store.dart';
import '../../../core/storage/storage_keys.dart';
import '../domain/expense.dart';
import '../domain/expenses_repository.dart';
import 'expense_json.dart';

class ExpensesRepositoryImpl implements ExpensesRepository {
  ExpensesRepositoryImpl(KeyValueStore store)
    : _expenses = JsonListStore(store, StorageKeys.expenses);

  final JsonListStore _expenses;

  List<Expense> _readAll() =>
      _expenses.read().map(ExpenseJson.fromJson).toList();

  @override
  Future<List<Expense>> getExpenses(String tripId) async {
    final expenses = _readAll()
        .where((expense) => expense.tripId == tripId)
        .toList();
    // Newest day first; stable for expenses on the same day.
    final indexed = expenses.asMap().entries.toList()
      ..sort((a, b) {
        final byDate = b.value.date.compareTo(a.value.date);
        return byDate != 0 ? byDate : a.key.compareTo(b.key);
      });
    return [for (final entry in indexed) entry.value];
  }

  @override
  Future<void> saveExpense(Expense expense) async {
    final all = _readAll();
    final index = all.indexWhere((existing) => existing.id == expense.id);
    if (index >= 0) {
      all[index] = expense;
    } else {
      all.add(expense);
    }
    await _expenses.write(all.map(ExpenseJson.toJson).toList());
  }

  @override
  Future<void> deleteExpense(String id) async {
    final all = _readAll()..removeWhere((expense) => expense.id == id);
    await _expenses.write(all.map(ExpenseJson.toJson).toList());
  }
}
