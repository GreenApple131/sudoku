import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/core/sudoku/units.dart';
import 'package:sudoku/features/game/widgets/board.dart';

import '../../helpers/pump_game.dart';
import '../../helpers/puzzles.dart';

Finder cell(int index) => find.byKey(ValueKey('cell-$index'));

BoardCell cellWidget(WidgetTester tester, int index) =>
    tester.widget<BoardCell>(cell(index));

void main() {
  testWidgets('shows the givens and leaves other cells empty', (tester) async {
    await pumpGame(tester, wikipedia());
    expect(find.byType(BoardCell), findsNWidgets(81));
    expect(cellWidget(tester, 0).value, 5);
    expect(cellWidget(tester, 0).isGiven, isTrue);
    expect(cellWidget(tester, firstEmptyCell).value, 0);
  });

  testWidgets('nothing is highlighted before a cell is selected', (
    tester,
  ) async {
    await pumpGame(tester, wikipedia());
    for (var index = 0; index < Units.cellCount; index++) {
      expect(cellWidget(tester, index).highlight, CellHighlight.none);
    }
  });

  testWidgets('highlights the selection, its units and the same digit', (
    tester,
  ) async {
    await pumpGame(tester, wikipedia());
    // (0, 0) holds a 5; the other 5s are read from the board.
    await tester.tap(cell(0));
    await tester.pump();

    for (var index = 0; index < Units.cellCount; index++) {
      final widget = cellWidget(tester, index);
      final related =
          Units.rowOf[index] == 0 ||
          Units.colOf[index] == 0 ||
          Units.boxOf[index] == 0;
      final expected = index == 0
          ? CellHighlight.selected
          : widget.value == 5
          ? CellHighlight.sameDigit
          : related
          ? CellHighlight.related
          : CellHighlight.none;
      expect(widget.highlight, expected, reason: 'cell $index');
    }
    expect([
      for (var i = 0; i < Units.cellCount; i++)
        if (cellWidget(tester, i).highlight == CellHighlight.sameDigit) i,
    ], isNotEmpty);
  });

  testWidgets('an empty selection highlights no digits', (tester) async {
    await pumpGame(tester, wikipedia());
    await tester.tap(cell(firstEmptyCell));
    await tester.pump();
    for (var index = 0; index < Units.cellCount; index++) {
      expect(
        cellWidget(tester, index).highlight,
        isNot(CellHighlight.sameDigit),
      );
    }
    expect(
      cellWidget(tester, firstEmptyCell).highlight,
      CellHighlight.selected,
    );
  });

  testWidgets('the board is square and fills the width', (tester) async {
    await pumpGame(tester, wikipedia());
    final size = tester.getSize(find.byType(Board));
    expect(size.width, size.height);
    // 412 dp screen minus 8 dp padding on each side.
    expect(size.width, 396);
  });

  group('errors', () {
    Finder digit(int value) => find.byKey(ValueKey('digit-$value'));

    Future<void> enter(WidgetTester tester, int index, int value) async {
      await tester.tap(cell(index));
      await tester.tap(digit(value));
      await tester.pump();
    }

    TextStyle digitStyle(WidgetTester tester, int index) => tester
        .widget<Text>(
          find.descendant(of: cell(index), matching: find.byType(Text)),
        )
        .style!;

    testWidgets('a wrong digit is marked by color and underline', (
      tester,
    ) async {
      final puzzle = wikipedia();
      await pumpGame(tester, puzzle);
      final wrong = puzzle.solution[firstEmptyCell] % 9 + 1;
      await enter(tester, firstEmptyCell, wrong);

      expect(cellWidget(tester, firstEmptyCell).isError, isTrue);
      expect(
        digitStyle(tester, firstEmptyCell).decoration,
        TextDecoration.underline,
      );
    });

    testWidgets('a correct digit is not marked', (tester) async {
      final puzzle = wikipedia();
      await pumpGame(tester, puzzle);
      await enter(tester, firstEmptyCell, puzzle.solution[firstEmptyCell]);

      expect(cellWidget(tester, firstEmptyCell).isError, isFalse);
      expect(digitStyle(tester, firstEmptyCell).decoration, isNull);
    });

    testWidgets('errors are not marked when showing them is off', (
      tester,
    ) async {
      final puzzle = wikipedia();
      await pumpGame(tester, puzzle, showErrors: false);
      await enter(
        tester,
        firstEmptyCell,
        puzzle.solution[firstEmptyCell] % 9 + 1,
      );

      expect(cellWidget(tester, firstEmptyCell).isError, isFalse);
      expect(digitStyle(tester, firstEmptyCell).decoration, isNull);
    });
  });
}
