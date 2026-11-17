import 'package:intl/intl.dart';

import 'money.dart';

/// Formats amounts for display: "€1,234.50", "¥12,000", "CHF 18.40".
///
/// The number of decimals always follows the currency.
abstract final class MoneyFormat {
  static final Map<String, String> _symbols = {};

  static String format(Money money) {
    final decimals = money.decimals;
    final number = NumberFormat.decimalPatternDigits(
      locale: 'en',
      decimalDigits: decimals,
    ).format(money.majorValue.abs());
    final sign = money.minorUnits < 0 ? '-' : '';
    final symbol = symbolFor(money.currencyCode);
    final separator = _isWordSymbol(symbol) ? ' ' : '';
    return '$sign$symbol$separator$number';
  }

  /// The amount without a symbol, for form fields: "1234.50", "12000".
  static String plain(Money money) {
    final decimals = money.decimals;
    final digits = money.minorUnits.abs().toString().padLeft(decimals + 1, '0');
    final sign = money.minorUnits < 0 ? '-' : '';
    if (decimals == 0) return '$sign$digits';
    final cut = digits.length - decimals;
    return '$sign${digits.substring(0, cut)}.${digits.substring(cut)}';
  }

  static String symbolFor(String currencyCode) {
    return _symbols.putIfAbsent(currencyCode, () {
      try {
        return NumberFormat.simpleCurrency(
          locale: 'en',
          name: currencyCode,
        ).currencySymbol;
      } on Object {
        return currencyCode;
      }
    });
  }

  static bool _isWordSymbol(String symbol) =>
      symbol.length > 1 && RegExp(r'^[A-Za-z]+$').hasMatch(symbol);
}
