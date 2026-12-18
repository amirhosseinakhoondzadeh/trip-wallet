import 'dart:convert';

import '../../../core/date/dates.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/frankfurter_client.dart';
import '../../../core/storage/key_value_store.dart';
import '../../../core/storage/storage_keys.dart';
import '../domain/latest_rates.dart';
import '../domain/rates_repository.dart';

class RatesRepositoryImpl implements RatesRepository {
  RatesRepositoryImpl({required this._client, required this._store});

  final FrankfurterClient _client;
  final KeyValueStore _store;

  @override
  Future<LatestRates> latest({
    required String base,
    required List<String> quotes,
  }) async {
    final wanted = _wanted(base, quotes);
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
    final latest = LatestRates(base: base, date: newest, rates: rates);
    await _save(latest);
    return latest;
  }

  @override
  LatestRates? saved({required String base, required List<String> quotes}) {
    final entry = _readAll()[base];
    if (entry is! Map<String, dynamic>) return null;
    try {
      final date = Dates.parseIso(entry['date'] as String);
      final stored = (entry['rates'] as Map<String, dynamic>).map(
        (quote, rate) => MapEntry(quote, (rate as num).toDouble()),
      );
      final rates =
          _wanted(base, quotes)
              .where(stored.containsKey)
              .map((quote) => ExchangeRate(quote: quote, rate: stored[quote]!))
              .toList()
            ..sort((a, b) => a.quote.compareTo(b.quote));
      if (rates.isEmpty) return null;
      return LatestRates(base: base, date: date, rates: rates);
    } on Object {
      return null;
    }
  }

  /// Keeps one entry per base currency: the newest fetch replaces the last
  /// one, so every saved rate for a base shares one publication date.
  Future<void> _save(LatestRates latest) async {
    final all = _readAll()
      ..[latest.base] = {
        'date': Dates.toIso(latest.date),
        'rates': {for (final rate in latest.rates) rate.quote: rate.rate},
      };
    try {
      await _store.setString(StorageKeys.rates, jsonEncode(all));
    } on Object {
      // Fresh rates are still worth showing when they cannot be saved.
    }
  }

  Map<String, dynamic> _readAll() {
    final raw = _store.getString(StorageKeys.rates);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : {};
    } on FormatException {
      return {};
    }
  }

  static List<String> _wanted(String base, List<String> quotes) =>
      quotes.where((code) => code != base).toSet().toList();
}
