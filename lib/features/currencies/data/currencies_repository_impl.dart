import 'dart:convert';

import '../../../core/network/frankfurter_client.dart';
import '../../../core/storage/key_value_store.dart';
import '../../../core/storage/storage_keys.dart';
import '../domain/currencies_repository.dart';
import '../domain/currency.dart';
import 'builtin_currencies.dart';

class CurrenciesRepositoryImpl implements CurrenciesRepository {
  CurrenciesRepositoryImpl({required this._client, required this._store});

  final FrankfurterClient _client;
  final KeyValueStore _store;

  /// Currencies whose series ended this many days before the newest one are
  /// treated as retired and left out of the picker.
  static const retiredAfterDays = 30;

  @override
  List<Currency> current() {
    final raw = _store.getString(StorageKeys.currencies);
    if (raw == null) return builtinCurrencies;
    try {
      final list = (jsonDecode(raw) as List)
          .cast<Map<String, dynamic>>()
          .map(Currency.fromJson)
          .toList();
      return list.isEmpty ? builtinCurrencies : list;
    } on Object {
      return builtinCurrencies;
    }
  }

  @override
  Future<List<Currency>> refresh() async {
    final rows = await _client.currencies();
    final currencies = selectActiveFiat(rows);
    if (currencies.isEmpty) return current();
    await _store.setString(
      StorageKeys.currencies,
      jsonEncode(currencies.map((c) => c.toJson()).toList()),
    );
    return currencies;
  }

  /// Keeps national currencies that are still published, sorted by code.
  static List<Currency> selectActiveFiat(List<CurrencyDto> rows) {
    final fiat = rows.where((row) => row.type == 'currency').toList();
    final endDates = fiat
        .map((row) => row.endDate)
        .whereType<String>()
        .map(DateTime.parse)
        .toList();
    final newest = endDates.isEmpty
        ? null
        : endDates.reduce((a, b) => a.isAfter(b) ? a : b);

    final active = fiat.where((row) {
      if (newest == null || row.endDate == null) return true;
      final end = DateTime.parse(row.endDate!);
      return newest.difference(end).inDays <= retiredAfterDays;
    });

    return active
        .map(
          (row) => Currency(code: row.code, name: row.name, symbol: row.symbol),
        )
        .toList()
      ..sort((a, b) => a.code.compareTo(b.code));
  }
}
