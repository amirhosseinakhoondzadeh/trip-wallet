import 'dart:convert';

import 'key_value_store.dart';

/// Reads and writes a list of JSON objects under one key.
class JsonListStore {
  const JsonListStore(this._store, this.key);

  final KeyValueStore _store;
  final String key;

  List<Map<String, dynamic>> read() {
    final raw = _store.getString(key);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw FormatException('Stored value under "$key" is not a list');
    }
    return decoded.cast<Map<String, dynamic>>();
  }

  Future<void> write(List<Map<String, dynamic>> items) =>
      _store.setString(key, jsonEncode(items));
}
