import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/services/json_fields.dart';
import 'package:sudoku/services/key_value_store.dart';
import 'package:sudoku/services/storage_keys.dart';

/// A game in progress together with the time already played.
typedef SavedGame = ({Game game, Duration elapsed});

/// Keeps the single unfinished game.
///
/// Saved data that cannot be read is discarded instead of crashing.
class SavedGameStore extends ChangeNotifier {
  SavedGameStore(this._store) {
    _hasSavedGame = load() != null;
  }

  final KeyValueStore _store;

  // Initialized before load(), which updates it when discarding bad data.
  bool _hasSavedGame = false;

  bool get hasSavedGame => _hasSavedGame;

  /// The saved game, or `null` if there is none or it is unreadable.
  SavedGame? load() {
    final raw = _store.read(StorageKeys.savedGame);
    if (raw == null) return null;
    try {
      final map = asJsonObject(jsonDecode(raw));
      return (
        game: Game.fromJson(map['game']),
        elapsed: Duration(milliseconds: map.intField('elapsedMs', min: 0)),
      );
    } on Object catch (error) {
      if (error is! FormatException && error is! TypeError) rethrow;
      unawaited(_store.delete(StorageKeys.savedGame));
      _setHasSavedGame(false);
      return null;
    }
  }

  Future<void> save(Game game, Duration elapsed) {
    _setHasSavedGame(true);
    return _store.write(
      StorageKeys.savedGame,
      jsonEncode({'game': game.toJson(), 'elapsedMs': elapsed.inMilliseconds}),
    );
  }

  Future<void> clear() {
    _setHasSavedGame(false);
    return _store.delete(StorageKeys.savedGame);
  }

  void _setHasSavedGame(bool value) {
    if (_hasSavedGame == value) return;
    _hasSavedGame = value;
    notifyListeners();
  }
}
