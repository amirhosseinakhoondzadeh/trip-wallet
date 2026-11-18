import '../../../core/date/dates.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/frankfurter_client.dart';
import '../domain/latest_rates.dart';
import '../domain/rates_repository.dart';

class RatesRepositoryImpl implements RatesRepository {
  RatesRepositoryImpl(this._client);

  final FrankfurterClient _client;

  @override
  Future<LatestRates> latest({
    required String base,
    required List<String> quotes,
  }) async {
    final wanted = quotes.where((code) => code != base).toSet().toList();
    if (wanted.isEmpty) {
      throw const FormatApiException('Pick at least one other currency.');
    }
    final rows = await _client.latestRates(base: base, quotes: wanted);
    if (rows.isEmpty) {
      throw const FormatApiException('The rates service sent no rates.');
    }

    final dates = rows.map((row) => Dates.parseIso(row.date)).toList();
    final newest = dates.reduce((a, b) => a.isAfter(b) ? a : b);
    final rates =
        rows
            .map((row) => ExchangeRate(quote: row.quote, rate: row.rate))
            .toList()
          ..sort((a, b) => a.quote.compareTo(b.quote));
    return LatestRates(base: base, date: newest, rates: rates);
  }

  @override
  Future<DatedRate?> rateOn({
    required DateTime date,
    required String base,
    required String quote,
  }) async {
    final rows = await _client.ratesOn(
      date: Dates.toIso(date),
      base: base,
      quotes: [quote],
    );
    for (final row in rows) {
      if (row.base != base || row.quote != quote) continue;
      if (!row.rate.isFinite || row.rate <= 0) continue;
      final DateTime published;
      try {
        published = Dates.parseIso(row.date);
      } on FormatException {
        continue;
      }
      return DatedRate(date: published, rate: row.rate);
    }
    return null;
  }
}
