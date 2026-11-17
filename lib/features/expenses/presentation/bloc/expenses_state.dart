part of 'expenses_bloc.dart';

enum ExpensesStatus { initial, loading, success, failure }

final class ExpensesState extends Equatable {
  const ExpensesState({
    this.status = ExpensesStatus.initial,
    this.expenses = const [],
    this.errorMessage,
  });

  final ExpensesStatus status;

  /// Newest date first.
  final List<Expense> expenses;
  final String? errorMessage;

  List<ExpenseDay> get days => ExpenseGroups.byDay(expenses);

  List<Money> get spentPerCurrency => ExpenseGroups.spentPerCurrency(expenses);

  /// The currency of the most recently dated expense, used as the default
  /// for the next one.
  String? get lastUsedCurrency =>
      expenses.isEmpty ? null : expenses.first.currencyCode;

  ExpensesState copyWith({
    ExpensesStatus? status,
    List<Expense>? expenses,
    String? errorMessage,
  }) {
    return ExpensesState(
      status: status ?? this.status,
      expenses: expenses ?? this.expenses,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, expenses, errorMessage];
}
