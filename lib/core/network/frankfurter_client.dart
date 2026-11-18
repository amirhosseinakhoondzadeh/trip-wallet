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
  }) async {
    final sortedQuotes = [...quotes]..sort();
    final json = await _getJson('/v2/rates', {
      'base': base,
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

  /// The rate from [base] to [quote] published for [date] (`yyyy-MM-dd`).
  ///
  /// When nothing was published for that day, for example on a weekend, the
  /// API answers with the rate of an earlier day; each row carries the date
  /// it is really for. Returns an empty list when the API has no rate.
  Future<List<RateDto>> ratesOn({
    required String date,
    required String base,
    required String quote,
  }) async {
    final Object? json;
    try {
      json = await _getJson('/v2/rates', {
        'date': date,
        'base': base,
        'quotes': quote,
      });
    } on ServerException catch (error) {
      if (error.statusCode == 404 || error.statusCode == 422) return const [];
      rethrow;
    }
    if (json is! List) {
      throw const FormatApiException('Expected a list of rates.');
    }
    try {
      return json
          .cast<Map<String, dynamic>>()
          .map(RateDto.fromJson)
          .toList(growable: false);
    } on TypeError {
      throw const FormatApiException('Unreadable rate in the answer.');
    }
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
