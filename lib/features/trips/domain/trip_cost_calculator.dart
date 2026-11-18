import '../../../core/date/dates.dart';
import '../../../core/money/exact_sum.dart';
import '../../../core/money/money.dart';
import '../../expenses/domain/expense.dart';
import '../../rates/domain/latest_rates.dart';
import '../../rates/domain/rates_repository.dart';

/// Adds up the expenses of a trip in the trip's home currency.
///
/// Every expense is converted at the rate published for its own day. When
/// the API answers with the rate of an earlier day, that rate is used. The
/// converted amounts are added unrounded and the sum is rounded once, to
/// the smallest unit of the home currency.
///
/// If a single expense cannot be converted, the whole calculation gives
/// null: a partial sum would look like a total and be wrong.
///
/// Found rates are remembered, so adding one expense does not ask the API
/// again for the others. Failures are not remembered.
class TripCostCalculator {
  TripCostCalculator(this._rates, {this.maxParallelRequests = 6});

  final RatesRepository _rates;

  /// How many rates are asked for at the same time.
  final int maxParallelRequests;

  final Map<String, DatedRate> _found = {};

  /// The rate each expense was converted at, by expense id, from the last
  /// successful [total].
  Map<String, DatedRate> get ratesUsed => Map.unmodifiable(_ratesUsed);
  Map<String, DatedRate> _ratesUsed = {};

  /// The total of [expenses] in [homeCurrency], or null if any expense
  /// cannot be converted.
  Future<Money?> total({
    required String homeCurrency,
    required List<Expense> expenses,
  }) async {
    final needed = <String, ({DateTime date, String currency})>{};
    for (final expense in expenses) {
      if (expense.currencyCode == homeCurrency) continue;
      final day = Dates.dateOnly(expense.date);
      final key = _key(expense.currencyCode, homeCurrency, day);
      if (!_found.containsKey(key)) {
        needed[key] = (date: day, currency: expense.currencyCode);
      }
    }

    final pending = needed.entries.toList();
    for (var i = 0; i < pending.length; i += maxParallelRequests) {
      final wave = pending.skip(i).take(maxParallelRequests).toList();
      final answers = await Future.wait(
        wave.map(
          (entry) =>
              _fetch(entry.value.date, entry.value.currency, homeCurrency),
        ),
      );
      var complete = true;
      for (var j = 0; j < wave.length; j++) {
        final rate = answers[j];
        if (rate == null) {
          complete = false;
        } else {
          _found[wave[j].key] = rate;
        }
      }
      // No figure without every rate: do not ask for the rest.
      if (!complete) return null;
    }

    final sum = ExactSum(homeCurrency);
    final used = <String, DatedRate>{};
    for (final expense in expenses) {
      if (expense.currencyCode == homeCurrency) {
        sum.add(expense.amount, 1);
        continue;
      }
      final day = Dates.dateOnly(expense.date);
      final rate = _found[_key(expense.currencyCode, homeCurrency, day)];
      if (rate == null) return null;
      sum.add(expense.amount, rate.rate);
      used[expense.id] = rate;
    }
    _ratesUsed = used;
    return sum.total();
  }

  Future<DatedRate?> _fetch(DateTime day, String from, String to) async {
    try {
      return await _rates.rateOn(date: day, base: from, quote: to);
    } on Exception {
      return null;
    }
  }

  static String _key(String from, String to, DateTime day) =>
      '$from>$to@${Dates.toIso(day)}';
}
