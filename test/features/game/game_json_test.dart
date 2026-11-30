import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/sudoku/units.dart';
import 'package:sudoku/features/game/game.dart';

import '../../helpers/puzzles.dart';

/// A game with digits, a wrong digit, notes, a hint and undo history.
Game playedGame() {
  final game = Game.start(wikipedia());
  final solution = game.puzzle.solution;
  game
    ..toggleNote(3, 1)
    ..toggleNote(3, 2)
    ..toggleNote(11, 7)
    ..enter(firstEmptyCell, solution[firstEmptyCell])
    ..enter(40, solution[40] % 9 + 1)
    ..hint(nextInt: (_) => 0, preferred: 41);
  return game;
}

/// Round-trips [game] through JSON text, as storage does.
Game roundTrip(Game game) =>
    Game.fromJson(jsonDecode(jsonEncode(game.toJson())));

void expectSameState(Game actual, Game expected) {
  expect(actual.puzzle.givens, expected.puzzle.givens);
  expect(actual.puzzle.solution, expected.puzzle.solution);
  expect(actual.puzzle.difficulty, expected.puzzle.difficulty);
  expect(actual.puzzle.seed, expected.puzzle.seed);
  for (var cell = 0; cell < Units.cellCount; cell++) {
    expect(actual.valueAt(cell), expected.valueAt(cell), reason: 'cell $cell');
    expect(actual.notesAt(cell), expected.notesAt(cell), reason: 'cell $cell');
    expect(
      actual.isHinted(cell),
      expected.isHinted(cell),
      reason: 'cell $cell',
    );
  }
  expect(actual.hintsLeft, expected.hintsLeft);
  expect(actual.earnedHints, expected.earnedHints);
  expect(actual.canUndo, expected.canUndo);
}

void main() {
  test('a new game survives a round trip', () {
    final game = Game.start(wikipedia());
    expectSameState(roundTrip(game), game);
  });

  test('digits, notes, hints and history survive a round trip', () {
    final game = playedGame();
    final restored = roundTrip(game);
    expectSameState(restored, game);
    expect(restored.hintsLeft, 2);
    expect(restored.isWrong(40), isTrue);
  });

  test('hints earned with videos survive a round trip', () {
    final game = Game.start(wikipedia());
    for (var i = 0; i < 4; i++) {
      if (game.hintsLeft == 0) game.earnHint();
      game.hint(nextInt: (_) => 0);
    }
    // Earned, but the app closed before it was used.
    game.earnHint();

    final restored = roundTrip(game);
    expectSameState(restored, game);
    expect(restored.earnedHints, 2);
    expect(restored.hintsUsed, 4);
    expect(restored.hintsLeft, 1);
  });

  test('a game saved before videos existed has no earned hints', () {
    final json =
        jsonDecode(jsonEncode(playedGame().toJson())) as Map<String, Object?>
          ..remove('earnedHints');
    final restored = Game.fromJson(json);
    expect(restored.earnedHints, 0);
    expect(restored.hintsLeft, 2);
  });

  test('undo works the same after restoring', () {
    final game = playedGame();
    final restored = roundTrip(game);
    while (game.canUndo) {
      expect(restored.undo(), game.undo());
      expectSameState(restored, game);
    }
    expect(restored.canUndo, isFalse);
  });

  test('every change increases the revision', () {
    final game = Game.start(wikipedia());
    final revisions = <int>[game.revision];
    game.toggleNote(firstEmptyCell, 1);
    revisions.add(game.revision);
    game.enter(firstEmptyCell, 4);
    revisions.add(game.revision);
    game.erase(firstEmptyCell);
    revisions.add(game.revision);
    game.undo();
    revisions.add(game.revision);
    game.hint(nextInt: (_) => 0);
    revisions.add(game.revision);
    expect(revisions.toSet(), hasLength(revisions.length));

    // A move that changes nothing keeps the revision.
    final before = game.revision;
    game.enter(0, 1);
    expect(game.revision, before);
  });
}
