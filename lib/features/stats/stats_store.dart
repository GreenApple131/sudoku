import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/services/json_fields.dart';
import 'package:sudoku/services/key_value_store.dart';
import 'package:sudoku/services/storage_keys.dart';

/// Statistics of one difficulty level.
@immutable
final class LevelStats {
  const LevelStats({
    this.started = 0,
    this.completed = 0,
    this.best,
    this.total = Duration.zero,
  });

  /// Reads stats written by [toJson]; throws a [FormatException] if they
  /// are malformed or inconsistent.
  factory LevelStats.fromJson(Object? json) {
    final map = asJsonObject(json);
    final started = map.intField('started', min: 0);
    final completed = map.intField('completed', min: 0, max: started);
    final bestMs = map['bestMs'];
    final total = Duration(milliseconds: map.intField('totalMs', min: 0));
    final best = bestMs == null
        ? null
        : Duration(milliseconds: asJsonInt(bestMs, min: 0));
    if ((best == null) != (completed == 0) ||
        (best != null && best * completed > total)) {
      throw const FormatException('Inconsistent times');
    }
    return LevelStats(
      started: started,
      completed: completed,
      best: best,
      total: total,
    );
  }

  final int started;
  final int completed;

  /// Shortest winning time, `null` before the first win.
  final Duration? best;

  /// Sum of all winning times.
  final Duration total;

  /// Mean winning time, `null` before the first win.
  Duration? get average => completed == 0 ? null : total ~/ completed;

  LevelStats withStart() => LevelStats(
    started: started + 1,
    completed: completed,
    best: best,
    total: total,
  );

  LevelStats withWin(Duration time) {
    final best = this.best;
    return LevelStats(
      started: started,
      completed: completed + 1,
      best: best == null || time < best ? time : best,
      total: total + time,
    );
  }

  Map<String, Object?> toJson() => {
    'started': started,
    'completed': completed,
    'bestMs': best?.inMilliseconds,
    'totalMs': total.inMilliseconds,
  };
}

/// Per-level statistics: games started and completed, best and average
/// time. Unreadable data starts the statistics over instead of crashing.
class StatsStore extends ChangeNotifier {
  StatsStore(this._store) : _levels = _load(_store);

  final KeyValueStore _store;
  final Map<Difficulty, LevelStats> _levels;

  static const int _version = 1;

  LevelStats of(Difficulty difficulty) =>
      _levels[difficulty] ?? const LevelStats();

  Future<void> recordStart(Difficulty difficulty) =>
      _update(difficulty, of(difficulty).withStart());

  Future<void> recordWin(Difficulty difficulty, Duration time) =>
      _update(difficulty, of(difficulty).withWin(time));

  Future<void> _update(Difficulty difficulty, LevelStats stats) {
    _levels[difficulty] = stats;
    notifyListeners();
    return _store.write(
      StorageKeys.stats,
      jsonEncode({
        'version': _version,
        'levels': {
          for (final MapEntry(:key, :value) in _levels.entries)
            key.name: value.toJson(),
        },
      }),
    );
  }

  static Map<Difficulty, LevelStats> _load(KeyValueStore store) {
    final raw = store.read(StorageKeys.stats);
    if (raw == null) return {};
    try {
      final map = asJsonObject(jsonDecode(raw));
      if (map.intField('version') != _version) {
        throw const FormatException('Unsupported stats version');
      }
      final levels = asJsonObject(map['levels']);
      return {
        for (final difficulty in Difficulty.values)
          if (levels.containsKey(difficulty.name))
            difficulty: LevelStats.fromJson(levels[difficulty.name]),
      };
    } on Object catch (error) {
      if (error is! FormatException && error is! TypeError) rethrow;
      unawaited(store.delete(StorageKeys.stats));
      return {};
    }
  }
}
