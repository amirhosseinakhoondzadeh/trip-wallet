import 'package:material_ui/material_ui.dart';

import '../../../../core/date/dates.dart';
import '../../../../core/theme/app_theme.dart';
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
    final onBand = Colors.white;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: TripColors.gradientFor(trip.id),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -12,
                    bottom: -18,
                    child: Icon(
                      Icons.flight_takeoff_rounded,
                      size: 96,
                      color: onBand.withValues(alpha: 0.12),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                trip.name,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: onBand,
                                ),
                              ),
                            ),
                            if (phase != TripPhase.past)
                              _PhaseBadge(phase: phase),
                          ],
                        ),
                        if (trip.destination.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                Icons.place_outlined,
                                size: 16,
                                color: onBand.withValues(alpha: 0.85),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                trip.destination,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: onBand.withValues(alpha: 0.9),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        count == 1 ? '1 expense' : '$count expenses',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  if (summary.currencies.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final code in summary.currencies)
                          _CurrencyPill(code: code),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrencyPill extends StatelessWidget {
  const _CurrencyPill({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        code,
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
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
    final ongoing = phase == TripPhase.ongoing;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: ongoing ? AppColors.sunset : Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Text(
        ongoing ? 'Now' : 'Upcoming',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
