import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

Future<void> openTrip(WidgetTester tester, String name) async {
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('adds an expense to an empty trip', (tester) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);
    await openTrip(tester, 'Bangkok and the islands');

    await tester.tap(find.byKey(const Key('add-expense')));
    await tester.pumpAndSettle();
    expect(find.text('14 Jan 2027'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('expense-title')),
      'Airport taxi',
    );
    await tester.enterText(find.byKey(const Key('expense-amount')), '35,50');
    await tester.tap(find.byKey(const ValueKey('category-transport')));
    await tester.tap(find.byKey(const Key('expense-save')));
    await tester.pumpAndSettle();

    expect(find.text('Airport taxi'), findsOneWidget);
    expect(find.text('€35.50'), findsWidgets);
    expect(find.text('No expenses yet'), findsNothing);
    expect(find.text('Thu, 14 Jan'), findsOneWidget);
  });

  testWidgets('picks another currency for an expense', (tester) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);
    await openTrip(tester, 'Bangkok and the islands');

    await tester.tap(find.byKey(const Key('add-expense')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('expense-currency')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'baht');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('currency-THB')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('expense-title')), 'Pad thai');
    await tester.enterText(find.byKey(const Key('expense-amount')), '80');
    await tester.tap(find.byKey(const Key('expense-save')));
    await tester.pumpAndSettle();

    expect(find.text('฿80.00'), findsWidgets);
  });

  testWidgets('rejects decimals for a currency that has none', (tester) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);
    await openTrip(tester, 'Tokyo and Kyoto');

    await tester.tap(find.byKey(const Key('add-expense')));
    await tester.pumpAndSettle();
    // The last expense of this trip was paid in yen.
    await tester.enterText(find.byKey(const Key('expense-title')), 'Coffee');
    await tester.enterText(find.byKey(const Key('expense-amount')), '450.5');
    await tester.tap(find.byKey(const Key('expense-save')));
    await tester.pumpAndSettle();

    expect(find.text('JPY has no decimal places'), findsOneWidget);
  });

  testWidgets('requires a title and an amount', (tester) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);
    await openTrip(tester, 'Bangkok and the islands');

    await tester.tap(find.byKey(const Key('add-expense')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('expense-save')));
    await tester.pumpAndSettle();

    expect(find.text('Give the expense a name'), findsOneWidget);
    expect(find.text('Enter an amount'), findsOneWidget);
  });

  testWidgets('edits an expense with its values filled in', (tester) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);
    await openTrip(tester, 'Lisbon long weekend');

    await tester.tap(find.text('Taxi to the airport'));
    await tester.pumpAndSettle();
    expect(find.text('Edit expense'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '17.20'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('expense-amount')), '19.80');
    await tester.tap(find.byKey(const Key('expense-save')));
    await tester.pumpAndSettle();

    expect(find.text('€19.80'), findsOneWidget);
    expect(find.text('€17.20'), findsNothing);
  });

  testWidgets('swiping an expense away deletes it after a confirm', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);
    await openTrip(tester, 'Lisbon long weekend');

    await tester.drag(find.text('Taxi to the airport'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Delete expense?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Taxi to the airport'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('8 expenses'), findsOneWidget);
  });
}
