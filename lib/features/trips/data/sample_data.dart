import 'dart:convert';

import '../../../core/storage/key_value_store.dart';
import '../../../core/storage/storage_keys.dart';

/// Loads the example trips that ship with the app.
///
/// On the first launch the store is filled from the bundled JSON so the app
/// has something to show. [restore] puts the example trips back on request
/// and replaces whatever trips are stored.
class SampleData {
  SampleData({required this._store, required this.loadAsset});

  static const assetPath = 'assets/sample/trips.json';

  final KeyValueStore _store;

  /// Reads a bundled text asset, `rootBundle.loadString` in the app.
  final Future<String> Function(String path) loadAsset;

  Future<bool> seedIfFirstLaunch() async {
    if (_store.getString(StorageKeys.seeded) != null) return false;
    await restore();
    return true;
  }

  Future<void> restore() async {
    final decoded =
        jsonDecode(await loadAsset(assetPath)) as Map<String, dynamic>;
    await _store.setString(StorageKeys.trips, jsonEncode(decoded['trips']));
    await _store.setString(
      StorageKeys.expenses,
      jsonEncode(decoded['expenses']),
    );
    await _store.setString(StorageKeys.seeded, 'yes');
  }
}
