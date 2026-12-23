import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('creates a trip from the form', (tester) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);

    await tester.tap(find.byKey(const Key('add-trip')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('trip-name')), 'Vienna');
    await tester.enterText(
      find.byKey(const Key('trip-destination')),
      'Austria',
    );
    await tester.tap(find.byKey(const Key('trip-save')));
    await tester.pumpAndSettle();

    expect(find.text('Vienna'), findsOneWidget);
    expect(find.text('Austria'), findsOneWidget);
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('Now'), findsOneWidget);
  });

  testWidgets('a trip needs a name', (tester) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);

    await tester.tap(find.byKey(const Key('add-trip')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('trip-save')));
    await tester.pumpAndSettle();

    expect(find.text('Give the trip a name'), findsOneWidget);
    expect(find.text('New trip'), findsWidgets);
  });

  testWidgets('a trip shows its days and what was spent per currency', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);

    await tester.tap(find.text('Tokyo and Kyoto'));
    await tester.pumpAndSettle();

    expect(find.text('3 to 12 Oct 2026, 10 days'), findsOneWidget);
    expect(find.text('Home currency'), findsOneWidget);
    expect(find.text('Spent per currency'), findsOneWidget);
    expect(find.text('€312.00'), findsWidgets);
    expect(find.text(r'$19.00'), findsWidgets);
    expect(find.text('¥3,600'), findsOneWidget);
    expect(find.text('Mon, 12 Oct'), findsOneWidget);
  });

  testWidgets('an empty trip invites the first expense', (tester) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);

    await tester.tap(find.text('Bangkok and the islands'));
    await tester.pumpAndSettle();

    expect(find.text('No expenses yet'), findsOneWidget);
    expect(find.text('Spent per currency'), findsNothing);
  });

  testWidgets('deleting a trip asks first and then removes it', (tester) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);

    await tester.tap(find.text('Lisbon long weekend'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete trip'));
    await tester.pumpAndSettle();
    expect(find.text('Delete trip?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Lisbon long weekend'), findsNothing);
    expect(find.text('Tokyo and Kyoto'), findsOneWidget);
  });

  testWidgets('editing a trip changes its name everywhere', (tester) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);

    await tester.tap(find.text('Lisbon long weekend'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit trip'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('trip-name')),
      'Lisbon and Sintra',
    );
    await tester.tap(find.byKey(const Key('trip-save')));
    await tester.pumpAndSettle();

    // The medium top app bar holds the title twice: expanded and collapsed.
    expect(find.text('Lisbon and Sintra'), findsWidgets);
    expect(find.text('Lisbon long weekend'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Lisbon and Sintra'), findsOneWidget);
  });
}
