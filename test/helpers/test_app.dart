import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trip_wallet/app.dart';
import 'package:trip_wallet/core/config/app_config.dart';
import 'package:trip_wallet/core/storage/key_value_store.dart';
import 'package:trip_wallet/core/utils/clock.dart';
import 'package:trip_wallet/features/trips/data/sample_data.dart';

import 'fake_api.dart';

/// 17 November 2026, a Tuesday, at noon.
final testNow = DateTime(2026, 11, 17, 12);

SampleData sampleDataFor(KeyValueStore store) =>
    SampleData(store: store, loadAsset: (path) => File(path).readAsString());

/// Pumps the whole app with the example trips, a recorded API and a fixed
/// clock. Pass the [store] of an earlier run to start the app again with
/// what that run saved.
Future<({InMemoryKeyValueStore store, RecordedApi api})> pumpTestApp(
  WidgetTester tester, {
  bool withSamples = true,
  RecordedApi? api,
  InMemoryKeyValueStore? store,
}) async {
  store ??= InMemoryKeyValueStore();
  final recorded = api ?? RecordedApi();
  final sampleData = sampleDataFor(store);
  if (withSamples) {
    await tester.runAsync(sampleData.restore);
  }
  await tester.pumpWidget(
    TripWalletApp(
      dependencies: AppDependencies(
        config: const AppConfig(ratesApiUrl: 'http://replay.test'),
        store: store,
        client: recorded.frankfurter(),
        sampleData: sampleData,
        clock: FixedClock(testNow),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (store: store, api: recorded);
}

/// Makes the test surface phone sized so long lists behave as on a device.
void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2280);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
}
