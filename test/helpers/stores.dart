import 'dart:convert';

import 'package:sudoku/services/key_value_store.dart';
import 'package:sudoku/services/storage_keys.dart';

/// A memory store that counts writes.
final class CountingStore implements KeyValueStore {
  final MemoryKeyValueStore inner = MemoryKeyValueStore();
  int writes = 0;

  Map<String, String> get values => inner.values;

  @override
  String? read(String key) => inner.read(key);

  @override
  Future<void> write(String key, String value) {
    writes++;
    return inner.write(key, value);
  }

  @override
  Future<void> delete(String key) => inner.delete(key);
}

/// The saved game in [values], decoded, or `null`.
Map<String, Object?>? savedGameJson(Map<String, String> values) {
  final raw = values[StorageKeys.savedGame];
  return raw == null ? null : jsonDecode(raw) as Map<String, Object?>;
}
