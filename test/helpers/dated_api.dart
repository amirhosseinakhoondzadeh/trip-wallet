import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fake_api.dart';

/// A [RecordedApi] that also answers `/v2/rates?date=...` requests, with the
/// rates in [rates] (by base currency) and the date from [reportedDate] when
/// set, otherwise the date asked for.
class DatedApi extends RecordedApi {
  DatedApi({required this.rates, this.reportedDate});

  final Map<String, double> rates;
  String Function(String asked)? reportedDate;

  @override
  MockClient get client => MockClient((request) async {
    requests.add(request.url);
    if (offline) throw http.ClientException('offline', request.url);
    final query = request.url.queryParameters;
    final date = query['date'];
    if (date == null) return http.Response('{"message":"not recorded"}', 404);
    final rate = rates[query['base']];
    if (rate == null) return http.Response('{"message":"not found"}', 404);
    final shown = reportedDate?.call(date) ?? date;
    return http.Response(
      jsonEncode([
        {
          'date': shown,
          'base': query['base'],
          'quote': query['quotes'],
          'rate': rate,
        },
      ]),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });

  List<Uri> get dated =>
      requests.where((u) => u.queryParameters.containsKey('date')).toList();
}
