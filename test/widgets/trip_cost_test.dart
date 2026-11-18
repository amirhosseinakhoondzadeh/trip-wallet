import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/dated_rates_api.dart';
import '../helpers/test_app.dart';

void main() {
  // The Tokyo trip: JPY on many days, 19.00 USD on 2026-10-05 and 312.00 EUR.
  Map<String, Map<String, double>> rates({bool withUsd = true}) => {
    'JPY>EUR': {'2026-10-02': 0.0060, '2026-10-05': 0.0050},
    if (withUsd) 'USD>EUR': {'2026-10-05': 0.9},
  };

  Text total(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('trip-cost-total')));

  testWidgets('shows the trip total in the home currency', (tester) async {
    usePhoneSize(tester);
    await pumpTestApp(tester, api: DatedRatesApi(rates()));

    await tester.tap(find.text('Tokyo and Kyoto'));
    await tester.pumpAndSettle();

    expect(find.text('Total in EUR'), findsOneWidget);
    expect(total(tester).data, startsWith('€'));
    expect(find.byKey(const Key('trip-cost-unavailable')), findsNothing);
  });

  testWidgets('shows no figure when one currency has no rate', (tester) async {
    usePhoneSize(tester);
    await pumpTestApp(tester, api: DatedRatesApi(rates(withUsd: false)));

    await tester.tap(find.text('Tokyo and Kyoto'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('trip-cost-unavailable')), findsOneWidget);
    expect(find.byKey(const Key('trip-cost-total')), findsNothing);
  });

  testWidgets('shows no figure when the connection is down, then retries', (
    tester,
  ) async {
    usePhoneSize(tester);
    final api = DatedRatesApi(rates())..offline = true;
    await pumpTestApp(tester, api: api);

    await tester.tap(find.text('Tokyo and Kyoto'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('trip-cost-unavailable')), findsOneWidget);
    expect(find.byKey(const Key('trip-cost-total')), findsNothing);

    api.offline = false;
    await tester.tap(find.byKey(const Key('trip-cost-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('trip-cost-total')), findsOneWidget);
  });

  testWidgets('a trip in its own currency needs no rates', (tester) async {
    usePhoneSize(tester);
    final api = DatedRatesApi(const {});
    await pumpTestApp(tester, api: api);

    await tester.tap(find.text('Lisbon long weekend'));
    await tester.pumpAndSettle();

    // 1.85 + 387.00 + 9.60 + 3.10 + 54.30 + 8.80 + 40.00 + 23.75 + 17.20
    expect(total(tester).data, '€545.60');
    expect(
      api.requests.where((u) => u.queryParameters.containsKey('date')),
      isEmpty,
    );
  });
}
