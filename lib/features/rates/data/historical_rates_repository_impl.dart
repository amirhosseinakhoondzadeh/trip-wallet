import '../../../core/date/dates.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/frankfurter_client.dart';
import '../domain/dated_rate.dart';
import '../domain/historical_rates_repository.dart';

class HistoricalRatesRepositoryImpl implements HistoricalRatesRepository {
  HistoricalRatesRepositoryImpl(this._client);

  final FrankfurterClient _client;

  @override
  Future<DatedRate?> rateOn({
    required String base,
    required String quote,
    required DateTime date,
  }) async {
    final rows = await _client.ratesOn(
      date: Dates.toIso(date),
      base: base,
      quote: quote,
    );
    for (final row in rows) {
      if (row.base != base || row.quote != quote) continue;
      if (!row.rate.isFinite || row.rate <= 0) continue;
      final DateTime published;
      try {
        published = Dates.parseIso(row.date);
      } on FormatException {
        throw const FormatApiException('Unreadable rate date.');
      }
      return DatedRate(rate: row.rate, date: published);
    }
    return null;
  }
}
