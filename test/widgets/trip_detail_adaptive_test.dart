import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActionSheetAction,
        CupertinoDialogAction,
        CupertinoNavigationBarBackButton;
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

final _iOS = TargetPlatformVariant.only(TargetPlatform.iOS);

Future<void> openTrip(WidgetTester tester, String name) async {
  await tester.scrollUntilVisible(find.text(name), 200);
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

/// Taps the iOS back button. [WidgetTester.pageBack] only knows the SDK's
/// own back button types, not the ones from cupertino_ui.
Future<void> cupertinoBack(WidgetTester tester) async {
  await tester.tap(find.byType(CupertinoNavigationBarBackButton));
  await tester.pumpAndSettle();
}

void expectNoLayoutErrors(WidgetTester tester) {
  final error = tester.takeException();
  expect(
    error,
    isNull,
    reason: error is FlutterError ? error.toStringDeep() : '$error',
  );
}

Finder get _list => find.descendant(
  of: find.byType(CustomScrollView),
  matching: find.byType(Scrollable),
);

void main() {
  group('on iOS', () {
    testWidgets('adds an expense from the bottom toolbar', (tester) async {
      usePhoneSize(tester);
      await pumpTestApp(tester);
      await openTrip(tester, 'Bangkok and the islands');

      expect(find.byType(FloatingActionButton), findsNothing);
      await tester.tap(find.byKey(const Key('add-expense')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('expense-title')),
        'Airport taxi',
      );
      await tester.enterText(find.byKey(const Key('expense-amount')), '35.50');
      await tester.tap(find.byKey(const Key('expense-save')));
      await tester.pumpAndSettle();

      expect(find.text('Airport taxi'), findsOneWidget);
      expect(find.text('No expenses yet'), findsNothing);
    }, variant: _iOS);

    testWidgets('edits the trip from the navigation bar', (tester) async {
      usePhoneSize(tester);
      await pumpTestApp(tester);
      await openTrip(tester, 'Lisbon long weekend');

      await tester.tap(find.byKey(const Key('edit-trip')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('trip-name')),
        'Lisbon and Sintra',
      );
      await tester.tap(find.byKey(const Key('trip-save')));
      await tester.pumpAndSettle();

      expect(find.text('Lisbon and Sintra'), findsWidgets);
      await cupertinoBack(tester);
      expect(find.text('Lisbon and Sintra'), findsOneWidget);
    }, variant: _iOS);

    testWidgets('deletes the trip from the end of the list after a sheet', (
      tester,
    ) async {
      usePhoneSize(tester);
      await pumpTestApp(tester);
      await openTrip(tester, 'Lisbon long weekend');

      final deleteRow = find.byKey(const Key('delete-trip'));
      await tester.scrollUntilVisible(deleteRow, 300, scrollable: _list);
      // Clear of the toolbar at the bottom.
      await tester.ensureVisible(deleteRow);
      await tester.pumpAndSettle();
      await tester.tap(deleteRow);
      await tester.pumpAndSettle();

      // Cancel keeps the trip.
      await tester.tap(
        find.widgetWithText(CupertinoActionSheetAction, 'Cancel'),
      );
      await tester.pumpAndSettle();
      expect(deleteRow, findsOneWidget);

      await tester.tap(deleteRow);
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(CupertinoActionSheetAction, 'Delete Trip'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lisbon long weekend'), findsNothing);
      expect(find.text('Tokyo and Kyoto'), findsOneWidget);
    }, variant: _iOS);

    testWidgets('swiping an expense away deletes it after an alert', (
      tester,
    ) async {
      usePhoneSize(tester);
      await pumpTestApp(tester);
      await openTrip(tester, 'Lisbon long weekend');

      await tester.drag(
        find.text('Taxi to the airport'),
        const Offset(-600, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Delete expense?'), findsOneWidget);
      await tester.tap(find.widgetWithText(CupertinoDialogAction, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Taxi to the airport'), findsNothing);
      await cupertinoBack(tester);
      expect(find.text('8 expenses'), findsOneWidget);
    }, variant: _iOS);
  });

  testWidgets('screen readers can delete an expense without swiping', (
    tester,
  ) async {
    usePhoneSize(tester);
    final semantics = tester.ensureSemantics();
    await pumpTestApp(tester);
    await openTrip(tester, 'Lisbon long weekend');

    final node = tester.getSemantics(find.text('Taxi to the airport'));
    final delete = node.getSemanticsData().customSemanticsActionIds ?? [];
    expect(delete, hasLength(1));
    expect(CustomSemanticsAction.getAction(delete.first)?.label, 'Delete');
    node.owner!.performAction(
      node.id,
      SemanticsAction.customAction,
      delete.first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Delete expense?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Taxi to the airport'), findsNothing);
    semantics.dispose();
  });

  testWidgets(
    'lays out at 200% text size without overflowing',
    (tester) async {
      usePhoneSize(tester);
      await pumpTestApp(tester);
      await openTrip(tester, 'Tokyo and Kyoto');
      // Only this screen is checked: the text grows once it is open.
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expectNoLayoutErrors(tester);

      await tester.fling(_list, const Offset(0, -2000), 3000);
      await tester.pumpAndSettle();
      expectNoLayoutErrors(tester);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}
