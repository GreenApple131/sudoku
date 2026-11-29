import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sudoku/services/shared_preferences_store.dart';
import 'package:sudoku/services/storage_keys.dart';

void main() {
  test('writes, reads and deletes strings', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final store = await SharedPreferencesStore.open();

    await store.write(StorageKeys.stats, 'value');
    expect(store.read(StorageKeys.stats), 'value');

    // A store opened later sees the data, as after an app restart.
    final reopened = await SharedPreferencesStore.open();
    expect(reopened.read(StorageKeys.stats), 'value');

    await reopened.delete(StorageKeys.stats);
    expect(
      (await SharedPreferencesStore.open()).read(StorageKeys.stats),
      isNull,
    );
  });

  test('a value of another type reads as missing', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({StorageKeys.savedGame: 5});
    final store = await SharedPreferencesStore.open();
    expect(store.read(StorageKeys.savedGame), isNull);
  });

  test('openStore falls back to memory when the platform fails', () async {
    SharedPreferencesAsyncPlatform.instance = null;
    final store = await openStore();
    await store.write(StorageKeys.stats, 'value');
    expect(store.read(StorageKeys.stats), 'value');
  });
}
