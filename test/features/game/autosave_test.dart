import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/features/game/game.dart';

import '../../helpers/pump_game.dart';
import '../../helpers/puzzles.dart';
import '../../helpers/stores.dart';

Finder cell(int index) => find.byKey(ValueKey('cell-$index'));
Finder digit(int value) => find.byKey(ValueKey('digit-$value'));

Game savedGame(CountingStore store) =>
    Game.fromJson(savedGameJson(store.values)!['game']);

int savedMs(CountingStore store) =>
    savedGameJson(store.values)!['elapsedMs']! as int;

void main() {
  testWidgets('a new game is saved as soon as it opens', (tester) async {
    final store = CountingStore();
    await pumpGame(tester, wikipedia(), store: store);
    expect(savedGameJson(store.values), isNotNull);
  });

  testWidgets('every move is saved, a selection alone is not', (tester) async {
    final store = CountingStore();
    await pumpGame(tester, wikipedia(), store: store);
    final writes = store.writes;

    await tester.tap(cell(firstEmptyCell));
    await tester.pump();
    expect(store.writes, writes);

    await tester.tap(digit(4));
    await tester.pump();
    expect(store.writes, writes + 1);
    expect(savedGame(store).valueAt(firstEmptyCell), 4);
  });

  testWidgets('going to the background saves the time played', (tester) async {
    var now = Duration.zero;
    final store = CountingStore();
    await pumpGame(tester, wikipedia(), store: store, clock: () => now);

    now = const Duration(seconds: 90);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(savedMs(store), 90000);

    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  });

  testWidgets('leaving the screen saves the time played', (tester) async {
    var now = Duration.zero;
    final store = CountingStore();
    await pumpGame(tester, wikipedia(), store: store, clock: () => now);

    now = const Duration(seconds: 42);
    await tester.pumpWidget(const SizedBox());
    expect(savedMs(store), 42000);
  });

  testWidgets('winning removes the saved game', (tester) async {
    final store = CountingStore();
    final puzzle = almostSolved();
    await pumpGame(tester, puzzle, store: store);
    expect(savedGameJson(store.values), isNotNull);

    await tester.tap(cell(firstEmptyCell));
    await tester.tap(digit(puzzle.solution[firstEmptyCell]));
    await tester.pumpAndSettle();
    expect(savedGameJson(store.values), isNull);

    // Leaving the finished game does not save it again.
    await tester.pumpWidget(const SizedBox());
    expect(savedGameJson(store.values), isNull);
  });
}
