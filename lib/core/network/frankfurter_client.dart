import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_exception.dart';

/// One row of a `/v2/rates` answer.
class RateDto {
  const RateDto({
    required this.date,
    required this.base,
    required this.quote,
    required this.rate,
  });

  factory RateDto.fromJson(Map<String, dynamic> json) {
    return RateDto(
      date: json['date'] as String,
      base: json['base'] as String,
      quote: json['quote'] as String,
      rate: (json['rate'] as num).toDouble(),
    );
  }

  final String date;
  final String base;
  final String quote;
  final double rate;
}

/// One row of a `/v2/currencies` answer.
class CurrencyDto {
  const CurrencyDto({
    required this.code,
    required this.name,
    required this.symbol,
    required this.type,
    required this.endDate,
  });

  factory CurrencyDto.fromJson(Map<String, dynamic> json) {
    return CurrencyDto(
      code: json['iso_code'] as String,
      name: json['name'] as String,
      symbol: (json['symbol'] as String?) ?? json['iso_code'] as String,
      type: (json['type'] as String?) ?? 'currency',
      endDate: json['end_date'] as String?,
    );
  }

  final String code;
  final String name;
  final String symbol;
  final String type;
  final String? endDate;
}

/// Thin client for the public Frankfurter API (https://frankfurter.dev).
///
/// Only the routes the app uses are wrapped. Every call has a timeout and
/// maps failures to [ApiException] subtypes.
class FrankfurterClient {
  FrankfurterClient({
    required String baseUrl,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 10),
  }) : _baseUri = Uri.parse(baseUrl),
       _http = httpClient ?? http.Client();

  final Uri _baseUri;
  final http.Client _http;
  final Duration timeout;

  /// Latest rates from [base] to each code in [quotes].
  Future<List<RateDto>> latestRates({
    required String base,
    required List<String> quotes,
  }) => _rates(base: base, quotes: quotes);

  /// Rates from [base] to each code in [quotes] for [date], written
  /// "2026-10-03".
  ///
  /// When no rate was published that day (a weekend, a holiday) the API
  /// answers with the rate of an earlier day. Every row carries the date it
  /// really belongs to, so read it from the row, not from the request.
  Future<List<RateDto>> ratesOn({
    required String date,
    required String base,
    required List<String> quotes,
  }) => _rates(base: base, quotes: quotes, date: date);

  Future<List<RateDto>> _rates({
    required String base,
    required List<String> quotes,
    String? date,
  }) async {
    final sortedQuotes = [...quotes]..sort();
    final json = await _getJson('/v2/rates', {
      'base': base,
      'date': ?date,
      if (sortedQuotes.isNotEmpty) 'quotes': sortedQuotes.join(','),
    });
    if (json is! List) {
      throw const FormatApiException('Expected a list of rates.');
    }
    return json
        .cast<Map<String, dynamic>>()
        .map(RateDto.fromJson)
        .toList(growable: false);
  }

  /// Every currency the API knows about, including crypto assets.
  Future<List<CurrencyDto>> currencies() async {
    final json = await _getJson('/v2/currencies', const {});
    if (json is! List) {
      throw const FormatApiException('Expected a list of currencies.');
    }
    return json
        .cast<Map<String, dynamic>>()
        .map(CurrencyDto.fromJson)
        .toList(growable: false);
  }

  Uri buildUri(String path, Map<String, String> query) {
    final basePath = _baseUri.path.endsWith('/')
        ? _baseUri.path.substring(0, _baseUri.path.length - 1)
        : _baseUri.path;
    return _baseUri.replace(
      path: '$basePath$path',
      queryParameters: query.isEmpty ? null : query,
    );
  }

  Future<Object?> _getJson(String path, Map<String, String> query) async {
    final uri = buildUri(path, query);
    final http.Response response;
    try {
      response = await _http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(timeout);
    } on TimeoutException {
      throw const NetworkException('The rates service did not answer in time.');
    } on SocketException catch (error) {
      throw NetworkException(error.message);
    } on http.ClientException catch (error) {
      throw NetworkException(error.message);
    }

    final Object? body;
    try {
      body = response.body.isEmpty ? null : jsonDecode(response.body);
    } on FormatException {
      throw FormatApiException(
        'Unreadable answer (HTTP ${response.statusCode}).',
      );
    }

    if (response.statusCode >= 400) {
      final message = body is Map && body['message'] is String
          ? body['message'] as String
          : 'HTTP ${response.statusCode}';
      throw ServerException(response.statusCode, message);
    }
    return body;
  }

  void close() => _http.close();
}
