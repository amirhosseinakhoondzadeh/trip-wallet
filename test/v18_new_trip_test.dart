// Independent follow-up to the recorded runs. Place in trip-wallet/test/.
// A measurement on each revision, separate from Claude's own test count.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/test_app.dart';

void main() {
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets(
      'measure New trip label contrast on ${platform.name}',
      (tester) async {
        usePhoneSize(tester);
        final display = tester.platformDispatcher;
        display.platformBrightnessTestValue = Brightness.light;
        display.textScaleFactorTestValue = 1;
        addTearDown(display.clearAllTestValues);
        await pumpTestApp(tester);
        final label = find.descendant(
          of: find.byKey(const Key('add-trip')),
          matching: find.text('New trip'),
        );
        expect(label.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        final check = CustomMinimumContrastGuideline(
          finder: label,
          minimumRatio: 4.5,
          tolerance: 0,
        );
        final result = await check.evaluate(tester);
        print('NEW_TRIP ${jsonEncode({
          'platform': platform.name,
          'mode': 'light',
          'textScale': 1,
          'minimum': 4.5,
          'passed': result.passed,
          if (!result.passed) 'details': result.reason,
        })}');
      },
      variant: TargetPlatformVariant.only(platform),
    );
  }
}
