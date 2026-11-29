import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/sudoku/units.dart';
import 'package:sudoku/features/game/game.dart';

import '../../helpers/puzzles.dart';

/// Empty cells of the Wikipedia puzzle whose solution is [digit].
List<int> missingCellsOf(Game game, int digit) => [
  for (var cell = 0; cell < Units.cellCount; cell++)
    if (game.valueAt(cell) == 0 && game.puzzle.solution[cell] == digit) cell,
];

void main() {
  group('entering digits', () {
    test('fills an empty cell', () {
      final game = Game.start(wikipedia());
      expect(game.enter(firstEmptyCell, 4), isTrue);
      expect(game.valueAt(firstEmptyCell), 4);
    });

    test('replaces an entered digit', () {
      final game = Game.start(wikipedia())..enter(firstEmptyCell, 4);
      expect(game.enter(firstEmptyCell, 1), isTrue);
      expect(game.valueAt(firstEmptyCell), 1);
    });

    test('entering the same digit again changes nothing', () {
      final game = Game.start(wikipedia())..enter(firstEmptyCell, 4);
      expect(game.enter(firstEmptyCell, 4), isFalse);
    });

    test('givens cannot be changed', () {
      final game = Game.start(wikipedia());
      expect(game.isGiven(0), isTrue);
      expect(game.isEditable(0), isFalse);
      expect(game.enter(0, 1), isFalse);
      expect(game.valueAt(0), 5);
    });

    test('rejects digits outside 1–9', () {
      final game = Game.start(wikipedia());
      expect(() => game.enter(firstEmptyCell, 0), throwsRangeError);
      expect(() => game.enter(firstEmptyCell, 10), throwsRangeError);
    });
  });

  test('a digit is complete once it appears nine times', () {
    final game = Game.start(wikipedia());
    final missing = missingCellsOf(game, 4);
    expect(missing, isNotEmpty);
    expect(game.countOf(4), 9 - missing.length);
    for (final cell in missing) {
      expect(game.isDigitComplete(4), isFalse);
      game.enter(cell, 4);
    }
    expect(game.countOf(4), 9);
    expect(game.isDigitComplete(4), isTrue);
  });
}
