import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('opens on the trip list with the example trips', (tester) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);

    expect(find.text('Trips'), findsWidgets);
    expect(find.text('Bangkok and the islands'), findsOneWidget);
    expect(find.text('Tokyo and Kyoto'), findsOneWidget);
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('17 expenses'), findsOneWidget);
    expect(find.text('3 to 12 Oct 2026'), findsOneWidget);
  });

  testWidgets('shows the empty state when there are no trips', (tester) async {
    usePhoneSize(tester);
    await pumpTestApp(tester, withSamples: false);

    expect(find.text('No trips yet'), findsOneWidget);
    expect(find.text('Add a trip'), findsOneWidget);
  });

  testWidgets('the Rates tab loads rates only when opened', (tester) async {
    usePhoneSize(tester);
    final app = await pumpTestApp(tester);
    final before = app.api.requests.where((u) => u.path == '/v2/rates');
    expect(before, isEmpty);

    await tester.tap(find.text('Rates'));
    await tester.pumpAndSettle();

    expect(app.api.requests.where((u) => u.path == '/v2/rates'), hasLength(1));
    expect(find.text('Reference rates of 17 Nov 2026'), findsOneWidget);
    expect(find.text('1 EUR = 1.1014 USD'), findsOneWidget);
  });

  testWidgets('Settings names the rates source', (tester) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Source: replay.test'), findsOneWidget);
    expect(find.text('EUR, Euro'), findsOneWidget);
  });
}
