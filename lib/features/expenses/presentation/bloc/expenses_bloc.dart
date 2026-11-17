import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/money/money.dart';
import '../../domain/expense.dart';
import '../../domain/expense_groups.dart';
import '../../domain/expenses_repository.dart';

part 'expenses_event.dart';
part 'expenses_state.dart';

/// The expenses of one trip.
class ExpensesBloc extends Bloc<ExpensesEvent, ExpensesState> {
  ExpensesBloc({required this.tripId, required this._repository})
    : super(const ExpensesState()) {
    on<ExpensesLoadRequested>(_onLoadRequested);
    on<ExpenseSaved>(_onSaved);
    on<ExpenseDeleted>(_onDeleted);
  }

  final String tripId;
  final ExpensesRepository _repository;

  Future<void> _onLoadRequested(
    ExpensesLoadRequested event,
    Emitter<ExpensesState> emit,
  ) async {
    emit(state.copyWith(status: ExpensesStatus.loading));
    await _reload(emit);
  }

  Future<void> _onSaved(ExpenseSaved event, Emitter<ExpensesState> emit) async {
    if (event.expense.tripId != tripId) return;
    try {
      await _repository.saveExpense(event.expense);
    } on Object {
      emit(
        state.copyWith(
          status: ExpensesStatus.failure,
          errorMessage: 'The expense could not be saved.',
        ),
      );
      return;
    }
    await _reload(emit);
  }

  Future<void> _onDeleted(
    ExpenseDeleted event,
    Emitter<ExpensesState> emit,
  ) async {
    try {
      await _repository.deleteExpense(event.expenseId);
    } on Object {
      emit(
        state.copyWith(
          status: ExpensesStatus.failure,
          errorMessage: 'The expense could not be deleted.',
        ),
      );
      return;
    }
    await _reload(emit);
  }

  Future<void> _reload(Emitter<ExpensesState> emit) async {
    try {
      final expenses = await _repository.getExpenses(tripId);
      emit(ExpensesState(status: ExpensesStatus.success, expenses: expenses));
    } on Object {
      emit(
        state.copyWith(
          status: ExpensesStatus.failure,
          errorMessage: 'The expenses could not be read from this device.',
        ),
      );
    }
  }
}
