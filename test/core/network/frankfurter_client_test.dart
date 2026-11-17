import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trip_wallet/core/network/api_exception.dart';
import 'package:trip_wallet/core/network/frankfurter_client.dart';

import '../../helpers/fake_api.dart';

void main() {
  group('FrankfurterClient', () {
    test('asks for latest rates with sorted quotes', () async {
      final api = RecordedApi();
      final rows = await api.frankfurter().latestRates(
        base: 'EUR',
        quotes: ['USD', 'GBP', 'JPY', 'THB', 'CHF'],
      );

      expect(api.requests.single.path, '/v2/rates');
      expect(api.requests.single.queryParameters, {
        'base': 'EUR',
        'quotes': 'CHF,GBP,JPY,THB,USD',
      });
      expect(rows.map((r) => r.quote), ['CHF', 'GBP', 'JPY', 'THB', 'USD']);
      expect(rows.first.date, '2026-11-17');
      expect(rows.firstWhere((r) => r.quote == 'JPY').rate, 175.72);
    });

    test('reads the currency list', () async {
      final rows = await RecordedApi().frankfurter().currencies();
      final euro = rows.firstWhere((r) => r.code == 'EUR');
      expect(euro.name, 'Euro');
      expect(euro.type, 'currency');
      expect(rows.any((r) => r.type == 'crypto'), isTrue);
    });

    test('keeps a path prefix in the base URL', () {
      final client = FrankfurterClient(baseUrl: 'http://host:8787/api/');
      expect(
        client.buildUri('/v2/rates', {'base': 'EUR'}).toString(),
        'http://host:8787/api/v2/rates?base=EUR',
      );
    });

    test(
      'turns an error answer into a ServerException with its message',
      () async {
        final api = RecordedApi(failWith: 422);
        await expectLater(
          api.frankfurter().latestRates(base: 'EUR', quotes: ['USD']),
          throwsA(
            isA<ServerException>()
                .having((e) => e.statusCode, 'statusCode', 422)
                .having((e) => e.message, 'message', 'failing on purpose'),
          ),
        );
      },
    );

    test('turns a lost connection into a NetworkException', () async {
      final api = RecordedApi()..offline = true;
      await expectLater(
        api.frankfurter().latestRates(base: 'EUR', quotes: ['USD']),
        throwsA(isA<NetworkException>()),
      );
    });

    test('turns a slow answer into a NetworkException', () async {
      final client = FrankfurterClient(
        baseUrl: 'http://slow.test',
        timeout: const Duration(milliseconds: 10),
        httpClient: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          return http.Response('[]', 200);
        }),
      );
      await expectLater(client.currencies(), throwsA(isA<NetworkException>()));
    });

    test('rejects a body that is not JSON', () async {
      final client = FrankfurterClient(
        baseUrl: 'http://broken.test',
        httpClient: MockClient((_) async => http.Response('<html>', 200)),
      );
      await expectLater(
        client.currencies(),
        throwsA(isA<FormatApiException>()),
      );
    });

    test('rejects JSON of the wrong shape', () async {
      final client = FrankfurterClient(
        baseUrl: 'http://broken.test',
        httpClient: MockClient((_) async => http.Response('{"rates":{}}', 200)),
      );
      await expectLater(
        client.latestRates(base: 'EUR', quotes: ['USD']),
        throwsA(isA<FormatApiException>()),
      );
    });
  });
}
