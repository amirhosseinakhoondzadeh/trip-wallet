import 'latest_rates.dart';

abstract interface class RatesRepository {
  /// Latest rates from [base] to each currency in [quotes]. Always asks the
  /// API and saves what it gets on the device; throws an `ApiException` when
  /// that fails.
  Future<LatestRates> latest({
    required String base,
    required List<String> quotes,
  });

  /// The rates [latest] last saved for [base], limited to [quotes]. Null
  /// when none of them were ever fetched for that base.
  LatestRates? saved({required String base, required List<String> quotes});
}
