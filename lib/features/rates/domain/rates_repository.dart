import 'latest_rates.dart';

abstract interface class RatesRepository {
  /// Latest rates from [base] to each currency in [quotes]. Always asks the
  /// API; throws an `ApiException` when that fails.
  Future<LatestRates> latest({
    required String base,
    required List<String> quotes,
  });
}
