// What TalkBack announces for the board, the controls and the other screens.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/features/game/widgets/board.dart';
import 'package:sudoku/features/stats/stats_store.dart';
import 'package:sudoku/services/key_value_store.dart';

import 'helpers/pump_app.dart';
import 'helpers/pump_game.dart';
import 'helpers/puzzles.dart';

Finder cell(int index) => find.byKey(ValueKey('cell-$index'));
Finder digit(int value) => find.byKey(ValueKey('digit-$value'));
Finder action(String name) => find.byKey(ValueKey('action-$name'));

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump();
}

// testWidgets enables semantics by default, as TalkBack would.
void main() {
  group('board cell', () {
    // Wikipedia puzzle, row 1: 5 3 _ _ 7 _ _ _ _ (solution 5 3 4 6 7 8 9 1 2).

    testWidgets('says its position, digit and that it is given', (
      tester,
    ) async {
      await pumpGame(tester, wikipedia());

      expect(
        tester.getSemantics(cell(0)),
        isSemantics(
          label: 'Row 1, column 1',
          value: '5, given',
          hasTapAction: true,
          isSelected: false,
        ),
      );
      expect(
        tester.getSemantics(cell(firstEmptyCell)),
        isSemantics(label: 'Row 1, column 3', value: 'empty'),
      );
      expect(
        tester.getSemantics(cell(80)),
        isSemantics(label: 'Row 9, column 9'),
      );
    });

    testWidgets('is selected by a TalkBack double tap', (tester) async {
      await pumpGame(tester, wikipedia());

      tester.semantics.tap(find.semantics.byLabel('Row 1, column 3'));
      await tester.pump();

      expect(
        tester.getSemantics(cell(firstEmptyCell)),
        isSemantics(isSelected: true),
      );
      expect(
        tester.widget<BoardCell>(cell(firstEmptyCell)).highlight,
        CellHighlight.selected,
      );
    });

    testWidgets('announces a mistake only while mistakes are shown', (
      tester,
    ) async {
      await pumpGame(tester, wikipedia());
      await tap(tester, cell(firstEmptyCell));
      await tap(tester, digit(9));

      expect(
        tester.getSemantics(cell(firstEmptyCell)),
        isSemantics(value: '9, mistake', isSelected: true),
      );
    });

    testWidgets('keeps a mistake silent when mistakes are hidden', (
      tester,
    ) async {
      await pumpGame(tester, wikipedia(), showErrors: false);
      await tap(tester, cell(firstEmptyCell));
      await tap(tester, digit(9));

      expect(
        tester.getSemantics(cell(firstEmptyCell)),
        isSemantics(value: '9'),
      );
    });

    testWidgets('lists its notes and a revealed digit', (tester) async {
      await pumpGame(tester, wikipedia());
      await tap(tester, action('notes'));
      await tap(tester, cell(3));
      await tap(tester, digit(2));
      await tap(tester, digit(1));
      await tap(tester, cell(5));
      await tap(tester, action('hint'));

      expect(tester.getSemantics(cell(3)), isSemantics(value: 'notes 1, 2'));
      expect(
        tester.getSemantics(cell(5)),
        isSemantics(value: '8, revealed by a hint'),
      );
    });

    testWidgets('speaks Ukrainian', (tester) async {
      tester.platformDispatcher.localesTestValue = [const Locale('uk')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await pumpGame(tester, wikipedia());
      await tap(tester, cell(firstEmptyCell));
      await tap(tester, digit(9));

      expect(
        tester.getSemantics(cell(0)),
        isSemantics(label: 'Рядок 1, стовпець 1', value: '5, початкова'),
      );
      expect(
        tester.getSemantics(cell(firstEmptyCell)),
        isSemantics(value: '9, помилка'),
      );
      expect(
        tester.getSemantics(action('hint')),
        isSemantics(value: 'Залишилося підказок: 3'),
      );
    });
  });

  group('controls', () {
    testWidgets('a completed digit says so', (tester) async {
      await pumpGame(tester, almostSolved());
      // Only the first empty cell is missing; it needs a 4.

      expect(
        tester.getSemantics(digit(1)),
        isSemantics(label: '1, all placed', isButton: true),
      );
      expect(
        tester.getSemantics(digit(4)),
        isSemantics(label: '4', isButton: true),
      );
    });

    testWidgets('notes is a toggle; other actions are not', (tester) async {
      await pumpGame(tester, wikipedia());

      expect(
        tester.getSemantics(action('notes')),
        isSemantics(label: 'Notes', hasToggledState: true, isToggled: false),
      );
      await tap(tester, action('notes'));
      expect(
        tester.getSemantics(action('notes')),
        isSemantics(isToggled: true),
      );
      expect(
        tester.getSemantics(action('undo')),
        isSemantics(label: 'Undo', hasToggledState: false),
      );
    });

    testWidgets('hint says how many are left', (tester) async {
      await pumpGame(tester, wikipedia());
      await tap(tester, cell(firstEmptyCell));
      await tap(tester, action('hint'));

      expect(
        tester.getSemantics(action('hint')),
        isSemantics(label: 'Hint', value: 'Hints left: 2'),
      );
    });

    testWidgets('hint says a video gives the next one', (tester) async {
      await pumpGame(tester, wikipedia());
      for (var i = 0; i < 3; i++) {
        await tap(tester, action('hint'));
      }

      expect(
        tester.getSemantics(action('hint')),
        isSemantics(
          label: 'Hint',
          value: 'Watch a video for a hint',
          isEnabled: true,
        ),
      );
    });

    testWidgets('the timer says what it shows', (tester) async {
      await pumpGame(tester, wikipedia());

      expect(find.semantics.byLabel('Time: 0:00'), findsOne);
    });
  });

  group('screens', () {
    testWidgets('the home title is a heading', (tester) async {
      await pumpApp(tester);

      expect(
        tester.getSemantics(find.text('Sudoku')),
        isSemantics(label: 'Sudoku', isHeader: true),
      );
    });

    testWidgets('statistics read each row as one phrase', (tester) async {
      final store = MemoryKeyValueStore();
      await StatsStore(store).recordStart(Difficulty.easy);
      await pumpApp(tester, store: store);
      await tester.tap(find.text('Statistics'));
      await tester.pumpAndSettle();

      final easy = find.byKey(const ValueKey('stats-easy'));
      expect(
        tester.getSemantics(
          find.descendant(of: easy, matching: find.text('Easy')),
        ),
        isSemantics(isHeader: true),
      );
      final started = tester.getSemantics(
        find.descendant(of: easy, matching: find.text('Started')),
      );
      expect(started.label, 'Started\n1');
      final best = tester.getSemantics(
        find.descendant(of: easy, matching: find.text('Best time')),
      );
      expect(best.label, 'Best time\nnone');
    });

    testWidgets('settings sections are headings', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      for (final title in ['Theme', 'Language']) {
        expect(
          tester.getSemantics(find.text(title)),
          isSemantics(isHeader: true),
        );
      }
    });
  });
}
