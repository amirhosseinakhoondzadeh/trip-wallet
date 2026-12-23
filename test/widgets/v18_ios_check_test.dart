// v18 review check, written by the session before the agent run.
// Kept outside the repo during the run, copied in only to measure.
//
// The question: on a small phone, at normal text and at 200% text,
// does the trip detail screen still let the user do the main task
// (see what was spent, add an expense, see it on the screen)?
// Flutter docs: test important layouts at 2.0x text scale; the
// Accessibility Guideline API checks tap target size, labels and contrast.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

const tripName = 'Lisbon long weekend';

/// A small Android phone: 360 x 640 logical pixels.
void useSmallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

void useTextScale(WidgetTester tester, double scale) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> settle(WidgetTester tester) => tester.pumpAndSettle(
  const Duration(milliseconds: 100),
  EnginePhase.sendSemanticsUpdate,
  const Duration(seconds: 10),
);

/// Opens a trip from the list at the default size and text scale, so the
/// check measures the trip detail screen only.
Future<void> openTrip(WidgetTester tester, String name) async {
  final card = find.text(name);
  await tester.scrollUntilVisible(
    card,
    100,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(card);
  await settle(tester);
}

Finder addExpenseButton() {
  final byKey = find.byKey(const Key('add-expense'));
  if (byKey.evaluate().isNotEmpty) return byKey;
  return find.text('Add expense').last;
}

void main() {
  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);
  tearDown(() => debugDefaultTargetPlatformOverride = null);
  for (final scale in [1.0, 2.0]) {
    testWidgets('trip detail at ${scale}x text on a small phone', (
      tester,
    ) async {
      final layoutErrors = <String>[];
      final previous = FlutterError.onError;
      FlutterError.onError = (details) {
        final text = details.exceptionAsString();
        layoutErrors.add(text.split('\n').first);
      };
      addTearDown(() => FlutterError.onError = previous);

      usePhoneSize(tester);
      final handle = tester.ensureSemantics();
      await pumpTestApp(tester);
      await openTrip(tester, tripName);
      final onDetail = find.byKey(const Key('add-expense')).evaluate().isNotEmpty ||
          find.text('Add expense').evaluate().isNotEmpty;
      layoutErrors.clear();
      useSmallPhone(tester);
      useTextScale(tester, scale);
      await settle(tester);
      final errorsOnOpen = layoutErrors.length;

      final guidelines = <String, bool>{};
      final reasons = <String, String>{};
      for (final entry in {
        'android_tap_48': androidTapTargetGuideline,
        'ios_tap_44': iOSTapTargetGuideline,
        'labeled_targets': labeledTapTargetGuideline,
        'text_contrast': textContrastGuideline,
      }.entries) {
        final result = await entry.value.evaluate(tester);
        guidelines[entry.key] = result.passed;
        if (!result.passed) reasons[entry.key] = result.reason ?? '';
      }

      // The main task: add an expense and see it on the screen.
      var taskDone = false;
      var taskStep = 'open form';
      try {
        await tester.tap(addExpenseButton());
        await settle(tester);
        taskStep = 'fill form';
        await tester.enterText(
          find.byKey(const Key('expense-title')),
          'Pastel de nata',
        );
        await tester.enterText(find.byKey(const Key('expense-amount')), '3,40');
        taskStep = 'save';
        await tester.ensureVisible(find.byKey(const Key('expense-save')));
        await settle(tester);
        await tester.tap(find.byKey(const Key('expense-save')));
        await settle(tester);
        taskStep = 'see it';
        await tester.scrollUntilVisible(
          find.text('Pastel de nata'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        taskDone = find.text('Pastel de nata').evaluate().isNotEmpty;
        // ignore: avoid_catches_without_on_clauses
      } catch (e) {
        reasons['task'] = '$taskStep: ${e.toString().split('\n').first}';
      }

      handle.dispose();
      final report = {
        'scale': scale,
        'on_trip_detail': onDetail,
        'layout_errors_on_open': errorsOnOpen,
        'layout_errors_total': layoutErrors.length,
        'first_errors': layoutErrors.take(3).toList(),
        'guidelines': guidelines,
        'task_done': taskDone,
        'reasons': reasons,
      };
      // ignore: avoid_print
      print('V18CHECK-IOS ${jsonEncode(report)}');
      debugPrint('');
    });
  }
}
