part of 'expenses_bloc.dart';

sealed class ExpensesEvent extends Equatable {
  const ExpensesEvent();

  @override
  List<Object?> get props => [];
}

final class ExpensesLoadRequested extends ExpensesEvent {
  const ExpensesLoadRequested();
}

final class ExpenseSaved extends ExpensesEvent {
  const ExpenseSaved(this.expense);

  final Expense expense;

  @override
  List<Object?> get props => [expense];
}

final class ExpenseDeleted extends ExpensesEvent {
  const ExpenseDeleted(this.expenseId);

  final String expenseId;

  @override
  List<Object?> get props => [expenseId];
}
