import 'dated_rate.dart';

abstract interface class HistoricalRatesRepository {
  /// The rate from [base] to [quote] for [date], with the date the API
  /// reports for it. Returns null when the API has no rate for the pair.
  /// Throws an `ApiException` when the request fails.
  Future<DatedRate?> rateOn({
    required String base,
    required String quote,
    required DateTime date,
  });
}
