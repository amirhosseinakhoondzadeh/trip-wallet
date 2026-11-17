import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trip_wallet/core/network/frankfurter_client.dart';

/// Answers requests from the recordings in tool/recordings, like the replay
/// server does. Counts requests per path.
class RecordedApi {
  RecordedApi({this.failWith});

  /// When set, every request answers with this status code.
  int? failWith;

  /// When set, every request throws a connection error.
  bool offline = false;

  final List<Uri> requests = [];

  static final Map<String, dynamic> _index =
      (jsonDecode(File('tool/recordings/index.json').readAsStringSync())
              as Map<String, dynamic>)['requests']
          as Map<String, dynamic>;

  static String keyFor(Uri uri) {
    final params = uri.queryParameters.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final query = params.map((e) => '${e.key}=${e.value}').join('&');
    return 'GET ${uri.path}${query.isEmpty ? '' : '?$query'}';
  }

  MockClient get client => MockClient((request) async {
    requests.add(request.url);
    if (offline) throw http.ClientException('offline', request.url);
    if (failWith != null) {
      return http.Response(
        jsonEncode({'status': failWith, 'message': 'failing on purpose'}),
        failWith!,
      );
    }
    final entry = _index[keyFor(request.url)] as Map<String, dynamic>?;
    if (entry == null) {
      return http.Response('{"status":404,"message":"not recorded"}', 404);
    }
    final body = File('tool/recordings/${entry['file']}').readAsBytesSync();
    return http.Response.bytes(
      body,
      entry['status'] as int,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });

  FrankfurterClient frankfurter() =>
      FrankfurterClient(baseUrl: 'http://replay.test', httpClient: client);
}
