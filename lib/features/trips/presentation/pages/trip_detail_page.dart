import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoButton;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/date/dates.dart';
import '../../../../core/theme/contrast.dart';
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
/// The trip's name heads the content, where it can wrap; the top bar shows
/// it once that heading has scrolled away.
/// Android: a Material top app bar with edit and delete actions and an
/// extended FAB to add an expense.
/// iOS: a navigation bar with Back and Edit, an "Add Expense" button in a
/// bottom toolbar, and "Delete Trip" at the end of the list.
class _TripDetailView extends StatefulWidget {
  const _TripDetailView({required this.tripId});

  final String tripId;

  @override
  State<_TripDetailView> createState() => _TripDetailViewState();
}

class _TripDetailViewState extends State<_TripDetailView> {
  /// Whether the trip's name heading has scrolled under the top bar.
  final _scrolled = ValueNotifier(false);

  /// How far the list scrolls before the heading is under the bar.
  static const _headingScrollExtent = 48.0;

  @override
  void dispose() {
    _scrolled.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      _scrolled.value = notification.metrics.pixels > _headingScrollExtent;
    }
    return false;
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
      (bloc) => bloc.state.tripById(widget.tripId),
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

    final page = BlocListener<ExpensesBloc, ExpensesState>(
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
            : _AddExpenseFab(onPressed: () => _openExpense(context, trip)),
        bottomNavigationBar: cupertino
            ? _CupertinoToolbar(onAddExpense: () => _openExpense(context, trip))
            : null,
        // A builder so the bottom padding below sees the toolbar's height,
        // which the scaffold adds to the body's padding on iOS.
        body: Builder(
          builder: (context) => NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: CustomScrollView(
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
      ),
    );

    if (!cupertino) return page;
    // iOS tints text in the accent colour (Edit, Trips, Add Expense). The
    // brand teal is just under 4.5:1 on the light background, so this
    // screen uses a shade of it that reads clearly on every surface.
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tint = readableOn(
      scheme.surfaceContainerLow,
      readableOn(scheme.surface, scheme.primary),
    );
    return Theme(
      data: theme.copyWith(colorScheme: scheme.copyWith(primary: tint)),
      child: page,
    );
  }

  Widget _materialAppBar(BuildContext context, Trip trip) {
    return SliverAppBar(
      pinned: true,
      title: _BarTitle(
        name: trip.name,
        scrolled: _scrolled,
        largeText: isLargeText(context),
      ),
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

  /// An iOS navigation bar: Back on the left, Edit on the right, the trip's
  /// name in the middle once its heading has scrolled away, and a hairline
  /// under it from then on.
  ///
  /// Built from a sliver app bar rather than the Cupertino one: that one
  /// stops its text growing at a fixed size and draws its back chevron from
  /// the CupertinoIcons font, which the app does not bundle. Here the bar
  /// grows taller with the text size instead. Its contents sit in the
  /// flexible space, because the app bar's title slot also caps text size.
  Widget _cupertinoNavigationBar(BuildContext context, Trip trip) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hairline = BorderSide(
      color: theme.dividerTheme.color ?? scheme.outlineVariant,
      width: 0.5,
    );
    final largeText = isLargeText(context);
    final height = math.max(
      44.0,
      MediaQuery.textScalerOf(context).scale(17) * 1.3 + 12,
    );
    return ValueListenableBuilder(
      valueListenable: _scrolled,
      builder: (context, scrolled, _) => SliverAppBar(
        pinned: true,
        automaticallyImplyLeading: false,
        toolbarHeight: height,
        // Opaque, so text on the bar keeps its contrast whatever scrolls by.
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: scrolled ? Border(bottom: hairline) : null,
        flexibleSpace: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                _CupertinoBackButton(
                  previousTitle: 'Trips',
                  compact: largeText,
                ),
                Expanded(
                  child: Center(
                    child: DefaultTextStyle.merge(
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                      child: _BarTitle(
                        name: trip.name,
                        scrolled: _scrolled,
                        largeText: largeText,
                      ),
                    ),
                  ),
                ),
                CupertinoButton(
                  key: const Key('edit-trip'),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(44, 44),
                  onPressed: () => _editTrip(context, trip),
                  child: const Text('Edit'),
                ),
              ],
            ),
          ),
        ),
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

/// The trip's name in the top bar, shown once its heading in the content has
/// scrolled away.
///
/// At large text sizes it stays hidden: a bar is one line high, the name
/// would be cut, and the heading above the content already shows it whole.
class _BarTitle extends StatelessWidget {
  const _BarTitle({
    required this.name,
    required this.scrolled,
    required this.largeText,
  });

