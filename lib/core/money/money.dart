import 'package:equatable/equatable.dart';

import 'currency_units.dart';

/// An amount of one currency, held as an integer count of minor units
/// (cents for EUR, yen for JPY) so stored values never drift.
class Money extends Equatable implements Comparable<Money> {
  const Money(this.minorUnits, this.currencyCode);

  const Money.zero(this.currencyCode) : minorUnits = 0;

  final int minorUnits;
  final String currencyCode;

  int get decimals => CurrencyUnits.decimalsFor(currencyCode);

  /// The value in major units, for display only.
  double get majorValue => minorUnits / CurrencyUnits.factorFor(currencyCode);

  bool get isZero => minorUnits == 0;

  Money operator +(Money other) {
    _checkSameCurrency(other);
    return Money(minorUnits + other.minorUnits, currencyCode);
  }

  Money operator -(Money other) {
    _checkSameCurrency(other);
    return Money(minorUnits - other.minorUnits, currencyCode);
  }

  void _checkSameCurrency(Money other) {
    if (other.currencyCode != currencyCode) {
      throw ArgumentError(
        'Cannot combine $currencyCode with ${other.currencyCode}.',
      );
    }
  }

  @override
  int compareTo(Money other) {
    _checkSameCurrency(other);
    return minorUnits.compareTo(other.minorUnits);
  }

  @override
  List<Object?> get props => [minorUnits, currencyCode];

  @override
  String toString() => 'Money($minorUnits $currencyCode)';
}
