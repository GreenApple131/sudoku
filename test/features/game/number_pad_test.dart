import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/core/sudoku/units.dart';
import 'package:sudoku/features/game/widgets/board.dart';
import 'package:sudoku/features/game/widgets/number_pad.dart';

import '../../helpers/pump_game.dart';
import '../../helpers/puzzles.dart';

Finder cell(int index) => find.byKey(ValueKey('cell-$index'));
Finder digit(int value) => find.byKey(ValueKey('digit-$value'));

void main() {
  testWidgets('enters a digit into the selected cell', (tester) async {
    await pumpGame(tester, wikipedia());
    await tester.tap(cell(firstEmptyCell));
    await tester.tap(digit(4));
    await tester.pump();
    expect(tester.widget<BoardCell>(cell(firstEmptyCell)).value, 4);
  });

  testWidgets('does nothing without a selection', (tester) async {
    await pumpGame(tester, wikipedia());
    await tester.tap(digit(4));
    await tester.pump();
    expect(tester.widget<BoardCell>(cell(firstEmptyCell)).value, 0);
  });

  testWidgets('does not change a given', (tester) async {
    await pumpGame(tester, wikipedia());
    await tester.tap(cell(0));
    await tester.tap(digit(1));
    await tester.pump();
    expect(tester.widget<BoardCell>(cell(0)).value, 5);
  });

  testWidgets('marks a digit placed nine times as completed', (tester) async {
    final puzzle = wikipedia();
    await pumpGame(tester, puzzle);
    final missing = [
      for (var i = 0; i < Units.cellCount; i++)
        if (puzzle.givens.isEmptyAt(i) && puzzle.solution[i] == 4) i,
    ];
    for (final index in missing) {
      expect(tester.widget<DigitButton>(digit(4)).completed, isFalse);
      await tester.tap(cell(index));
      await tester.tap(digit(4));
      await tester.pump();
    }
    expect(tester.widget<DigitButton>(digit(4)).completed, isTrue);
    expect(
      find.descendant(of: digit(4), matching: find.byIcon(Icons.check)),
      findsOneWidget,
    );
    expect(tester.widget<DigitButton>(digit(5)).completed, isFalse);

    // Besides the check mark, the shape changes: outline instead of fill.
    Material surfaceOf(Finder button) => tester.widget<Material>(
      find.descendant(of: button, matching: find.byType(Material)).first,
    );
    BorderSide sideOf(Finder button) =>
        (surfaceOf(button).shape! as OutlinedBorder).side;
    expect(surfaceOf(digit(4)).color, Colors.transparent);
    expect(sideOf(digit(4)).style, BorderStyle.solid);
    expect(surfaceOf(digit(5)).color, isNot(Colors.transparent));
    expect(sideOf(digit(5)), BorderSide.none);
  });

  group('layout', () {
    testWidgets('uses two rows on a 412 dp phone, all at least 48 dp', (
      tester,
    ) async {
      await pumpGame(tester, wikipedia());
      final tops = {
        for (var d = 1; d <= 9; d++) tester.getTopLeft(digit(d)).dy,
      };
      expect(tops, hasLength(2));
      for (var d = 1; d <= 9; d++) {
        final size = tester.getSize(digit(d));
        expect(size.width, greaterThanOrEqualTo(48), reason: 'digit $d');
        expect(size.height, greaterThanOrEqualTo(48), reason: 'digit $d');
      }
    });

    testWidgets('uses one row when nine 48 dp buttons fit', (tester) async {
      await pumpGame(tester, wikipedia(), size: const Size(600, 1000));
      final tops = {
        for (var d = 1; d <= 9; d++) tester.getTopLeft(digit(d)).dy,
      };
      expect(tops, hasLength(1));
      expect(tester.getSize(digit(1)).width, greaterThanOrEqualTo(48));
    });
  });

  testWidgets('the board stays within the screen on a small phone', (
    tester,
  ) async {
    await pumpGame(tester, wikipedia(), size: const Size(320, 568));
    expect(tester.takeException(), isNull);
    final board = tester.getRect(find.byType(Board));
    final pad = tester.getRect(find.byType(NumberPad));
    expect(board.bottom, lessThanOrEqualTo(pad.top));
    expect(board.width, board.height);
  });
}
