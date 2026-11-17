import 'dart:convert';

import '../../../core/storage/key_value_store.dart';
import '../../../core/storage/storage_keys.dart';
import '../domain/app_settings.dart';

class SettingsRepository {
  SettingsRepository(this._store);

  final KeyValueStore _store;

  AppSettings load() {
    final raw = _store.getString(StorageKeys.settings);
    if (raw == null) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return const AppSettings();
    }
  }

  Future<void> save(AppSettings settings) =>
      _store.setString(StorageKeys.settings, jsonEncode(settings.toJson()));
}
