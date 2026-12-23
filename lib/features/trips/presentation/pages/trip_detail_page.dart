import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoButton, CupertinoSliverNavigationBar;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/date/dates.dart';
import '../../../../core/widgets/adaptive.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/grouped_section.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../expenses/domain/expense.dart';
import '../../../expenses/domain/expenses_repository.dart';
import '../../../expenses/presentation/bloc/expenses_bloc.dart';
import '../../../expenses/presentation/pages/expense_form_page.dart';
import '../../../expenses/presentation/widgets/expense_tile.dart';
import '../../../expenses/presentation/widgets/spent_per_currency_card.dart';
import '../../domain/trip.dart';
import '../bloc/trips_bloc.dart';
import '../widgets/trip_header.dart';
import 'trip_form_page.dart';

class TripDetailPage extends StatelessWidget {
  const TripDetailPage({super.key, required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ExpensesBloc(
        tripId: tripId,
        repository: context.read<ExpensesRepository>(),
      )..add(const ExpensesLoadRequested()),
      child: _TripDetailView(tripId: tripId),
    );
  }
}

/// One trip and its expenses.
///
/// Android: a Material 3 medium top app bar with edit and delete actions and
/// an extended FAB to add an expense.
/// iOS: a large title navigation bar with Edit, an "Add Expense" button in a
/// bottom toolbar, and "Delete Trip" at the end of the list.
class _TripDetailView extends StatelessWidget {
  const _TripDetailView({required this.tripId});

  final String tripId;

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
    final cupertino = isCupertino(context);
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete trip?',
      message: '"${trip.name}" and all of its expenses will be deleted.',
      confirmLabel: cupertino ? 'Delete Trip' : 'Delete',
      destructive: true,
      asActionSheet: true,
    );
    if (!confirmed) return;
    HapticFeedback.mediumImpact();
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

    final cupertino = isCupertino(context);
    final state = context.watch<ExpensesBloc>().state;
    final loaded = state.status == ExpensesStatus.success;

    return BlocListener<ExpensesBloc, ExpensesState>(
      listenWhen: (previous, current) =>
          previous.status != ExpensesStatus.initial &&
          current.status == ExpensesStatus.success &&
          previous.expenses != current.expenses,
      listener: (context, state) =>
          context.read<TripsBloc>().add(const TripsLoadRequested()),
      child: Scaffold(
        extendBody: cupertino,
        floatingActionButton: cupertino
            ? null
            : FloatingActionButton.extended(
                key: const Key('add-expense'),
                onPressed: () => _openExpense(context, trip),
                icon: const Icon(Icons.add),
                label: const Text('Add expense'),
              ),
        bottomNavigationBar: cupertino
            ? _CupertinoToolbar(onAddExpense: () => _openExpense(context, trip))
            : null,
        // A builder so the bottom padding below sees the toolbar's height,
        // which the scaffold adds to the body's padding on iOS.
        body: Builder(
          builder: (context) => CustomScrollView(
            slivers: [
              if (cupertino)
                _cupertinoNavigationBar(context, trip)
              else
                _materialAppBar(context, trip),
              SliverToBoxAdapter(
                child: TripHeader(
                  trip: trip,
                  expenseCount: loaded ? state.expenses.length : null,
                ),
              ),
              ..._content(context, trip, state),
              if (cupertino)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 32),
                    child: GroupedSection(
                      children: [
                        ListTile(
                          key: const Key('delete-trip'),
                          onTap: () => _deleteTrip(context, trip),
                          title: Text(
                            'Delete Trip',
                            style: TextStyle(color: cupertinoRed(context)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              // Room for the FAB or the toolbar, and the home indicator.
              SliverPadding(
                padding: EdgeInsets.only(
                  bottom: cupertino
                      ? MediaQuery.paddingOf(context).bottom + 24
                      : 96,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _materialAppBar(BuildContext context, Trip trip) {
    return SliverAppBar.medium(
      title: Text(trip.name, maxLines: 1, overflow: TextOverflow.ellipsis),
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
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _cupertinoNavigationBar(BuildContext context, Trip trip) {
    final scheme = Theme.of(context).colorScheme;
    return CupertinoSliverNavigationBar(
      largeTitle: Text(trip.name),
      previousPageTitle: 'Trips',
      transitionBetweenRoutes: false,
      backgroundColor: scheme.surface.withValues(alpha: 0.92),
      border: Border(
        bottom: BorderSide(
          color: Theme.of(context).dividerTheme.color ?? scheme.outlineVariant,
          width: 0.5,
        ),
      ),
      trailing: CupertinoButton(
        key: const Key('edit-trip'),
        padding: EdgeInsets.zero,
        minimumSize: const Size(44, 44),
        onPressed: () => _editTrip(context, trip),
        child: const Text('Edit'),
      ),
    );
  }

  List<Widget> _content(BuildContext context, Trip trip, ExpensesState state) {
    switch (state.status) {
      case ExpensesStatus.initial:
      case ExpensesStatus.loading:
        // The trip is already on screen; only the expenses are waiting.
        return const [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator.adaptive()),
            ),
          ),
        ];
      case ExpensesStatus.failure:
        return [
          SliverToBoxAdapter(
            child: ErrorView(
              message: state.errorMessage ?? 'Something went wrong.',
              onRetry: () => context.read<ExpensesBloc>().add(
                const ExpensesLoadRequested(),
              ),
            ),
          ),
        ];
      case ExpensesStatus.success:
        if (state.expenses.isEmpty) {
          return [
            SliverToBoxAdapter(
              child: EmptyView(
                icon: Icons.receipt_long_outlined,
                title: 'No expenses yet',
                message: 'Log the first thing you paid for on this trip.',
                actionLabel: 'Add expense',
                onAction: () => _openExpense(context, trip),
              ),
            ),
          ];
        }
        final days = state.days;
        return [
          SliverToBoxAdapter(
            child: SpentPerCurrencyCard(amounts: state.spentPerCurrency),
          ),
          SliverList.builder(
            itemCount: days.length,
            itemBuilder: (context, index) {
              final day = days[index];
              return GroupedSection(
                header: Dates.day(day.date),
                headerTrailing: trip.includes(day.date)
                    ? 'Day ${Dates.daysInclusive(trip.startDate, day.date)}'
                    : null,
                separatorIndent: ExpenseTile.textIndent(context),
                children: [
                  for (final expense in day.expenses)
                    ExpenseTile(
                      key: ValueKey('tile-${expense.id}'),
                      expense: expense,
                      onTap: () =>
                          _openExpense(context, trip, expense: expense),
                      onDelete: () => context.read<ExpensesBloc>().add(
                        ExpenseDeleted(expense.id),
                      ),
                    ),
                ],
              );
            },
          ),
        ];
    }
  }
}

/// An iOS toolbar along the bottom, translucent like the system's, with the
/// screen's main action where the thumb rests.
class _CupertinoToolbar extends StatelessWidget {
  const _CupertinoToolbar({required this.onAddExpense});

  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surface.withValues(alpha: 0.85),
            border: Border(
              top: BorderSide(
                color: theme.dividerTheme.color ?? scheme.outlineVariant,
                width: 0.5,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            // Like the system's bars, the toolbar grows its text only a
            // little with the text size, so it keeps its height.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Flexible(
                      child: CupertinoButton(
                        key: const Key('add-expense'),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(44, 44),
                        onPressed: onAddExpense,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.add_circle,
                              color: scheme.primary,
                              size: 24,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Add Expense',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: scheme.primary,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
