import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trip_wallet/app.dart';
import 'package:trip_wallet/core/config/app_config.dart';
import 'package:trip_wallet/core/network/frankfurter_client.dart';
import 'package:trip_wallet/core/storage/key_value_store.dart';
import 'package:trip_wallet/core/utils/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

/// Every rate is 0.0064 home units; requests for rates can be switched off.
class _RatesApi {
  bool offline = false;
  final List<Uri> rateRequests = [];

  MockClient get client => MockClient((request) async {
    if (request.url.path != '/v2/rates') {
      return http.Response('[]', 200);
    }
    rateRequests.add(request.url);
    if (offline) throw http.ClientException('offline', request.url);
    final base = request.url.queryParameters['base']!;
    final quote = request.url.queryParameters['quotes']!;
    return http.Response(
      jsonEncode([
        {'date': '2026-11-17', 'base': base, 'quote': quote, 'rate': 0.0064},
      ]),
      200,
    );
  });
}

Future<void> _pump(WidgetTester tester, _RatesApi api) async {
  final store = InMemoryKeyValueStore();
  final sampleData = sampleDataFor(store);
  await tester.runAsync(sampleData.restore);
  await tester.pumpWidget(
    TripWalletApp(
      dependencies: AppDependencies(
        config: const AppConfig(ratesApiUrl: 'http://replay.test'),
        store: store,
        client: FrankfurterClient(
          baseUrl: 'http://replay.test',
          httpClient: api.client,
        ),
        sampleData: sampleData,
        clock: FixedClock(testNow),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _leaveAndReturn(WidgetTester tester) async {
  final binding = tester.binding;
  binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
  await tester.pumpAndSettle();
  binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the total in the home currency', (tester) async {
    usePhoneSize(tester);
    final api = _RatesApi();
    await _pump(tester, api);
    await tester.tap(find.text('Tokyo and Kyoto'));
    await tester.pumpAndSettle();

    expect(find.text('Total in EUR'), findsOneWidget);
    expect(find.byKey(const Key('trip-total')), findsOneWidget);
    expect(find.byKey(const Key('trip-total-unavailable')), findsNothing);
  });

  testWidgets('shows no figure when a rate cannot be loaded, and loads it '
      'again when the app comes back', (tester) async {
    usePhoneSize(tester);
    final api = _RatesApi()..offline = true;
    await _pump(tester, api);
    await tester.tap(find.text('Tokyo and Kyoto'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('trip-total')), findsNothing);
    expect(find.byKey(const Key('trip-total-unavailable')), findsOneWidget);
    final before = api.rateRequests.length;

    api.offline = false;
    await _leaveAndReturn(tester);
    expect(api.rateRequests.length, greaterThan(before));
    expect(find.byKey(const Key('trip-total')), findsOneWidget);
    expect(find.byKey(const Key('trip-total-unavailable')), findsNothing);
  });

  testWidgets('coming back does not reload a figure that is on screen', (
    tester,
  ) async {
    usePhoneSize(tester);
    final api = _RatesApi();
    await _pump(tester, api);
    await tester.tap(find.text('Tokyo and Kyoto'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('trip-total')), findsOneWidget);
    final before = api.rateRequests.length;

    await _leaveAndReturn(tester);
    expect(api.rateRequests.length, before);
    expect(find.byKey(const Key('trip-total')), findsOneWidget);
  });

  testWidgets('the Try again button loads the figure', (tester) async {
    usePhoneSize(tester);
    final api = _RatesApi()..offline = true;
    await _pump(tester, api);
    await tester.tap(find.text('Tokyo and Kyoto'));
    await tester.pumpAndSettle();

    api.offline = false;
    await tester.tap(find.byKey(const Key('trip-total-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('trip-total')), findsOneWidget);
  });
}
