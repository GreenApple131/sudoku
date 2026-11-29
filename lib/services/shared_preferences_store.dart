import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudoku/services/key_value_store.dart';
import 'package:sudoku/services/storage_keys.dart';

/// [KeyValueStore] backed by `shared_preferences`.
///
/// Values are cached in memory after [open], so reads are synchronous.
final class SharedPreferencesStore implements KeyValueStore {
  SharedPreferencesStore._(this._prefs);

  final SharedPreferencesWithCache _prefs;

  static Future<SharedPreferencesStore> open() async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: StorageKeys.all,
      ),
    );
    return SharedPreferencesStore._(prefs);
  }

  @override
  String? read(String key) {
    try {
      return _prefs.getString(key);
    } on TypeError {
      // Something other than a string is stored under the key.
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) => _prefs.setString(key, value);

  @override
  Future<void> delete(String key) => _prefs.remove(key);
}

/// Opens the platform storage, falling back to memory if that fails, so
/// that a storage problem never stops the app from starting.
Future<KeyValueStore> openStore() async {
  try {
    return await SharedPreferencesStore.open();
  } on Object {
    return MemoryKeyValueStore();
  }
}
