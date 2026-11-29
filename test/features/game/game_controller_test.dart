import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/features/game/game_controller.dart';

import '../../helpers/puzzles.dart';

void main() {
  group('winning', () {
    var now = Duration.zero;
    late GameController controller;

    setUp(() {
      now = Duration.zero;
      controller = GameController(
        Game.start(almostSolved(missing: [firstEmptyCell, 3])),
        clock: () => now,
      )..resumeTimer();
    });

    void solve() {
      for (final cell in [firstEmptyCell, 3]) {
        controller
          ..select(cell)
          ..enterDigit(controller.game.puzzle.solution[cell]);
      }
    }

    test('the last correct digit wins and stops the timer', () {
      controller
        ..select(3)
        ..enterDigit(controller.game.puzzle.solution[3]);
      expect(controller.isWon, isFalse);

      now = const Duration(seconds: 42);
      controller
        ..select(firstEmptyCell)
        ..enterDigit(controller.game.puzzle.solution[firstEmptyCell]);

      expect(controller.isWon, isTrue);
      expect(controller.isTimerRunning, isFalse);
      now = const Duration(minutes: 5);
      expect(controller.elapsed, const Duration(seconds: 42));
    });

    test('a won game accepts no more moves', () {
      solve();
      expect(controller.canUndo, isFalse);
      expect(controller.canErase, isFalse);
      expect(controller.canHint, isFalse);

      controller
        ..undo()
        ..erase()
        ..hint();
      expect(controller.game.isSolved, isTrue);
    });

    test('the timer does not resume after a win', () {
      solve();
      controller.resumeTimer();
      expect(controller.isTimerRunning, isFalse);
    });

    test('a hint can win the game', () {
      controller
        ..select(3)
        ..enterDigit(controller.game.puzzle.solution[3])
        ..select(firstEmptyCell)
        ..hint();
      expect(controller.isWon, isTrue);
      expect(controller.isTimerRunning, isFalse);
    });
  });
}
