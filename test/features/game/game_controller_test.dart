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

  group('hints for videos', () {
    test('are needed once the free hints are used up', () {
      final controller = GameController(Game.start(wikipedia()));
      for (var i = 0; i < Game.freeHints; i++) {
        expect(controller.needsVideoForHint, isFalse);
        controller.hint();
      }
      expect(controller.canHint, isFalse);
      expect(controller.needsVideoForHint, isTrue);
    });

    test('an earned hint is credited and revealed in the selected cell', () {
      final controller = GameController(Game.start(wikipedia()));
      for (var i = 0; i < Game.freeHints; i++) {
        controller.hint();
      }
      // The free hints went to random cells; pick one still needing a hint.
      final target = [
        for (var cell = 0; cell < 81; cell++)
          if (controller.game.canHintAt(cell)) cell,
      ].last;
      controller.select(target);
      var notified = 0;
      controller.addListener(() => notified++);

      controller.earnHint();

      final game = controller.game;
      expect(game.earnedHints, 1);
      expect(game.isHinted(target), isTrue);
      expect(game.valueAt(target), game.puzzle.solution[target]);
      expect(controller.selected, target);
      expect(game.hintsLeft, 0);
      expect(controller.needsVideoForHint, isTrue);
      expect(notified, 1);
    });

    test('are not needed or credited after a win', () {
      final controller = GameController(Game.start(almostSolved()))..hint();
      expect(controller.isWon, isTrue);
      expect(controller.needsVideoForHint, isFalse);

      controller.earnHint();
      expect(controller.game.earnedHints, 0);
    });
  });
}
