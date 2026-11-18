import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fake_api.dart';

/// Answers `/v2/rates?date=...` the way Frankfurter does: from a table of
/// published rates, and with the newest earlier publication when nothing
/// was published on the day asked for (weekends).
///
/// Rates are keyed "BASE>QUOTE" and then by publication date.
class DatedRatesApi extends RecordedApi {
  DatedRatesApi(this.published);

  final Map<String, Map<String, double>> published;

  @override
  MockClient get client => MockClient((request) async {
    requests.add(request.url);
    if (offline) throw http.ClientException('offline', request.url);
    if (failWith != null) {
      return http.Response('{"message":"failing on purpose"}', failWith!);
    }
    final query = request.url.queryParameters;
    final date = query['date'];
    final base = query['base'];
    final quotes = (query['quotes'] ?? '').split(',');
    if (request.url.path != '/v2/rates' || date == null || base == null) {
      return http.Response('{"message":"not found"}', 404);
    }
    final rows = <Map<String, Object>>[];
    for (final quote in quotes) {
      final byDate = published['$base>$quote'];
      if (byDate == null) continue;
      final days = byDate.keys.where((d) => d.compareTo(date) <= 0).toList()
        ..sort();
      if (days.isEmpty) continue;
      rows.add({
        'date': days.last,
        'base': base,
        'quote': quote,
        'rate': byDate[days.last]!,
      });
    }
    return http.Response(
      jsonEncode(rows),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
}
