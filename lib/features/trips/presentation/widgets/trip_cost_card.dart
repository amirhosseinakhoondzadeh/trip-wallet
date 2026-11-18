import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money_format.dart';
import '../cubit/trip_cost_cubit.dart';

/// The total spent on the trip, in the trip's home currency.
class TripCostCard extends StatelessWidget {
  const TripCostCard({
    super.key,
    required this.state,
    required this.homeCurrency,
    required this.onRetry,
  });

  final TripCostState state;
  final String homeCurrency;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = state.total;
    final Widget content;
    if (state.status == TripCostStatus.success && total != null) {
      content = Text(
        MoneyFormat.format(total),
        key: const Key('trip-total'),
        style: theme.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );
    } else if (state.status == TripCostStatus.failure) {
      content = Row(
        key: const Key('trip-total-failed'),
        children: [
          Expanded(
            child: Text(
              'Could not work out the total. Some rates are missing or the '
              'rates service did not answer.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
          TextButton(
            key: const Key('trip-total-retry'),
            onPressed: onRetry,
            child: const Text('Retry'),
          ),
        ],
      );
    } else {
      content = const SizedBox(
        key: Key('trip-total-loading'),
        height: 28,
        width: 28,
        child: CircularProgressIndicator(strokeWidth: 3),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Total in $homeCurrency', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            content,
          ],
        ),
      ),
    );
  }
}
