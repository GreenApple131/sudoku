import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/features/stats/stats_store.dart';
import 'package:sudoku/services/key_value_store.dart';
import 'package:sudoku/services/storage_keys.dart';

void main() {
  test('starts at zero with no times', () {
    final stats = StatsStore(MemoryKeyValueStore()).of(Difficulty.easy);
    expect(stats.started, 0);
    expect(stats.completed, 0);
    expect(stats.best, isNull);
    expect(stats.average, isNull);
  });

  test('counts starts and wins per level, with best and average', () async {
    final store = StatsStore(MemoryKeyValueStore());
    for (var i = 0; i < 3; i++) {
      await store.recordStart(Difficulty.hard);
    }
    await store.recordWin(Difficulty.hard, const Duration(minutes: 10));
    await store.recordWin(Difficulty.hard, const Duration(minutes: 6));
    await store.recordStart(Difficulty.easy);

    final hard = store.of(Difficulty.hard);
    expect(hard.started, 3);
    expect(hard.completed, 2);
    expect(hard.best, const Duration(minutes: 6));
    expect(hard.average, const Duration(minutes: 8));
    expect(store.of(Difficulty.easy).started, 1);
    expect(store.of(Difficulty.medium).started, 0);
  });

  test('a slower win keeps the best time', () async {
    final store = StatsStore(MemoryKeyValueStore());
    await store.recordStart(Difficulty.easy);
    await store.recordWin(Difficulty.easy, const Duration(minutes: 3));
    await store.recordStart(Difficulty.easy);
    await store.recordWin(Difficulty.easy, const Duration(minutes: 5));
    expect(store.of(Difficulty.easy).best, const Duration(minutes: 3));
  });

  test('persists across instances', () async {
    final memory = MemoryKeyValueStore();
    final store = StatsStore(memory);
    await store.recordStart(Difficulty.expert);
    await store.recordWin(Difficulty.expert, const Duration(seconds: 95));

    final reopened = StatsStore(memory).of(Difficulty.expert);
    expect(reopened.started, 1);
    expect(reopened.completed, 1);
    expect(reopened.best, const Duration(seconds: 95));
  });

  test('notifies listeners on changes', () async {
    final store = StatsStore(MemoryKeyValueStore());
    var notifications = 0;
    store.addListener(() => notifications++);
    await store.recordStart(Difficulty.easy);
    await store.recordWin(Difficulty.easy, Duration.zero);
    expect(notifications, 2);
  });

  group('corrupt data starts over', () {
    String levels(Map<String, Object?> easy) => jsonEncode({
      'version': 1,
      'levels': {'easy': easy},
    });

    final cases = {
      'not JSON': 'garbage',
      'a list': '[]',
      'unknown version': '{"version":2,"levels":{}}',
      'levels missing': '{"version":1}',
      'negative count': levels({
        'started': -1,
        'completed': 0,
        'bestMs': null,
        'totalMs': 0,
      }),
      'more wins than starts': levels({
        'started': 1,
        'completed': 2,
        'bestMs': 1,
        'totalMs': 2,
      }),
      'wins without a best time': levels({
        'started': 1,
        'completed': 1,
        'bestMs': null,
        'totalMs': 5,
      }),
      'best time slower than the total allows': levels({
        'started': 2,
        'completed': 2,
        'bestMs': 100,
        'totalMs': 150,
      }),
      'count as text': levels({
        'started': '1',
        'completed': 0,
        'bestMs': null,
        'totalMs': 0,
      }),
    };
    for (final MapEntry(key: name, value: raw) in cases.entries) {
      test(name, () async {
        final memory = MemoryKeyValueStore({StorageKeys.stats: raw});
        final store = StatsStore(memory);
        expect(store.of(Difficulty.easy).started, 0);
        expect(memory.values.containsKey(StorageKeys.stats), isFalse);

        // Recording works again afterwards.
        await store.recordStart(Difficulty.easy);
        expect(StatsStore(memory).of(Difficulty.easy).started, 1);
      });
    }
  });
}
