import 'currency_units.dart';
import 'money.dart';

/// Adds converted amounts without any rounding, then rounds once.
///
/// Each term is `amount * rate`, kept as an exact fraction of whole numbers
/// (the rate is read as the decimal the API sent, not as a binary float), so
/// nothing is lost between the terms. [total] rounds the sum, half away from
/// zero, to the smallest unit of the target currency.
class ExactSum {
  ExactSum(this.currencyCode)
    : _toFactor = BigInt.from(CurrencyUnits.factorFor(currencyCode));

  /// The currency the sum is in.
  final String currencyCode;
  final BigInt _toFactor;

  BigInt _numerator = BigInt.zero;
  BigInt _denominator = BigInt.one;

  /// Adds [amount] converted at [rate], the units of [currencyCode] one unit
  /// of the amount's currency buys.
  void add(Money amount, double rate) {
    final (digits, scale) = _decimal(rate);
    final fromFactor = BigInt.from(
      CurrencyUnits.factorFor(amount.currencyCode),
    );
    // minor units of the source -> minor units of the target:
    // minor / fromFactor * rate * toFactor
    final termNumerator = BigInt.from(amount.minorUnits) * digits * _toFactor;
    final termDenominator = BigInt.from(10).pow(scale) * fromFactor;

    _numerator = _numerator * termDenominator + termNumerator * _denominator;
    _denominator = _denominator * termDenominator;
    final divisor = _numerator.gcd(_denominator);
    if (divisor > BigInt.one) {
      _numerator ~/= divisor;
      _denominator ~/= divisor;
    }
  }

  /// The sum rounded once to the smallest unit of [currencyCode].
  Money total() {
    final negative = _numerator.isNegative;
    final n = _numerator.abs();
    final rounded =
        (n * BigInt.two + _denominator) ~/ (_denominator * BigInt.two);
    return Money((negative ? -rounded : rounded).toInt(), currencyCode);
  }

  /// [value] as whole digits and a count of decimal places, taken from its
  /// shortest decimal text: 175.72 is (17572, 2).
  static (BigInt, int) _decimal(double value) {
    final text = value.toString().toLowerCase();
    final parts = text.split('e');
    final mantissa = parts[0];
    final exponent = parts.length > 1 ? int.parse(parts[1]) : 0;
    final point = mantissa.indexOf('.');
    final fractionLength = point < 0 ? 0 : mantissa.length - point - 1;
    final digits = BigInt.parse(mantissa.replaceAll('.', ''));
    final scale = fractionLength - exponent;
    if (scale < 0) return (digits * BigInt.from(10).pow(-scale), 0);
    return (digits, scale);
  }
}
