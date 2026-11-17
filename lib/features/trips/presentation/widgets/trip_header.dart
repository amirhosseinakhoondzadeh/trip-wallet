import 'package:material_ui/material_ui.dart';

import '../../../../core/date/dates.dart';
import '../../domain/trip.dart';

class TripHeader extends StatelessWidget {
  const TripHeader({super.key, required this.trip, required this.expenseCount});

  final Trip trip;
  final int expenseCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = trip.lengthInDays;
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (trip.destination.isNotEmpty)
              Text(
                trip.destination,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            const SizedBox(height: 4),
            Text(
              '${Dates.range(trip.startDate, trip.endDate)}, '
              '${days == 1 ? '1 day' : '$days days'}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _Fact(label: 'Home currency', value: trip.homeCurrency),
                const SizedBox(width: 24),
                _Fact(label: 'Expenses', value: '$expenseCount'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onPrimaryContainer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelSmall?.copyWith(color: color)),
        Text(value, style: theme.textTheme.titleMedium?.copyWith(color: color)),
      ],
    );
  }
}
