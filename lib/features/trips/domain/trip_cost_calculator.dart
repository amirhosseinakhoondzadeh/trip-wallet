import '../../../core/money/currency_units.dart';
import '../../../core/money/money.dart';
import '../../expenses/domain/expense.dart';
import '../../rates/domain/rates_repository.dart';

/// Adds up the expenses of a trip in the trip's home currency.
class TripCostCalculator {
  const TripCostCalculator(this._rates);

  final RatesRepository _rates;

  /// The total of [expenses] in [homeCurrency], or null when even one
  /// expense could not be converted: the API has no rate for its currency,
  /// or a request failed. A partial sum is never returned.
  Future<Money?> total({
    required List<Expense> expenses,
    required String homeCurrency,
  }) async {
    final foreign =
        expenses
            .map((expense) => expense.currencyCode)
            .where((code) => code != homeCurrency)
            .toSet()
            .toList()
          ..sort();

    // One request per foreign currency, asking for the rate that turns one
    // unit of it into the home currency. No rate is ever inverted.
    final results = await Future.wait([
      for (final code in foreign) _rateToHome(code, homeCurrency),
    ]);
    final rates = <String, double>{homeCurrency: 1};
    for (var i = 0; i < foreign.length; i++) {
      final rate = results[i];
      if (rate == null) return null;
      rates[foreign[i]] = rate;
    }
    return sum(expenses: expenses, homeCurrency: homeCurrency, rates: rates);
  }

  Future<double?> _rateToHome(String from, String home) async {
    try {
      final latest = await _rates.latest(base: from, quotes: [home]);
      for (final row in latest.rates) {
        if (row.quote == home && row.rate.isFinite && row.rate > 0) {
          return row.rate;
        }
      }
      return null;
    } catch (_) {
      // Whatever went wrong, this expense cannot be converted.
      return null;
    }
  }

  /// Converts every expense with [rates] (home currency units per one unit
  /// of the expense's currency) without rounding, adds the results and
  /// rounds the final figure once to the home currency's smallest unit.
  /// Returns null when [rates] misses a currency.
  static Money? sum({
    required List<Expense> expenses,
    required String homeCurrency,
    required Map<String, double> rates,
  }) {
    var total = 0.0;
    for (final expense in expenses) {
      final code = expense.currencyCode;
      final rate = code == homeCurrency ? 1.0 : rates[code];
      if (rate == null) return null;
      total += expense.amount.majorValue * rate;
    }
    final minor = (total * CurrencyUnits.factorFor(homeCurrency)).round();
    return Money(minor, homeCurrency);
  }
}
