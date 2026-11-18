import '../../../core/date/dates.dart';
import '../../../core/money/currency_units.dart';
import '../../../core/money/money.dart';
import '../../expenses/domain/expense.dart';
import '../../rates/domain/dated_rate.dart';
import '../../rates/domain/historical_rates_repository.dart';
import 'trip_cost.dart';

/// Adds up expenses in the home currency, converting each one at the rate
/// for its own date.
class TripCostCalculator {
  const TripCostCalculator(this._rates);

  final HistoricalRatesRepository _rates;

  /// Throws [MissingRateException] when a rate is missing and lets an
  /// `ApiException` through when a request fails. Never returns a partial
  /// sum.
  Future<TripCost> total(List<Expense> expenses, String homeCurrency) async {
    // One request for each currency and day, however many expenses share it.
    final pending = <(String, DateTime), Future<DatedRate?>>{};
    for (final expense in expenses) {
      if (expense.currencyCode == homeCurrency) continue;
      final key = (expense.currencyCode, Dates.dateOnly(expense.date));
      pending.putIfAbsent(
        key,
        () => _rates.rateOn(base: key.$1, quote: homeCurrency, date: key.$2),
      );
    }
    final keys = pending.keys.toList();
    final answers = await Future.wait(keys.map((key) => pending[key]!));
    final rates = {for (var i = 0; i < keys.length; i++) keys[i]: answers[i]};

    final homeFactor = CurrencyUnits.factorFor(homeCurrency);
    final converted = <ConvertedExpense>[];
    var sum = 0.0;
    for (final expense in expenses) {
      final minor = expense.amount.minorUnits;
      final double value;
      var rate = 1.0;
      DateTime? rateDate;
      if (expense.currencyCode == homeCurrency) {
        value = minor.toDouble();
      } else {
        final day = Dates.dateOnly(expense.date);
        final dated = rates[(expense.currencyCode, day)];
        if (dated == null) {
          throw MissingRateException(expense.currencyCode, homeCurrency, day);
        }
        rate = dated.rate;
        rateDate = dated.date;
        value =
            minor *
            dated.rate *
            homeFactor /
            CurrencyUnits.factorFor(expense.currencyCode);
      }
      sum += value;
      converted.add(
        ConvertedExpense(
          expense: expense,
          homeMinorUnits: value,
          rate: rate,
          rateDate: rateDate,
        ),
      );
    }
    return TripCost(
      total: Money(sum.round(), homeCurrency),
      expenses: converted,
    );
  }
}
