import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/features/game/saved_game_store.dart';
import 'package:sudoku/services/key_value_store.dart';

import '../../helpers/puzzles.dart';

void main() {
  test('starts empty', () {
    final store = SavedGameStore(MemoryKeyValueStore());
    expect(store.hasSavedGame, isFalse);
    expect(store.load(), isNull);
  });

  test('saves and loads a game with its time', () async {
    final memory = MemoryKeyValueStore();
    final game = Game.start(wikipedia())..enter(firstEmptyCell, 4);
    await SavedGameStore(memory).save(game, const Duration(seconds: 75));

    final reopened = SavedGameStore(memory);
    expect(reopened.hasSavedGame, isTrue);
    final saved = reopened.load()!;
    expect(saved.game.valueAt(firstEmptyCell), 4);
    expect(saved.elapsed, const Duration(seconds: 75));
  });

  test('clear removes the game', () async {
    final memory = MemoryKeyValueStore();
    final store = SavedGameStore(memory);
    await store.save(Game.start(wikipedia()), Duration.zero);
    await store.clear();
    expect(store.hasSavedGame, isFalse);
    expect(SavedGameStore(memory).hasSavedGame, isFalse);
  });

  test('notifies only when a saved game appears or disappears', () async {
    final store = SavedGameStore(MemoryKeyValueStore());
    var notifications = 0;
    store.addListener(() => notifications++);
    final game = Game.start(wikipedia());

    await store.save(game, Duration.zero);
    await store.save(game, Duration.zero);
    expect(notifications, 1);
    await store.clear();
    expect(notifications, 2);
  });
}
