import 'package:material_ui/material_ui.dart';

import '../../../../core/date/dates.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/trip.dart';

class TripHeader extends StatelessWidget {
  const TripHeader({super.key, required this.trip, required this.expenseCount});

  final Trip trip;
  final int expenseCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = trip.lengthInDays;
    const onBand = Colors.white;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: TripColors.gradientFor(trip.id),
        borderRadius: BorderRadius.circular(24),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(
              right: -20,
              top: -10,
              child: Icon(
                Icons.public_rounded,
                size: 140,
                color: onBand.withValues(alpha: 0.10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (trip.destination.isNotEmpty)
                    Text(
                      trip.destination,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: onBand,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    '${Dates.range(trip.startDate, trip.endDate)}, '
                    '${days == 1 ? '1 day' : '$days days'}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: onBand.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _Fact(label: 'Home currency', value: trip.homeCurrency),
                      const SizedBox(width: 12),
                      _Fact(label: 'Expenses', value: '$expenseCount'),
                    ],
                  ),
                ],
              ),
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
    const color = Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color.withValues(alpha: 0.85),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
