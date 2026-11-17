import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/money/currency_units.dart';
import '../../../../core/money/money.dart';
import '../../../../core/money/money_format.dart';
import '../../domain/latest_rates.dart';

/// One quote currency: its rate and what the converter amount buys.
class RateTile extends StatelessWidget {
  const RateTile({
    super.key,
    required this.base,
    required this.rate,
    required this.name,
    this.amount,
  });

  final String base;
  final ExchangeRate rate;
  final String? name;

  /// The converter amount in the base currency, if the field is valid.
  final Money? amount;

  static final _rateFormat = NumberFormat('#,##0.####', 'en');

  String? _converted() {
    final value = amount;
    if (value == null) return null;
    final decimals = CurrencyUnits.decimalsFor(rate.quote);
    final symbol = MoneyFormat.symbolFor(rate.quote);
    final number = NumberFormat.decimalPatternDigits(
      locale: 'en',
      decimalDigits: decimals,
    ).format(value.majorValue * rate.rate);
    final isWord = symbol.length > 1 && RegExp(r'^[A-Za-z]+$').hasMatch(symbol);
    return isWord ? '$symbol $number' : '$symbol$number';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final converted = _converted();
    return ListTile(
      leading: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: theme.colorScheme.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          rate.quote,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
      ),
      title: Text(name ?? rate.quote),
      subtitle: Text(
        '1 $base = ${_rateFormat.format(rate.rate)} ${rate.quote}',
      ),
      trailing: converted == null
          ? null
          : Text(
              converted,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
    );
  }
}
