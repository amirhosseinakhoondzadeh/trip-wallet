import 'package:material_ui/material_ui.dart';

import '../../../../core/date/dates.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/adaptive.dart';
import '../../../../core/widgets/grouped_section.dart';
import '../../domain/trip.dart';

/// The top of a trip: its colour, name, where and when, then a summary strip.
class TripHeader extends StatelessWidget {
  const TripHeader({super.key, required this.trip, required this.expenseCount});

  final Trip trip;

  /// Null while the expenses are loading.
  final int? expenseCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = trip.lengthInDays;
    final dates =
        '${Dates.range(trip.startDate, trip.endDate)}, '
        '${days == 1 ? '1 day' : '$days days'}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Row(
              children: [
                TripBadge(tripId: trip.id),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // The trip's name lives here rather than in the top
                      // bar, so it wraps at any text size instead of being
                      // cut. The bar shows it again once this scrolls away.
                      Semantics(
                        header: true,
                        child: Text(
                          trip.name,
                          style: isCupertino(context)
                              ? theme.textTheme.headlineMedium
                              : theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (trip.destination.isNotEmpty)
                        Text(
                          trip.destination,
                          style: theme.textTheme.titleMedium,
                        ),
                      Text(
                        dates,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SummaryStrip(
            facts: [
              (label: 'Expenses', value: expenseCount?.toString() ?? '–'),
              (label: 'Home currency', value: trip.homeCurrency),
            ],
          ),
        ],
      ),
    );
  }
}

/// A rounded square in the trip's colours, the same colours as the trip's
/// card in the list, so the two read as one thing.
class TripBadge extends StatelessWidget {
  const TripBadge({super.key, required this.tripId, this.size = 56});

  final String tripId;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: TripColors.gradientFor(tripId),
          borderRadius: BorderRadius.circular(size * 0.28),
        ),
        child: Icon(
          Icons.flight_takeoff_rounded,
          color: Colors.white,
          size: size * 0.46,
        ),
      ),
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({required this.facts});

  final List<({String label, String value})> facts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(GroupedSection.radiusOf(context)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: IntrinsicHeight(
          child: Row(
            children: [
              for (final (i, fact) in facts.indexed) ...[
                if (i > 0)
                  VerticalDivider(
                    width: 1,
                    thickness: 0.5,
                    indent: 6,
                    endIndent: 6,
                    color: theme.dividerTheme.color,
                  ),
                Expanded(
                  child: _Fact(label: fact.label, value: fact.value),
                ),
              ],
            ],
          ),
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
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
