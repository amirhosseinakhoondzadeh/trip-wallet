import 'currency_units.dart';
import 'money.dart';

enum AmountError { empty, notANumber, tooManyDecimals, notPositive, tooLarge }

/// The outcome of reading an amount typed by the user.
class AmountParseResult {
  const AmountParseResult.ok(Money this.money) : error = null;

  const AmountParseResult.failed(AmountError this.error) : money = null;

  final Money? money;
  final AmountError? error;

  bool get isValid => money != null;
}

/// Reads amounts as people type them: "12", "12.5", "12,50", "1,234.50",
/// "1 234,50". The result is exact: no floating point is involved.
abstract final class AmountParser {
  static const _maxMinorUnits = 999999999999;

  static AmountParseResult parse(String input, String currencyCode) {
    var text = input.trim().replaceAll(RegExp(r'[\s ]'), '');
    if (text.isEmpty) return const AmountParseResult.failed(AmountError.empty);
    if (text.startsWith('-')) {
      return const AmountParseResult.failed(AmountError.notPositive);
    }

    text = _normalizeSeparators(text);
    if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(text)) {
      return const AmountParseResult.failed(AmountError.notANumber);
    }

    final parts = text.split('.');
    final whole = parts[0];
    final fraction = parts.length > 1 ? parts[1] : '';
    final decimals = CurrencyUnits.decimalsFor(currencyCode);
    if (fraction.length > decimals) {
      final extra = fraction.substring(decimals);
      if (extra.replaceAll('0', '').isNotEmpty) {
        return const AmountParseResult.failed(AmountError.tooManyDecimals);
      }
    }
    final paddedFraction = fraction
        .padRight(decimals, '0')
        .substring(0, decimals);
    final digits = '$whole$paddedFraction'.replaceFirst(
      RegExp(r'^0+(?=\d)'),
      '',
    );
    if (digits.length > 12) {
      return const AmountParseResult.failed(AmountError.tooLarge);
    }
    final minor = int.parse(digits);
    if (minor == 0) {
      return const AmountParseResult.failed(AmountError.notPositive);
    }
    if (minor > _maxMinorUnits) {
      return const AmountParseResult.failed(AmountError.tooLarge);
    }
    return AmountParseResult.ok(Money(minor, currencyCode));
  }

  /// Decides which separator is the decimal point.
  ///
  /// With both "." and "," present, the last one is the decimal point and
  /// the other is grouping. With one kind used more than once, it is
  /// grouping. A single "," followed by exactly three digits is grouping
  /// ("1,234"); any other single separator is the decimal point. Grouping
  /// must come in blocks of three digits, otherwise the text is returned
  /// unchanged and fails as not a number.
  static String _normalizeSeparators(String text) {
    final hasDot = text.contains('.');
    final hasComma = text.contains(',');
    if (!hasDot && !hasComma) return text;

    String? grouping;
    String? decimal;
    if (hasDot && hasComma) {
      decimal = text.lastIndexOf('.') > text.lastIndexOf(',') ? '.' : ',';
      grouping = decimal == '.' ? ',' : '.';
    } else {
      final separator = hasDot ? '.' : ',';
      final count = separator.allMatches(text).length;
      final after = text.substring(text.lastIndexOf(separator) + 1);
      if (count > 1 || (separator == ',' && after.length == 3)) {
        grouping = separator;
      } else {
        decimal = separator;
      }
    }

    var whole = text;
    var fraction = '';
    if (decimal != null) {
      final at = text.lastIndexOf(decimal);
      whole = text.substring(0, at);
      fraction = text.substring(at + 1);
      if (whole.contains(decimal)) return text;
    }
    if (grouping != null && whole.contains(grouping)) {
      final blocks = RegExp('^\\d{1,3}(${RegExp.escape(grouping)}\\d{3})+\$');
      if (!blocks.hasMatch(whole)) return text;
      whole = whole.replaceAll(grouping, '');
    }
    return decimal == null ? whole : '$whole.$fraction';
  }

  static String messageFor(AmountError error, String currencyCode) {
    return switch (error) {
      AmountError.empty => 'Enter an amount',
      AmountError.notANumber => 'Enter a number, for example 12.50',
      AmountError.tooManyDecimals =>
        CurrencyUnits.decimalsFor(currencyCode) == 0
            ? '$currencyCode has no decimal places'
            : '$currencyCode allows ${CurrencyUnits.decimalsFor(currencyCode)} decimal places',
      AmountError.notPositive => 'The amount must be more than zero',
      AmountError.tooLarge => 'That amount is too large',
    };
  }
}
