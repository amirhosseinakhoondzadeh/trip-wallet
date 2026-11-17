import 'dart:math' as math;

import 'package:intl/intl.dart';

/// How many digits after the decimal point a currency uses.
///
/// Comes from the ISO 4217 table that ships with `intl`: JPY and KRW have
/// none, EUR and USD have two, KWD and BHD have three. Unknown codes fall
/// back to two.
abstract final class CurrencyUnits {
  static final Map<String, int> _cache = {};

  static int decimalsFor(String currencyCode) {
    return _cache.putIfAbsent(currencyCode, () {
      try {
        return NumberFormat.currency(
          locale: 'en',
          name: currencyCode,
        ).decimalDigits!;
      } on Object {
        return 2;
      }
    });
  }

  /// 10 to the power of [decimalsFor], the number of minor units in one
  /// major unit.
  static int factorFor(String currencyCode) =>
      math.pow(10, decimalsFor(currencyCode)).toInt();
}
