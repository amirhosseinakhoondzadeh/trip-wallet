import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/dated_api.dart';
import '../helpers/test_app.dart';

Future<void> background(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
  await tester.pump();
}

Future<void> foreground(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the trip total in the home currency', (tester) async {
    usePhoneSize(tester);
    final api = DatedApi(rates: {'JPY': 0.006, 'USD': 0.9});
    await pumpTestApp(tester, api: api);

    await tester.tap(find.text('Tokyo and Kyoto'));
    await tester.pumpAndSettle();

    expect(find.text('Total in EUR'), findsOneWidget);
    // 178,900 JPY at 0.006 + 19.00 USD at 0.9 + 312.00 EUR.
    expect(find.byKey(const Key('trip-total')), findsOneWidget);
    expect(find.text('€1,402.50'), findsOneWidget);
    // One request for each currency and day, none for the home currency.
    expect(api.dated.every((u) => u.queryParameters['base'] != 'EUR'), isTrue);
    final asked = api.dated.map((u) => u.toString()).toSet();
    expect(asked.length, api.dated.length);
  });

  testWidgets('shows no figure when a currency has no rate', (tester) async {
    usePhoneSize(tester);
    final api = DatedApi(rates: {'JPY': 0.006});
    await pumpTestApp(tester, api: api);

    await tester.tap(find.text('Tokyo and Kyoto'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('trip-total')), findsNothing);
    expect(find.byKey(const Key('trip-total-failed')), findsOneWidget);
  });

  testWidgets('coming back loads a missing figure, without a tap', (
    tester,
  ) async {
    usePhoneSize(tester);
    final api = DatedApi(rates: {'JPY': 0.006, 'USD': 0.9})..offline = true;
    await pumpTestApp(tester, api: api);
    await tester.tap(find.text('Tokyo and Kyoto'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('trip-total-failed')), findsOneWidget);

    api.offline = false;
    await background(tester);
    await foreground(tester);

    expect(find.text('€1,402.50'), findsOneWidget);
    expect(find.byKey(const Key('trip-total-failed')), findsNothing);
  });

  testWidgets('coming back with the figure shown does not load it again', (
    tester,
  ) async {
    usePhoneSize(tester);
    final api = DatedApi(rates: {'JPY': 0.006, 'USD': 0.9});
    await pumpTestApp(tester, api: api);
    await tester.tap(find.text('Tokyo and Kyoto'));
    await tester.pumpAndSettle();
    final before = api.requests.length;

    await background(tester);
    await foreground(tester);

    expect(api.requests.length, before);
    expect(find.text('€1,402.50'), findsOneWidget);
  });
}
