import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/core/sudoku/digit_mask.dart';
import 'package:sudoku/features/game/widgets/action_bar.dart';
import 'package:sudoku/features/game/widgets/board.dart';

import '../../helpers/pump_game.dart';
import '../../helpers/puzzles.dart';

Finder cell(int index) => find.byKey(ValueKey('cell-$index'));
Finder digit(int value) => find.byKey(ValueKey('digit-$value'));
final undo = find.byKey(const ValueKey('action-undo'));
final erase = find.byKey(const ValueKey('action-erase'));
final notes = find.byKey(const ValueKey('action-notes'));
final hint = find.byKey(const ValueKey('action-hint'));

BoardCell cellWidget(WidgetTester tester, int index) =>
    tester.widget<BoardCell>(cell(index));

bool isEnabled(WidgetTester tester, Finder button) =>
    tester.widget<ActionButton>(button).onPressed != null;

Future<void> tapAll(WidgetTester tester, List<Finder> finders) async {
  for (final finder in finders) {
    await tester.tap(finder);
    await tester.pump();
  }
}

void main() {
  testWidgets('shows labelled actions', (tester) async {
    await pumpGame(tester, wikipedia());
    expect(find.text('Undo'), findsOneWidget);
    expect(find.text('Erase'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    for (final button in [undo, erase, notes]) {
      final size = tester.getSize(button);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('notes mode adds notes instead of digits', (tester) async {
    await pumpGame(tester, wikipedia());
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);

    await tapAll(tester, [cell(firstEmptyCell), notes, digit(1), digit(4)]);

    expect(tester.widget<ActionButton>(notes).selected, isTrue);
    expect(find.byIcon(Icons.edit), findsOneWidget);
    final widget = cellWidget(tester, firstEmptyCell);
    expect(widget.value, 0);
    expect(DigitMask.digits(widget.notes), [1, 4]);
    expect(
      find.descendant(of: cell(firstEmptyCell), matching: find.text('4')),
      findsOneWidget,
    );

    await tapAll(tester, [notes, digit(4)]);
    expect(cellWidget(tester, firstEmptyCell).value, 4);
    expect(cellWidget(tester, firstEmptyCell).notes, 0);
  });

  testWidgets('erase clears the selected cell', (tester) async {
    await pumpGame(tester, wikipedia());
    await tapAll(tester, [cell(firstEmptyCell)]);
    expect(isEnabled(tester, erase), isFalse);

    await tapAll(tester, [digit(4)]);
    expect(isEnabled(tester, erase), isTrue);

    await tapAll(tester, [erase]);
    expect(cellWidget(tester, firstEmptyCell).value, 0);
    expect(isEnabled(tester, erase), isFalse);
  });

  testWidgets('erase is disabled on a given', (tester) async {
    await pumpGame(tester, wikipedia());
    await tapAll(tester, [cell(0)]);
    expect(isEnabled(tester, erase), isFalse);
  });

  testWidgets('undo restores the digit and auto-removed notes', (tester) async {
    await pumpGame(tester, wikipedia());
    expect(isEnabled(tester, undo), isFalse);

    // Note 1 in (0, 3), then enter 1 in (0, 2) of the same row.
    await tapAll(tester, [cell(3), notes, digit(1), notes]);
    await tapAll(tester, [cell(firstEmptyCell), digit(1)]);
    expect(cellWidget(tester, 3).notes, 0);

    await tapAll(tester, [undo]);
    expect(cellWidget(tester, firstEmptyCell).value, 0);
    expect(DigitMask.digits(cellWidget(tester, 3).notes), [1]);

    await tapAll(tester, [undo]);
    expect(cellWidget(tester, 3).notes, 0);
    expect(isEnabled(tester, undo), isFalse);
  });

  testWidgets('hint reveals the selected cell and counts down', (tester) async {
    final puzzle = wikipedia();
    await pumpGame(tester, puzzle);
    expect(find.text('Hint'), findsOneWidget);
    expect(find.descendant(of: hint, matching: find.text('3')), findsOneWidget);

    await tapAll(tester, [cell(firstEmptyCell), hint]);

    expect(
      cellWidget(tester, firstEmptyCell).value,
      puzzle.solution[firstEmptyCell],
    );
    expect(find.descendant(of: hint, matching: find.text('2')), findsOneWidget);
    // The hinted cell cannot be erased or changed.
    expect(isEnabled(tester, erase), isFalse);
    await tapAll(tester, [digit(puzzle.solution[firstEmptyCell] % 9 + 1)]);
    expect(
      cellWidget(tester, firstEmptyCell).value,
      puzzle.solution[firstEmptyCell],
    );
  });

  testWidgets('hint selects the revealed cell', (tester) async {
    await pumpGame(tester, wikipedia());
    await tapAll(tester, [hint]);
    final selected = [
      for (var i = 0; i < 81; i++)
        if (cellWidget(tester, i).highlight == CellHighlight.selected) i,
    ];
    expect(selected, hasLength(1));
    expect(cellWidget(tester, selected.single).value, isNonZero);
  });

  testWidgets('after three hints the button offers a video instead', (
    tester,
  ) async {
    await pumpGame(tester, wikipedia());
    await tapAll(tester, [hint, hint, hint]);
    expect(isEnabled(tester, hint), isTrue);
    expect(find.descendant(of: hint, matching: find.text('0')), findsNothing);
    final play = find.descendant(
      of: hint,
      matching: find.byIcon(Icons.play_arrow),
    );
    expect(play, findsOneWidget);
    // A circle no larger than the count's, so it covers no more of the bulb.
    final badge = find.ancestor(of: play, matching: find.byType(Container));
    expect(tester.getSize(badge.first), const Size(16, 16));
  });

  testWidgets('a large font does not let the hint count outgrow the '
      'lightbulb', (tester) async {
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    // The pill around the count.
    final badge = find
        .ancestor(
          of: find.descendant(of: hint, matching: find.text('3')),
          matching: find.byType(Container),
        )
        .first;
    final bulb = find.descendant(of: hint, matching: find.byType(Icon));
    await pumpGame(tester, wikipedia());
    final normal = tester.getSize(badge);

    for (final scale in [1.3, 2.0]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpAndSettle();

      final size = tester.getSize(badge);
      final icon = tester.getSize(bulb);
      expect(size, normal, reason: 'at ${scale * 100}%');
      // Only the height: the test font draws every digit as a wide square.
      expect(size.height, lessThan(icon.height), reason: 'at ${scale * 100}%');
    }
  });
}
