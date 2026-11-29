/// Persistent string storage behind a small interface, so features can be
/// tested without a platform.
abstract interface class KeyValueStore {
  /// The value stored under [key], or `null`.
  String? read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

/// Keeps values in memory only. Used in tests, and as a fallback when the
/// platform storage cannot be opened.
final class MemoryKeyValueStore implements KeyValueStore {
  MemoryKeyValueStore([Map<String, String>? values]) : values = {...?values};

  final Map<String, String> values;

  @override
  String? read(String key) => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}
