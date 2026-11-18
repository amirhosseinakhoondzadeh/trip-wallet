import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money_format.dart';
import '../cubit/trip_cost_cubit.dart';

/// The total spent on the trip, in the trip's home currency. Shows no
/// figure while it loads or when it could not be worked out.
class TripCostCard extends StatelessWidget {
  const TripCostCard({super.key, required this.homeCurrency});

  final String homeCurrency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: BlocBuilder<TripCostCubit, TripCostState>(
          builder: (context, state) {
            final total = state.total;
            return Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total in $homeCurrency',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      switch (state.status) {
                        TripCostStatus.success
                            when total != null &&
                                total.currencyCode == homeCurrency =>
                          Text(
                            MoneyFormat.format(total),
                            key: const Key('trip-total'),
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        TripCostStatus.loading => const SizedBox(
                          key: Key('trip-total-loading'),
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                        _ => Text(
                          'Not available: some rates could not be loaded.',
                          key: const Key('trip-total-unavailable'),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      },
                    ],
                  ),
                ),
                if (state.status == TripCostStatus.failure)
                  TextButton(
                    key: const Key('trip-total-retry'),
                    onPressed: () => context.read<TripCostCubit>().retry(),
                    child: const Text('Try again'),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
