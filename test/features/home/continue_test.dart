import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/features/game/new_game.dart';
import 'package:sudoku/features/game/saved_game_store.dart';
import 'package:sudoku/features/home/home_screen.dart';
import 'package:sudoku/services/key_value_store.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/puzzles.dart';

final continueButton = find.byKey(const ValueKey('home-continue'));

/// A store holding a saved Wikipedia game with one digit entered.
Future<MemoryKeyValueStore> storeWithSavedGame() async {
  final memory = MemoryKeyValueStore();
  final game = Game.start(wikipedia())..enter(firstEmptyCell, 4);
  await SavedGameStore(memory).save(game, const Duration(minutes: 3));
  return memory;
}

void main() {
  testWidgets('no Continue without a saved game', (tester) async {
    await pumpApp(tester);
    expect(continueButton, findsNothing);
    expect(find.widgetWithText(FilledButton, 'New game'), findsOneWidget);
  });

  testWidgets('Continue restores the saved game and its time', (tester) async {
    await pumpApp(tester, store: await storeWithSavedGame());
    expect(continueButton, findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'New game'), findsOneWidget);

    await tester.tap(continueButton);
    await tester.pumpAndSettle();

    final screen = tester.widget<GameScreen>(find.byType(GameScreen));
    expect(screen.game.valueAt(firstEmptyCell), 4);
    expect(screen.elapsed, const Duration(minutes: 3));
    expect(find.text('3:00'), findsOneWidget);
  });

  testWidgets('Continue appears after leaving a game', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('New game'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Easy'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(continueButton, findsOneWidget);
  });

  group('replacing a saved game', () {
    testWidgets('asks first and keeps the game on cancel', (tester) async {
      final store = await storeWithSavedGame();
      await pumpApp(tester, store: store);

      await tester.tap(find.text('New game'));
      await tester.pumpAndSettle();
      expect(find.byType(ReplaceGameDialog), findsOneWidget);
      expect(find.text('Start a new game?'), findsOneWidget);
      expect(find.text('Your unfinished game will be lost.'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('replace-cancel')));
      await tester.pumpAndSettle();
      expect(find.byType(ReplaceGameDialog), findsNothing);
      expect(find.text('Choose difficulty'), findsNothing);
      expect(continueButton, findsOneWidget);
      expect(SavedGameStore(store).load()!.game.valueAt(firstEmptyCell), 4);
    });

    testWidgets('replaces the game after confirmation', (tester) async {
      final store = await storeWithSavedGame();
      await pumpApp(tester, store: store);

      await tester.tap(find.text('New game'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('replace-confirm')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hard'));
      await tester.pumpAndSettle();

      expect(find.byType(GameScreen), findsOneWidget);
      final saved = SavedGameStore(store).load()!;
      expect(saved.game.puzzle.difficulty.name, 'hard');
    });

    testWidgets('keeps the game if no level is chosen', (tester) async {
      final store = await storeWithSavedGame();
      await pumpApp(tester, store: store);

      await tester.tap(find.text('New game'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('replace-confirm')));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(continueButton, findsOneWidget);
      expect(SavedGameStore(store).load()!.game.valueAt(firstEmptyCell), 4);
    });
  });

  testWidgets('no Continue after winning', (tester) async {
    final memory = MemoryKeyValueStore();
    final puzzle = almostSolved();
    await SavedGameStore(memory).save(Game.start(puzzle), Duration.zero);
    await pumpApp(tester, store: memory);

    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cell-$firstEmptyCell')));
    await tester.tap(
      find.byKey(ValueKey('digit-${puzzle.solution[firstEmptyCell]}')),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10)); // close the victory dialog
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(continueButton, findsNothing);
  });
}
