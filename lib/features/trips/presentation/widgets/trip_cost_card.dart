import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money_format.dart';
import '../../../expenses/domain/expense.dart';
import '../../../rates/domain/rates_repository.dart';
import '../cubit/trip_cost_cubit.dart';
import '../../domain/trip_cost_calculator.dart';

/// The total spent on a trip, in the trip's home currency.
///
/// Shows no figure while the rates load, and none when any expense cannot be
/// converted.
class TripCostCard extends StatefulWidget {
  const TripCostCard({
    super.key,
    required this.homeCurrency,
    required this.expenses,
  });

  final String homeCurrency;
  final List<Expense> expenses;

  @override
  State<TripCostCard> createState() => _TripCostCardState();
}

class _TripCostCardState extends State<TripCostCard> {
  late final TripCostCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = TripCostCubit(TripCostCalculator(context.read<RatesRepository>()));
    _reload();
  }

  @override
  void didUpdateWidget(TripCostCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.homeCurrency != widget.homeCurrency ||
        !listEquals(oldWidget.expenses, widget.expenses)) {
      _reload();
    }
  }

  void _reload() =>
      _cubit.load(homeCurrency: widget.homeCurrency, expenses: widget.expenses);

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: const Key('trip-cost'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: BlocBuilder<TripCostCubit, TripCostState>(
          bloc: _cubit,
          builder: (context, state) {
            final Widget body;
            switch (state.status) {
              case TripCostStatus.loading:
                body = const SizedBox(
                  key: Key('trip-cost-loading'),
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                );
              case TripCostStatus.ready:
                body = Text(
                  MoneyFormat.format(state.total!),
                  key: const Key('trip-cost-total'),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                );
              case TripCostStatus.unavailable:
                body = Row(
                  key: const Key('trip-cost-unavailable'),
                  children: [
                    Expanded(
                      child: Text(
                        'Not available: a rate is missing',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    TextButton(
                      key: const Key('trip-cost-retry'),
                      onPressed: _reload,
                      child: const Text('Retry'),
                    ),
                  ],
                );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total in ${widget.homeCurrency}',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                body,
              ],
            );
          },
        ),
      ),
    );
  }
}