  final String name;
  final ValueListenable<bool> scrolled;

  /// Decided by the page: inside an app bar title the text size is capped,
  /// so the title cannot tell for itself.
  final bool largeText;

  @override
  Widget build(BuildContext context) {
    if (largeText) return const SizedBox.shrink();
    final animate = !MediaQuery.disableAnimationsOf(context);
    return ValueListenableBuilder(
      valueListenable: scrolled,
      builder: (context, visible, child) => AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: animate ? const Duration(milliseconds: 150) : Duration.zero,
        child: child,
      ),
      child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

/// The iOS back button: a chevron and the previous screen's title.
///
/// Drawn with a Material icon because the system one needs the CupertinoIcons
/// font. Its text grows with the text size like the rest of the screen; at
/// large sizes only the chevron shows, as iOS does when a bar is crowded.
class _CupertinoBackButton extends StatelessWidget {
  const _CupertinoBackButton({
    required this.previousTitle,
    required this.compact,
  });

  final String previousTitle;

  /// Only the chevron, for large text sizes.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    void back() => Navigator.of(context).maybePop();
    return Semantics(
      button: true,
      label: 'Back to $previousTitle',
      excludeSemantics: true,
      onTap: back,
      child: CupertinoButton(
        key: const Key('back'),
        padding: EdgeInsets.zero,
        minimumSize: const Size(44, 44),
        onPressed: back,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.arrow_back_ios_new_rounded, color: color, size: 20),
            if (!compact) ...[
              const SizedBox(width: 4),
              Text(previousTitle, style: TextStyle(color: color, fontSize: 17)),
            ],
          ],
        ),
      ),
    );
  }
}

/// An iOS toolbar along the bottom with the screen's main action, where the
/// thumb rests. Its label grows with the text size and wraps rather than
/// being cut.
class _CupertinoToolbar extends StatelessWidget {
  const _CupertinoToolbar({required this.onAddExpense});

  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      // Opaque, so the label keeps its contrast whatever scrolls beneath.
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(
            color: theme.dividerTheme.color ?? scheme.outlineVariant,
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Flexible(
                child: CupertinoButton(
                  key: const Key('add-expense'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: const Size(44, 44),
                  onPressed: onAddExpense,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_circle, color: scheme.primary, size: 24),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Add Expense',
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
    );
  }
}

/// The Material extended FAB. At large text sizes its label wraps and the
/// button grows taller, instead of growing past the edge of the screen.
class _AddExpenseFab extends StatelessWidget {
  const _AddExpenseFab({required this.onPressed});

  final VoidCallback onPressed;

  // The extended FAB's insides: padding, icon and the gap to the label.
  static const _start = 16.0;
  static const _end = 20.0;
  static const _icon = 24.0;
  static const _gap = 8.0;

  // The scaffold keeps the FAB this far from the screen edge.
  static const _margin = 16.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final maxLabelWidth = width - 2 * _margin - _start - _end - _icon - _gap;
    return Theme(
      data: theme.copyWith(
        floatingActionButtonTheme: theme.floatingActionButtonTheme.copyWith(
          // Normally a fixed 56 high; let it grow for a wrapped label.
          extendedSizeConstraints: const BoxConstraints(
            minHeight: 56,
            minWidth: 80,
          ),
          extendedPadding: const EdgeInsetsDirectional.only(
            start: _start,
            end: _end,
          ),
          extendedIconLabelSpacing: _gap,
        ),
      ),
      child: FloatingActionButton.extended(
        key: const Key('add-expense'),
        onPressed: onPressed,
        icon: const Icon(Icons.add, size: _icon),
        label: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxLabelWidth),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Add expense'),
          ),
        ),
      ),
    );
  }
}
