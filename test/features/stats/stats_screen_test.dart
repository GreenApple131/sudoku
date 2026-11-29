import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/features/stats/stats_screen.dart';
import 'package:sudoku/features/stats/stats_store.dart';
import 'package:sudoku/services/key_value_store.dart';

import '../../helpers/pump_app.dart';

Finder level(String name) => find.byKey(ValueKey('stats-$name'));

String valueIn(WidgetTester tester, String name, String label) {
  final row = find.ancestor(
    of: find.descendant(of: level(name), matching: find.text(label)),
    matching: find.byType(Row),
  );
  final texts = tester.widgetList<Text>(
    find.descendant(of: row.first, matching: find.byType(Text)),
  );
  return texts.last.data!;
}

Future<void> openStats(WidgetTester tester) async {
  await tester.tap(find.text('Statistics'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows every level, with dashes before the first win', (
    tester,
  ) async {
    await pumpApp(tester);
    await openStats(tester);

    expect(find.byType(StatsScreen), findsOneWidget);
    for (final name in ['easy', 'medium', 'hard', 'expert']) {
      await tester.scrollUntilVisible(level(name), 100);
      expect(valueIn(tester, name, 'Started'), '0');
      expect(valueIn(tester, name, 'Completed'), '0');
      expect(valueIn(tester, name, 'Best time'), '—');
      expect(valueIn(tester, name, 'Average time'), '—');
    }
  });

  testWidgets('shows recorded games and times', (tester) async {
    final memory = MemoryKeyValueStore();
    final stats = StatsStore(memory);
    await stats.recordStart(Difficulty.medium);
    await stats.recordStart(Difficulty.medium);
    await stats.recordWin(Difficulty.medium, const Duration(minutes: 4));
    await stats.recordStart(Difficulty.medium);
    await stats.recordWin(Difficulty.medium, const Duration(minutes: 2));

    await pumpApp(tester, store: memory);
    await openStats(tester);

    expect(valueIn(tester, 'medium', 'Started'), '3');
    expect(valueIn(tester, 'medium', 'Completed'), '2');
    expect(valueIn(tester, 'medium', 'Best time'), '2:00');
    expect(valueIn(tester, 'medium', 'Average time'), '3:00');
  });

  testWidgets('starting and winning a game are recorded', (tester) async {
    final memory = MemoryKeyValueStore();
    await pumpApp(tester, store: memory);

    await tester.tap(find.text('New game'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Easy'));
    await tester.pumpAndSettle();
    expect(StatsStore(memory).of(Difficulty.easy).started, 1);
    expect(StatsStore(memory).of(Difficulty.easy).completed, 0);

    await tester.pageBack();
    await tester.pumpAndSettle();
    // Continuing does not count as a new start.
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(StatsStore(memory).of(Difficulty.easy).started, 1);

    // Win by filling every empty cell.
    final puzzle = tester
        .widget<GameScreen>(find.byType(GameScreen))
        .game
        .puzzle;
    for (var cell = 0; cell < 81; cell++) {
      if (!puzzle.givens.isEmptyAt(cell)) continue;
      await tester.tap(find.byKey(ValueKey('cell-$cell')));
      await tester.tap(find.byKey(ValueKey('digit-${puzzle.solution[cell]}')));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    final easy = StatsStore(memory).of(Difficulty.easy);
    expect(easy.started, 1);
    expect(easy.completed, 1);
    expect(easy.best, isNotNull);
  });
}
