import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/money/money_format.dart';

/// What was spent in each currency, each in its own currency.
class SpentPerCurrencyCard extends StatelessWidget {
  const SpentPerCurrencyCard({super.key, required this.amounts});

  final List<Money> amounts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Spent per currency', style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final amount in amounts)
                  Chip(
                    key: ValueKey('spent-${amount.currencyCode}'),
                    avatar: CircleAvatar(
                      child: Text(
                        amount.currencyCode.substring(0, 1),
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                    label: Text(MoneyFormat.format(amount)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
