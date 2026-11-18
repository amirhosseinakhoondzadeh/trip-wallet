import 'latest_rates.dart';

abstract interface class RatesRepository {
  /// Latest rates from [base] to each currency in [quotes]. Always asks the
  /// API; throws an `ApiException` when that fails.
  Future<LatestRates> latest({
    required String base,
    required List<String> quotes,
  });

  /// The rate from [base] to [quote] for the day [date].
  ///
  /// The API may answer with a rate published on an earlier day; the result
  /// carries the date the API reports. Returns null when the API has no
  /// usable rate for the pair. Throws an `ApiException` when the request
  /// fails.
  Future<DatedRate?> rateOn({
    required DateTime date,
    required String base,
    required String quote,
  });
}
