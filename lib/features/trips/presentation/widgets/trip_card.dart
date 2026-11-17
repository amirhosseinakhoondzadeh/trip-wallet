import 'package:material_ui/material_ui.dart';

import '../../../../core/date/dates.dart';
import '../../domain/trip.dart';
import '../../domain/trip_summary.dart';

class TripCard extends StatelessWidget {
  const TripCard({
    super.key,
    required this.summary,
    required this.today,
    required this.onTap,
  });

  final TripSummary summary;
  final DateTime today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trip = summary.trip;
    final phase = trip.phaseOn(today);
    final count = summary.expenseCount;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(trip.name, style: theme.textTheme.titleMedium),
                  ),
                  if (phase != TripPhase.past) _PhaseBadge(phase: phase),
                ],
              ),
              if (trip.destination.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  trip.destination,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.event_outlined,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      Dates.range(trip.startDate, trip.endDate),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    count == 1 ? '1 expense' : '$count expenses',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              if (summary.currencies.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final code in summary.currencies)
                      Text(
                        code,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PhaseBadge extends StatelessWidget {
  const _PhaseBadge({required this.phase});

  final TripPhase phase;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ongoing = phase == TripPhase.ongoing;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: ongoing ? scheme.primaryContainer : scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        ongoing ? 'Now' : 'Upcoming',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: ongoing
              ? scheme.onPrimaryContainer
              : scheme.onTertiaryContainer,
        ),
      ),
    );
  }
}
