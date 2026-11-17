import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/network/frankfurter_client.dart';
import 'core/storage/key_value_store.dart';
import 'features/trips/data/sample_data.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = AppConfig.fromEnvironment();
  final store = await SharedPreferencesStore.open();
  final sampleData = SampleData(store: store, loadAsset: rootBundle.loadString);
  await sampleData.seedIfFirstLaunch();

  runApp(
    TripWalletApp(
      dependencies: AppDependencies(
        config: config,
        store: store,
        client: FrankfurterClient(baseUrl: config.ratesApiUrl),
        sampleData: sampleData,
      ),
    ),
  );
}
