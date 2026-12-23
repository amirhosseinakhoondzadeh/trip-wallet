import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoActionSheetAction, CupertinoDialogAction;
import 'package:flutter/rendering.dart' show RenderParagraph;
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

/// Taps the screen's own iOS back button, which [WidgetTester.pageBack]
/// does not know.
Future<void> cupertinoBack(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('back')));
  await tester.pumpAndSettle();
}

/// Every text on screen that was cut short with an ellipsis or a line limit.
List<String> cutTexts(WidgetTester tester) => [
  for (final element in find.byType(RichText).evaluate())
    if ((element.renderObject! as RenderParagraph).didExceedMaxLines)
      (element.widget as RichText).text.toPlainText(),
];

final _phones = TargetPlatformVariant({
  TargetPlatform.android,
  TargetPlatform.iOS,
});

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

  for (final scale in [2.0, 3.1]) {
    testWidgets(
      'at ${(scale * 100).round()}% text nothing overflows or is cut',
      (tester) async {
        usePhoneSize(tester);
        await pumpTestApp(tester);
        await openTrip(tester, 'Lisbon long weekend');
        // Only this screen is checked: the text grows once it is open.
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();

        // Walk down the whole list, checking each screenful.
        final cut = <String>{};
        for (var i = 0; i < 30; i++) {
          expectNoLayoutErrors(tester);
          cut.addAll(cutTexts(tester));
          final position = tester.state<ScrollableState>(_list.first).position;
          if (position.pixels >= position.maxScrollExtent) break;
          await tester.drag(_list.first, const Offset(0, -400));
          await tester.pumpAndSettle();
        }
        expect(cut, isEmpty, reason: 'Cut short: $cut');
      },
      variant: _phones,
    );
  }

  testWidgets('the iOS Add Expense label grows with the text size', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);
    await openTrip(tester, 'Lisbon long weekend');
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();

    // Neither the toolbar nor the navigation bar caps the text size.
    for (final text in ['Add Expense', 'Edit']) {
      final label = tester.renderObject<RenderParagraph>(find.text(text));
      expect(label.textScaler.scale(10), 20, reason: text);
      expect(label.didExceedMaxLines, isFalse, reason: text);
    }
  }, variant: _iOS);

  testWidgets('the iOS screen draws no CupertinoIcons glyphs', (tester) async {
    usePhoneSize(tester);
    await pumpTestApp(tester);
    await openTrip(tester, 'Lisbon long weekend');

    // The app does not bundle the CupertinoIcons font: such glyphs would
    // show as "?" boxes.
    final cupertinoGlyphs = find.byWidgetPredicate(
      (widget) => widget is Icon && widget.icon?.fontFamily == 'CupertinoIcons',
    );
    expect(cupertinoGlyphs, findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('back')),
        matching: find.byIcon(Icons.arrow_back_ios_new_rounded),
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Back to Trips'), findsOneWidget);

    await cupertinoBack(tester);
    expect(find.byKey(const Key('add-trip')), findsOneWidget);
  }, variant: _iOS);

  for (final dark in [false, true]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('text contrast passes, ${dark ? 'dark' : 'light'}, '
          '${(scale * 100).round()}% text', (tester) async {
        usePhoneSize(tester);
        tester.platformDispatcher.platformBrightnessTestValue = dark
            ? Brightness.dark
            : Brightness.light;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await pumpTestApp(tester);
        await openTrip(tester, 'Lisbon long weekend');
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }, variant: _phones);
    }
  }

  testWidgets('at 200% text the Android FAB stays on a 360 dp screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpTestApp(tester);
    await openTrip(tester, 'Lisbon long weekend');
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expectNoLayoutErrors(tester);

    final fab = tester.getRect(find.byKey(const Key('add-expense')));
    expect(fab.left, greaterThanOrEqualTo(16));
    expect(fab.right, lessThanOrEqualTo(360 - 16));
    expect(cutTexts(tester), isNot(contains('Add expense')));

    await tester.tap(find.byKey(const Key('add-expense')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('expense-save')), findsOneWidget);
  });
}
