import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/features/game/widgets/victory_dialog.dart';

import '../../helpers/pump_game.dart';
import '../../helpers/puzzles.dart';

Finder cell(int index) => find.byKey(ValueKey('cell-$index'));
Finder digit(int value) => find.byKey(ValueKey('digit-$value'));

void main() {
  testWidgets('solving shows the level and time', (tester) async {
    var now = Duration.zero;
    final puzzle = almostSolved();
    await pumpGame(tester, puzzle, clock: () => now);
    expect(find.byType(VictoryDialog), findsNothing);

    now = const Duration(minutes: 2, seconds: 5);
    await tester.tap(cell(firstEmptyCell));
    await tester.tap(digit(puzzle.solution[firstEmptyCell]));
    await tester.pumpAndSettle();

    expect(find.byType(VictoryDialog), findsOneWidget);
    expect(find.text('Solved!'), findsOneWidget);
    expect(find.text('Easy'), findsWidgets);
    expect(find.text('Time: 2:05'), findsOneWidget);
    // The app bar shows the final time too, not the last tick.
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('2:05')),
      findsOneWidget,
    );
  });

  testWidgets('a wrong last digit does not win', (tester) async {
    final puzzle = almostSolved();
    await pumpGame(tester, puzzle);
    await tester.tap(cell(firstEmptyCell));
    await tester.tap(digit(puzzle.solution[firstEmptyCell] % 9 + 1));
    await tester.pumpAndSettle();
    expect(find.byType(VictoryDialog), findsNothing);
  });

  testWidgets('new game from the dialog replaces the finished game', (
    tester,
  ) async {
    final puzzle = almostSolved();
    await pumpGame(tester, puzzle);
    await tester.tap(cell(firstEmptyCell));
    await tester.tap(digit(puzzle.solution[firstEmptyCell]));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('victory-new-game')));
    await tester.pumpAndSettle();
    expect(find.byType(VictoryDialog), findsNothing);
    expect(find.text('Choose difficulty'), findsOneWidget);

    await tester.tap(find.text('Hard'));
    await tester.pumpAndSettle();

    final screen = tester.widget<GameScreen>(find.byType(GameScreen));
    expect(find.byType(GameScreen), findsOneWidget);
    expect(screen.game.puzzle.difficulty.name, 'hard');
    expect(screen.game.isSolved, isFalse);
  });
}
