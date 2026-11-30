import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/sudoku/digit_mask.dart';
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

  group('notes', () {
    // Empty cells of the Wikipedia puzzle: (0, 3) shares row 0 with
    // [firstEmptyCell], (1, 2) shares column 2 and box 0, (4, 4) shares
    // nothing with it.
    const sameRow = 3;
    const sameColumn = 11;
    const unrelated = 40;

    test('toggle in an empty cell', () {
      final game = Game.start(wikipedia());
      expect(game.toggleNote(firstEmptyCell, 1), isTrue);
      expect(game.toggleNote(firstEmptyCell, 9), isTrue);
      expect(DigitMask.digits(game.notesAt(firstEmptyCell)), [1, 9]);
      expect(game.toggleNote(firstEmptyCell, 1), isTrue);
      expect(DigitMask.digits(game.notesAt(firstEmptyCell)), [9]);
    });

    test('are not allowed in givens or filled cells', () {
      final game = Game.start(wikipedia());
      expect(game.toggleNote(0, 1), isFalse);
      game.enter(firstEmptyCell, 4);
      expect(game.toggleNote(firstEmptyCell, 1), isFalse);
      expect(game.notesAt(firstEmptyCell), 0);
    });

    test('entering a digit removes it from notes in its units only', () {
      final game = Game.start(wikipedia())
        ..toggleNote(sameRow, 1)
        ..toggleNote(sameRow, 2)
        ..toggleNote(sameColumn, 1)
        ..toggleNote(unrelated, 1);

      game.enter(firstEmptyCell, 1);

      expect(DigitMask.digits(game.notesAt(sameRow)), [2]);
      expect(game.notesAt(sameColumn), 0);
      expect(DigitMask.digits(game.notesAt(unrelated)), [1]);
    });

    test('entering a digit clears the cell\'s own notes', () {
      final game = Game.start(wikipedia())..toggleNote(firstEmptyCell, 2);
      game.enter(firstEmptyCell, 4);
      expect(game.notesAt(firstEmptyCell), 0);
    });
  });

  group('erase', () {
    test('clears an entered digit', () {
      final game = Game.start(wikipedia())..enter(firstEmptyCell, 4);
      expect(game.canErase(firstEmptyCell), isTrue);
      expect(game.erase(firstEmptyCell), isTrue);
      expect(game.valueAt(firstEmptyCell), 0);
    });

    test('clears notes', () {
      final game = Game.start(wikipedia())..toggleNote(firstEmptyCell, 2);
      expect(game.erase(firstEmptyCell), isTrue);
      expect(game.notesAt(firstEmptyCell), 0);
    });

    test('does nothing to givens or empty cells', () {
      final game = Game.start(wikipedia());
      expect(game.canErase(0), isFalse);
      expect(game.erase(0), isFalse);
      expect(game.valueAt(0), 5);
      expect(game.erase(firstEmptyCell), isFalse);
      expect(game.canUndo, isFalse);
    });
  });

  group('undo', () {
    test('restores the digit and the notes removed with it', () {
      final game = Game.start(wikipedia())
        ..toggleNote(3, 1)
        ..toggleNote(11, 1)
        ..toggleNote(firstEmptyCell, 7);

      game.enter(firstEmptyCell, 1);
      expect(game.undo(), isTrue);

      expect(game.valueAt(firstEmptyCell), 0);
      expect(DigitMask.digits(game.notesAt(firstEmptyCell)), [7]);
      expect(DigitMask.digits(game.notesAt(3)), [1]);
      expect(DigitMask.digits(game.notesAt(11)), [1]);
    });

    test('reverts moves one at a time, newest first', () {
      final game = Game.start(wikipedia())
        ..enter(firstEmptyCell, 4)
        ..enter(firstEmptyCell, 1)
        ..erase(firstEmptyCell);

      game.undo();
      expect(game.valueAt(firstEmptyCell), 1);
      game.undo();
      expect(game.valueAt(firstEmptyCell), 4);
      game.undo();
      expect(game.valueAt(firstEmptyCell), 0);
      expect(game.canUndo, isFalse);
      expect(game.undo(), isFalse);
    });

    test('reverts note toggles', () {
      final game = Game.start(wikipedia())..toggleNote(firstEmptyCell, 3);
      game.undo();
      expect(game.notesAt(firstEmptyCell), 0);
    });

    test('moves that change nothing are not recorded', () {
      final game = Game.start(wikipedia())
        ..enter(0, 1)
        ..toggleNote(0, 1)
        ..erase(firstEmptyCell);
      expect(game.canUndo, isFalse);
    });
  });

  group('hints', () {
    int first(int max) => 0;

    test('three are free', () {
      expect(Game.freeHints, 3);
      expect(Game.start(wikipedia()).hintsLeft, 3);
    });

    test('reveal the selected empty cell', () {
      final game = Game.start(wikipedia());
      expect(
        game.hint(nextInt: first, preferred: firstEmptyCell),
        firstEmptyCell,
      );
      expect(
        game.valueAt(firstEmptyCell),
        game.puzzle.solution[firstEmptyCell],
      );
      expect(game.isHinted(firstEmptyCell), isTrue);
      expect(game.isEditable(firstEmptyCell), isFalse);
      expect(game.hintsLeft, 2);
      expect(game.hintsUsed, 1);
    });

    test('correct a wrong digit in the selected cell', () {
      final game = Game.start(wikipedia());
      final wrong = game.puzzle.solution[firstEmptyCell] % 9 + 1;
      game.enter(firstEmptyCell, wrong);
      expect(game.isWrong(firstEmptyCell), isTrue);

      game.hint(nextInt: first, preferred: firstEmptyCell);

      expect(game.isWrong(firstEmptyCell), isFalse);
      expect(
        game.valueAt(firstEmptyCell),
        game.puzzle.solution[firstEmptyCell],
      );
    });

    test('pick another cell when the selection needs no hint', () {
      final game = Game.start(wikipedia());
      final correct = game.puzzle.solution[firstEmptyCell];
      game.enter(firstEmptyCell, correct);

      // A given, and a correctly filled cell.
      for (final preferred in [0, firstEmptyCell]) {
        final cell = game.hint(nextInt: (max) => max - 1, preferred: preferred);
        expect(cell, isNot(preferred));
        expect(game.isHinted(cell!), isTrue);
      }
    });

    test('pick a random empty or wrong cell without a selection', () {
      final game = Game.start(wikipedia());
      final options = <int>[];
      final cell = game.hint(
        nextInt: (max) {
          options.add(max);
          return 0;
        },
      );
      // 51 empty cells; the first is (0, 2).
      expect(options, [51]);
      expect(cell, firstEmptyCell);
    });

    test('run out after three', () {
      final game = Game.start(wikipedia());
      for (var i = 0; i < 3; i++) {
        expect(game.hint(nextInt: first), isNotNull);
      }
      expect(game.hintsLeft, 0);
      expect(game.hint(nextInt: first), isNull);
    });

    test('one more can be earned with a video once they run out', () {
      final game = Game.start(wikipedia());
      for (var i = 0; i < 3; i++) {
        game.hint(nextInt: first);
      }

      game.earnHint();
      expect(game.earnedHints, 1);
      expect(game.hintsLeft, 1);
      expect(game.hint(nextInt: first), isNotNull);
      expect(game.hintsLeft, 0);
      expect(game.hintsUsed, 4);
      expect(game.hint(nextInt: first), isNull);
    });

    test('an earned hint is a change to save', () {
      final game = Game.start(wikipedia());
      final before = game.revision;
      game.earnHint();
      expect(game.revision, greaterThan(before));
    });

    test('remove the revealed digit from notes in its units', () {
      final game = Game.start(wikipedia());
      final digit = game.puzzle.solution[firstEmptyCell];
      game.toggleNote(3, digit);
      game.hint(nextInt: first, preferred: firstEmptyCell);
      expect(game.notesAt(3), 0);
    });

    test('cannot be undone, even through earlier moves', () {
      final game = Game.start(wikipedia());
      final wrong = game.puzzle.solution[firstEmptyCell] % 9 + 1;
      game
        ..enter(3, 1)
        ..enter(firstEmptyCell, wrong)
        ..hint(nextInt: first, preferred: firstEmptyCell);

      // The move on (0, 2) is forgotten; undo reverts the move on (0, 3).
      expect(game.undo(), isTrue);
      expect(game.valueAt(3), 0);
      expect(
        game.valueAt(firstEmptyCell),
        game.puzzle.solution[firstEmptyCell],
      );
      expect(game.canUndo, isFalse);
    });
  });

  group('solving', () {
    test('a fresh game is not solved', () {
      expect(Game.start(wikipedia()).isSolved, isFalse);
    });

    test('filling every cell with its solution digit solves it', () {
      final game = Game.start(wikipedia());
      for (var cell = 0; cell < Units.cellCount; cell++) {
        if (game.isEditable(cell)) game.enter(cell, game.puzzle.solution[cell]);
      }
      expect(game.isSolved, isTrue);
    });

    test('a full board with a wrong digit is not solved', () {
      final game = Game.start(almostSolved());
      game.enter(firstEmptyCell, game.puzzle.solution[firstEmptyCell] % 9 + 1);
      expect(game.isSolved, isFalse);
    });
  });
}
