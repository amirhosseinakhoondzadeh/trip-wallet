import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money.dart';
import '../../../../core/money/money_format.dart';
import '../../../../core/widgets/adaptive.dart';
import '../../../../core/widgets/grouped_section.dart';
import '../../../currencies/presentation/cubit/currencies_cubit.dart';

/// What was spent in each currency, each in its own currency, one row per
/// currency.
class SpentPerCurrencyCard extends StatelessWidget {
  const SpentPerCurrencyCard({super.key, required this.amounts});

  final List<Money> amounts;

  @override
  Widget build(BuildContext context) {
    return GroupedSection(
      header: 'Spent per currency',
      children: [
        for (final amount in amounts)
          _CurrencyRow(key: ValueKey('spent-${amount.currencyCode}'), amount),
      ],
    );
  }
}

class _CurrencyRow extends StatelessWidget {
  const _CurrencyRow(this.amount, {super.key});

  final Money amount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final code = amount.currencyCode;
    final name = context.select<CurrenciesCubit, String?>(
      (cubit) => cubit.state.byCode(code)?.name,
    );
    final total = Text(
      MoneyFormat.format(amount),
      style: theme.textTheme.titleMedium?.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    final codeText = name == null ? null : Text(code);
    // As in the expense rows: wrap rather than cut, and at large text sizes
    // put the total under the name.
    final stacked = isLargeText(context);
    return ListTile(
      title: Text(name ?? code),
      subtitle: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [?codeText, total],
            )
          : codeText,
      trailing: stacked ? null : total,
    );
  }
}
