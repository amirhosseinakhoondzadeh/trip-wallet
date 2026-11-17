import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:trip_wallet/main.dart' as app;

/// Walks the real app on a device or simulator against the configured rates
/// API and saves a screenshot of each main screen.
///
///     flutter drive --driver=test_driver/integration_test.dart \
///       --target=integration_test/app_walkthrough_test.dart
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finder, findsWidgets);
  }

  testWidgets('trips, a trip, rates and settings render with data', (
    tester,
  ) async {
    await app.main();
    await waitFor(tester, find.text('Tokyo and Kyoto'));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('01-trips');

    await tester.tap(find.text('Tokyo and Kyoto'));
    await waitFor(tester, find.text('Spent per currency'));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('02-trip');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rates'));
    await waitFor(tester, find.textContaining('Reference rates of'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 EUR = '), findsWidgets);
    await binding.takeScreenshot('03-rates');

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Source: '), findsOneWidget);
    await binding.takeScreenshot('04-settings');
  });
}
