// The board has 81 cells; it should be rebuilt and repainted only when
// something on it changes, not for the timer, a button's ripple or the
// notes switch.
import 'package:flutter/rendering.dart' show debugOnProfilePaint;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/features/game/widgets/board.dart';
import 'package:sudoku/features/game/widgets/number_pad.dart';

import '../../helpers/pump_game.dart';
import '../../helpers/puzzles.dart';

Finder cell(int index) => find.byKey(ValueKey('cell-$index'));
Finder digit(int value) => find.byKey(ValueKey('digit-$value'));
final notes = find.byKey(const ValueKey('action-notes'));

/// How often the board was painted and how often [Board] and [NumberPad]
/// were built while [action] ran.
Future<({int boardPaints, int boardBuilds, int padBuilds})> measure(
  WidgetTester tester,
  Future<void> Function() action,
) async {
  // The grid lines are painted whenever any part of the board is.
  final grid = tester.renderObject(
    find.descendant(of: find.byType(Board), matching: find.byType(CustomPaint)),
  );
  var boardPaints = 0;
  var boardBuilds = 0;
  var padBuilds = 0;
  debugOnProfilePaint = (object) {
    if (identical(object, grid)) boardPaints++;
  };
  debugOnRebuildDirtyWidget = (element, _) {
    if (element.widget is Board) boardBuilds++;
    if (element.widget is NumberPad) padBuilds++;
  };
  try {
    await action();
  } finally {
    debugOnProfilePaint = null;
    debugOnRebuildDirtyWidget = null;
  }
  return (
    boardPaints: boardPaints,
    boardBuilds: boardBuilds,
    padBuilds: padBuilds,
  );
}

void main() {
  testWidgets('the ticking timer does not repaint the board', (tester) async {
    var now = Duration.zero;
    await pumpGame(tester, wikipedia(), clock: () => now);

    final result = await measure(tester, () async {
      for (var second = 0; second < 3; second++) {
        now += const Duration(seconds: 1);
        await tester.pump(const Duration(seconds: 1));
      }
    });

    expect(find.text('0:03'), findsOneWidget);
    expect(result.boardPaints, 0);
    expect(result.boardBuilds, 0);
  });

  testWidgets('switching notes mode leaves the board and digits alone', (
    tester,
  ) async {
    await pumpGame(tester, wikipedia());

    final result = await measure(tester, () async {
      await tester.tap(notes);
      await tester.pumpAndSettle();
    });

    expect(result.boardBuilds, 0);
    expect(result.boardPaints, 0);
    expect(result.padBuilds, 0);
  });

  testWidgets('a ripple on a digit that changes nothing does not repaint '
      'the board', (tester) async {
    await pumpGame(tester, wikipedia());
    // Cell 0 is given, so entering a digit there changes nothing.
    await tester.tap(cell(0));
    await tester.pumpAndSettle();

    final result = await measure(tester, () async {
      await tester.tap(digit(9));
      await tester.pumpAndSettle();
    });

    expect(result.boardBuilds, 0);
    expect(result.boardPaints, 0);
  });

  testWidgets('selecting a cell repaints the board but not the digits', (
    tester,
  ) async {
    await pumpGame(tester, wikipedia());

    final result = await measure(tester, () async {
      await tester.tap(cell(firstEmptyCell));
      await tester.pumpAndSettle();
    });

    expect(result.boardBuilds, 1);
    expect(result.boardPaints, greaterThanOrEqualTo(1));
    expect(result.padBuilds, 0);
  });

  testWidgets('entering a digit updates the board and the digits', (
    tester,
  ) async {
    await pumpGame(tester, wikipedia());
    await tester.tap(cell(firstEmptyCell));
    await tester.pumpAndSettle();

    final result = await measure(tester, () async {
      await tester.tap(digit(4));
      await tester.pumpAndSettle();
    });

    expect(tester.widget<BoardCell>(cell(firstEmptyCell)).value, 4);
    expect(result.boardBuilds, 1);
    expect(result.boardPaints, greaterThanOrEqualTo(1));
    expect(result.padBuilds, 1);
  });
}
