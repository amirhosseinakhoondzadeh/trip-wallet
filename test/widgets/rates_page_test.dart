import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_api.dart';
import '../helpers/test_app.dart';

Future<void> openRates(WidgetTester tester) async {
  await tester.tap(find.text('Rates'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('converts the amount into every listed currency', (tester) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);
    await openRates(tester);

    expect(find.text(r'$110.14'), findsOneWidget);
    expect(find.text('¥17,572'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('converter-amount')), '20');
    await tester.pumpAndSettle();
    expect(find.text(r'$22.03'), findsOneWidget);
    expect(find.text('¥3,514'), findsOneWidget);
  });

  testWidgets('says so when the converter text is not an amount', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);
    await openRates(tester);

    await tester.enterText(find.byKey(const Key('converter-amount')), 'ten');
    await tester.pumpAndSettle();

    expect(find.text('Enter an amount, for example 100'), findsOneWidget);
    expect(find.text('1 EUR = 175.72 JPY'), findsOneWidget);
  });

  testWidgets('offers Try again when rates cannot load, and it works', (
    tester,
  ) async {
    usePhoneSize(tester);
    final api = RecordedApi()..offline = true;
    await pumpTestApp(tester, api: api);
    await openRates(tester);

    expect(find.text('Try again'), findsOneWidget);
    expect(
      find.text('Could not reach the rates service. Check your connection.'),
      findsOneWidget,
    );

    api.offline = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Try again'), findsNothing);
    expect(find.text('Reference rates of 17 Nov 2026'), findsOneWidget);
  });

  Future<void> pullToRefresh(WidgetTester tester) async {
    await tester.fling(find.byType(ListView).first, const Offset(0, 400), 1000);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  /// Runs the app online once, so it saves rates, then starts it again
  /// on the same storage with no connection and opens the Rates tab.
  Future<RecordedApi> restartOffline(WidgetTester tester) async {
    final first = await pumpTestApp(tester);
    await openRates(tester);
    // Tear the first app down so the second starts with fresh blocs.
    await tester.pumpWidget(const SizedBox.shrink());
    final offline = RecordedApi()..offline = true;
    await pumpTestApp(tester, api: offline, store: first.store);
    await openRates(tester);
    return offline;
  }

  testWidgets('shows saved rates and converts with them when offline', (
    tester,
  ) async {
    usePhoneSize(tester);
    final offline = await restartOffline(tester);

    expect(offline.requests, isNotEmpty);
    expect(find.text('Try again'), findsNothing);
    expect(find.byKey(const Key('rates-saved-notice')), findsOneWidget);
    expect(find.text('Reference rates of 17 Nov 2026'), findsOneWidget);
    expect(find.text(r'$110.14', skipOffstage: false), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    await tester.enterText(find.byKey(const Key('converter-amount')), '20');
    await tester.pumpAndSettle();
    expect(find.text(r'$22.03', skipOffstage: false), findsOneWidget);
    expect(find.text('¥3,514'), findsOneWidget);
  });

  testWidgets('drops the saved-rates notice once a refresh works', (
    tester,
  ) async {
    usePhoneSize(tester);
    final offline = await restartOffline(tester);

    offline.offline = false;
    await pullToRefresh(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('rates-saved-notice')), findsNothing);
    expect(find.text(r'$110.14'), findsOneWidget);
  });

  testWidgets('pull to refresh stops spinning when the rates did not change', (
    tester,
  ) async {
    usePhoneSize(tester);
    final app = await pumpTestApp(tester);
    await openRates(tester);
    final before = app.api.requests.length;

    await pullToRefresh(tester);

    expect(app.api.requests.length, before + 1);
    expect(find.byType(RefreshProgressIndicator), findsNothing);
    expect(find.text('Reference rates of 17 Nov 2026'), findsOneWidget);
  });

  testWidgets('pull to refresh stops spinning when it fails twice in a row', (
    tester,
  ) async {
    usePhoneSize(tester);
    final app = await pumpTestApp(tester);
    await openRates(tester);

    app.api.offline = true;
    await pullToRefresh(tester);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await pullToRefresh(tester);

    expect(find.byType(RefreshProgressIndicator), findsNothing);
    expect(find.text('Reference rates of 17 Nov 2026'), findsOneWidget);
  });

  testWidgets('a new home currency reloads the rates for that base', (
    tester,
  ) async {
    usePhoneSize(tester);
    final app = await pumpTestApp(tester);
    await openRates(tester);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-home-currency')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'USD');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('currency-USD')));
    await tester.pumpAndSettle();

    await openRates(tester);
    expect(app.api.requests.last.queryParameters['base'], 'USD');
    expect(find.text('1 USD = 0.908 EUR'), findsOneWidget);
  });
}
