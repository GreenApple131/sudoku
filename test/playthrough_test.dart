import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/core/sudoku/puzzle.dart';
import 'package:sudoku/core/sudoku/units.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/features/game/widgets/board.dart';
import 'package:sudoku/features/game/widgets/victory_dialog.dart';

import 'helpers/pump_app.dart';

Finder cell(int index) => find.byKey(ValueKey('cell-$index'));
Finder digit(int value) => find.byKey(ValueKey('digit-$value'));
Finder action(String name) => find.byKey(ValueKey('action-$name'));

const labels = {
  Difficulty.easy: 'Easy',
  Difficulty.medium: 'Medium',
  Difficulty.hard: 'Hard',
  Difficulty.expert: 'Expert',
};

/// Starts a game from the home screen, as a player would, and returns
/// its puzzle.
Future<Puzzle> startFromHome(WidgetTester tester, Difficulty level) async {
  tester.view.physicalSize =
      const Size(412, 915) * tester.view.devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
  await pumpApp(tester);
  await tester.tap(find.text('New game'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(labels[level]!));
  await tester.pumpAndSettle();
  return tester.widget<GameScreen>(find.byType(GameScreen)).game.puzzle;
}

Future<void> tapAll(WidgetTester tester, List<Finder> finders) async {
  for (final finder in finders) {
    await tester.tap(finder);
    await tester.pump();
  }
}

void main() {
  for (final level in Difficulty.values) {
    testWidgets('a ${level.name} game can be played to victory', (
      tester,
    ) async {
      final puzzle = await startFromHome(tester, level);
      expect(puzzle.difficulty, level);

      final empty = [
        for (var i = 0; i < Units.cellCount; i++)
          if (puzzle.givens.isEmptyAt(i)) i,
      ];
      expect(empty.length, Units.cellCount - puzzle.givens.filledCount);

      for (final index in empty) {
        expect(find.byType(VictoryDialog), findsNothing);
        await tapAll(tester, [cell(index), digit(puzzle.solution[index])]);
      }
      await tester.pumpAndSettle();

      expect(find.byType(VictoryDialog), findsOneWidget);
      expect(find.text(labels[level]!), findsWidgets);
    });
  }

  testWidgets('a game with mistakes, notes, undo and a hint still wins', (
    tester,
  ) async {
    final puzzle = await startFromHome(tester, Difficulty.medium);
    final empty = [
      for (var i = 0; i < Units.cellCount; i++)
        if (puzzle.givens.isEmptyAt(i)) i,
    ];
    final first = empty.first;
    final wrong = puzzle.solution[first] % 9 + 1;

    // A wrong digit is marked, then erased.
    await tapAll(tester, [cell(first), digit(wrong)]);
    expect(tester.widget<BoardCell>(cell(first)).isError, isTrue);
    await tapAll(tester, [action('erase')]);
    expect(tester.widget<BoardCell>(cell(first)).value, 0);

    // Notes, then a digit that is undone.
    await tapAll(tester, [
      action('notes'),
      digit(1),
      digit(2),
      action('notes'),
    ]);
    await tapAll(tester, [digit(wrong), action('undo')]);
    expect(tester.widget<BoardCell>(cell(first)).value, 0);
    expect(tester.widget<BoardCell>(cell(first)).notes, isNonZero);

    // A hint fills the selected cell.
    await tapAll(tester, [action('hint')]);
    expect(tester.widget<BoardCell>(cell(first)).value, puzzle.solution[first]);

    for (final index in empty.skip(1)) {
      await tapAll(tester, [cell(index), digit(puzzle.solution[index])]);
    }
    await tester.pumpAndSettle();
    expect(find.byType(VictoryDialog), findsOneWidget);
  });
}
