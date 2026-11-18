import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/date/dates.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../expenses/domain/expense.dart';
import '../../../expenses/domain/expenses_repository.dart';
import '../../../expenses/presentation/bloc/expenses_bloc.dart';
import '../../../expenses/presentation/pages/expense_form_page.dart';
import '../../../expenses/presentation/widgets/expense_tile.dart';
import '../../../expenses/presentation/widgets/spent_per_currency_card.dart';
import '../../../rates/domain/rates_repository.dart';
import '../../domain/trip.dart';
import '../../domain/trip_cost_calculator.dart';
import '../bloc/trips_bloc.dart';
import '../cubit/trip_cost_cubit.dart';
import '../widgets/trip_cost_card.dart';
import '../widgets/trip_header.dart';
import 'trip_form_page.dart';

class TripDetailPage extends StatelessWidget {
  const TripDetailPage({super.key, required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => ExpensesBloc(
            tripId: tripId,
            repository: context.read<ExpensesRepository>(),
          )..add(const ExpensesLoadRequested()),
        ),
        BlocProvider(
          create: (context) => TripCostCubit(
            TripCostCalculator(context.read<RatesRepository>()),
          ),
        ),
      ],
      child: _TripDetailView(tripId: tripId),
    );
  }
}

class _TripDetailView extends StatefulWidget {
  const _TripDetailView({required this.tripId});

  final String tripId;

  @override
  State<_TripDetailView> createState() => _TripDetailViewState();
}

class _TripDetailViewState extends State<_TripDetailView>
    with WidgetsBindingObserver {
  String get tripId => widget.tripId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // The expenses may be loaded before this listens for them.
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncCost());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<TripCostCubit>().appResumed();
    }
  }

  /// Hands the cost figure the current expenses and home currency. It does
  /// nothing when they are the ones it already has.
  void _syncCost() {
    if (!mounted) return;
    final trip = context.read<TripsBloc>().state.tripById(tripId);
    final expenses = context.read<ExpensesBloc>().state;
    if (trip == null || expenses.status != ExpensesStatus.success) return;
    context.read<TripCostCubit>().update(
      expenses: expenses.expenses,
      home: trip.homeCurrency,
    );
  }

  Future<void> _editTrip(BuildContext context, Trip trip) async {
    final bloc = context.read<TripsBloc>();
    final updated = await TripFormPage.open(
      context,
      trip: trip,
      defaultHomeCurrency: trip.homeCurrency,
    );
    if (updated != null) bloc.add(TripSaved(updated));
  }

  Future<void> _deleteTrip(BuildContext context, Trip trip) async {
    final bloc = context.read<TripsBloc>();
    final navigator = Navigator.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete trip?',
      message: '"${trip.name}" and all of its expenses will be deleted.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed) return;
    bloc.add(TripDeleted(trip.id));
    navigator.pop();
  }

  Future<void> _openExpense(
    BuildContext context,
    Trip trip, {
    Expense? expense,
  }) async {
    final bloc = context.read<ExpensesBloc>();
    final saved = await ExpenseFormPage.open(
      context,
      trip: trip,
      expense: expense,
      defaultCurrency: bloc.state.lastUsedCurrency,
    );
    if (saved != null) bloc.add(ExpenseSaved(saved));
  }

  @override
  Widget build(BuildContext context) {
    final trip = context.select<TripsBloc, Trip?>(
      (bloc) => bloc.state.tripById(tripId),
    );
    if (trip == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyView(
          icon: Icons.luggage_outlined,
          title: 'This trip no longer exists',
        ),
      );
    }

    return MultiBlocListener(
      listeners: [
        BlocListener<ExpensesBloc, ExpensesState>(
          listenWhen: (previous, current) =>
              previous.status != ExpensesStatus.initial &&
              current.status == ExpensesStatus.success &&
              previous.expenses != current.expenses,
          listener: (context, state) =>
              context.read<TripsBloc>().add(const TripsLoadRequested()),
        ),
        BlocListener<ExpensesBloc, ExpensesState>(
          listenWhen: (previous, current) =>
              current.status == ExpensesStatus.success &&
              (previous.status != ExpensesStatus.success ||
                  previous.expenses != current.expenses),
          listener: (context, state) => _syncCost(),
        ),
        BlocListener<TripsBloc, TripsState>(
          listenWhen: (previous, current) =>
              previous.tripById(tripId)?.homeCurrency !=
              current.tripById(tripId)?.homeCurrency,
          listener: (context, state) => _syncCost(),
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: Text(trip.name),
          actions: [
            IconButton(
              tooltip: 'Edit trip',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _editTrip(context, trip),
            ),
            IconButton(
              tooltip: 'Delete trip',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _deleteTrip(context, trip),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          key: const Key('add-expense'),
          onPressed: () => _openExpense(context, trip),
          icon: const Icon(Icons.add),
          label: const Text('Add expense'),
        ),
        body: BlocBuilder<ExpensesBloc, ExpensesState>(
          builder: (context, state) {
            switch (state.status) {
              case ExpensesStatus.initial:
              case ExpensesStatus.loading:
                return const LoadingView();
              case ExpensesStatus.failure:
                return ErrorView(
                  message: state.errorMessage ?? 'Something went wrong.',
                  onRetry: () => context.read<ExpensesBloc>().add(
                    const ExpensesLoadRequested(),
                  ),
                );
              case ExpensesStatus.success:
                return _ExpenseList(
                  trip: trip,
                  state: state,
                  onOpen: (expense) =>
                      _openExpense(context, trip, expense: expense),
                  onAdd: () => _openExpense(context, trip),
                );
            }
          },
        ),
      ),
    );
  }
}

class _ExpenseList extends StatelessWidget {
  const _ExpenseList({
    required this.trip,
    required this.state,
    required this.onOpen,
    required this.onAdd,
  });

  final Trip trip;
  final ExpensesState state;
  final ValueChanged<Expense> onOpen;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: TripHeader(trip: trip, expenseCount: state.expenses.length),
    );

    if (state.expenses.isEmpty) {
      return ListView(
        children: [
          header,
          EmptyView(
            icon: Icons.receipt_long_outlined,
            title: 'No expenses yet',
            message: 'Log the first thing you paid for on this trip.',
            actionLabel: 'Add expense',
            onAction: onAdd,
          ),
        ],
      );
    }

    final days = state.days;
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        header,
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TripCostCard(homeCurrency: trip.homeCurrency),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: SpentPerCurrencyCard(amounts: state.spentPerCurrency),
        ),
        for (final day in days) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
            child: Text(
              Dates.day(day.date),
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          for (final expense in day.expenses)
            ExpenseTile(
              key: ValueKey('tile-${expense.id}'),
              expense: expense,
              onTap: () => onOpen(expense),
              onDelete: () =>
                  context.read<ExpensesBloc>().add(ExpenseDeleted(expense.id)),
            ),
        ],
      ],
    );
  }
}
