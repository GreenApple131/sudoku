import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sudoku/app.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/core/sudoku/digit_mask.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/features/game/saved_game_store.dart';
import 'package:sudoku/features/game/widgets/action_bar.dart';
import 'package:sudoku/features/game/widgets/board.dart';
import 'package:sudoku/features/settings/settings_controller.dart';
import 'package:sudoku/features/stats/stats_store.dart';
import 'package:sudoku/services/shared_preferences_store.dart';
import 'package:sudoku/services/storage_keys.dart';

import 'helpers/fake_ads.dart';
import 'helpers/generate.dart';
import 'helpers/puzzles.dart';

Finder cell(int index) => find.byKey(ValueKey('cell-$index'));
Finder digit(int value) => find.byKey(ValueKey('digit-$value'));
Finder action(String name) => find.byKey(ValueKey('action-$name'));

BoardCell cellWidget(WidgetTester tester, int index) =>
    tester.widget<BoardCell>(cell(index));

Future<void> tapAll(WidgetTester tester, List<Finder> finders) async {
  for (final finder in finders) {
    await tester.tap(finder);
    await tester.pump();
  }
}

void setLifecycle(WidgetTester tester, List<AppLifecycleState> states) {
  for (final state in states) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

/// Simulates the process being killed: copies what the platform stored
/// so far and starts a fresh app over the copy. Whatever the old app
/// writes while it is torn down goes to the old platform store, so it
/// cannot help the restored app.
Future<void> killAndRestart(WidgetTester tester) async {
  final before = await SharedPreferencesStore.open();
  final snapshot = <String, Object>{
    for (final key in StorageKeys.all) key: ?before.read(key),
  };

  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(snapshot);
  await tester.pumpWidget(const SizedBox());
  setLifecycle(tester, [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]);

  final store = await SharedPreferencesStore.open();
  await tester.pumpWidget(
    SudokuApp(store: store, ads: FakeAdService(), generate: generateForTests),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets(
    'after a forced close the game comes back with the same board, notes, '
    'time and hints',
    (tester) async {
      tester.view.physicalSize =
          const Size(412, 915) * tester.view.devicePixelRatio;
      addTearDown(tester.view.resetPhysicalSize);
      final puzzle = wikipedia();
      final solution = puzzle.solution;
      final wrong = solution[40] % 9 + 1;
      // Row 4, column 1: an empty cell for the hint.
      const hinted = 37;
      expect(puzzle.givens.isEmptyAt(hinted), isTrue);
      expect(puzzle.givens.isEmptyAt(40), isTrue);

      // An earlier session left a game with five minutes played.
      final store = await SharedPreferencesStore.open();
      await SavedGameStore(store)
          .save(Game.start(puzzle), const Duration(minutes: 5));
      await tester.pumpWidget(
        SudokuApp(
          store: store,
          ads: FakeAdService(),
          generate: generateForTests,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Notes, a correct digit, a wrong digit and a hint.
      await tapAll(tester, [cell(3), action('notes'), digit(1), digit(2)]);
      await tapAll(tester, [action('notes')]);
      await tapAll(tester, [
        cell(firstEmptyCell),
        digit(solution[firstEmptyCell]),
      ]);
      await tapAll(tester, [cell(40), digit(wrong)]);
      await tapAll(tester, [cell(hinted), action('hint')]);
      expect(cellWidget(tester, hinted).value, solution[hinted]);

      // The user leaves the app, then the system kills it.
      setLifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]);
      final savedTime = SavedGameStore(await SharedPreferencesStore.open())
          .load()!
          .elapsed;
      expect(savedTime, greaterThanOrEqualTo(const Duration(minutes: 5)));

      await killAndRestart(tester);

      expect(find.text('Continue'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Same board.
      for (var index = 0; index < 81; index++) {
        final expected = switch (index) {
          firstEmptyCell => solution[firstEmptyCell],
          40 => wrong,
          hinted => solution[hinted],
          _ => puzzle.givens[index],
        };
        expect(
          cellWidget(tester, index).value,
          expected,
          reason: 'cell $index',
        );
      }
      expect(cellWidget(tester, 40).isError, isTrue);

      // Same notes.
      expect(DigitMask.digits(cellWidget(tester, 3).notes), [1, 2]);

      // Same time.
      final screen = tester.widget<GameScreen>(find.byType(GameScreen));
      expect(screen.elapsed, savedTime);
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text('5:00')),
        findsOneWidget,
      );

      // Same hints: two left, and the hinted cell stays locked.
      expect(
        find.descendant(of: action('hint'), matching: find.text('2')),
        findsOneWidget,
      );
      await tapAll(tester, [cell(hinted)]);
      expect(tester.widget<ActionButton>(action('erase')).onPressed, isNull);

      // Undo history survives too: the last move was the wrong digit.
      await tapAll(tester, [action('undo')]);
      expect(cellWidget(tester, 40).value, 0);
    },
  );

  testWidgets('a hint earned with a video survives a forced close', (
    tester,
  ) async {
    tester.view.physicalSize =
        const Size(412, 915) * tester.view.devicePixelRatio;
    addTearDown(tester.view.resetPhysicalSize);
    final store = await SharedPreferencesStore.open();
    await SavedGameStore(store).save(Game.start(wikipedia()), Duration.zero);
    await tester.pumpWidget(
      SudokuApp(store: store, ads: FakeAdService(), generate: generateForTests),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    for (var i = 0; i < Game.freeHints + 1; i++) {
      await tester.tap(action('hint'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const ValueKey('watch-video')));
    await tester.pumpAndSettle();
    final game = tester.widget<GameScreen>(find.byType(GameScreen)).game;
    final hinted = [
      for (var c = 0; c < 81; c++)
        if (game.isHinted(c)) c,
    ];
    expect(hinted, hasLength(Game.freeHints + 1));

    // Killed right away, without going to the background first.
    await killAndRestart(tester);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    final restored = tester.widget<GameScreen>(find.byType(GameScreen)).game;
    expect(restored.earnedHints, 1);
    expect([
      for (var c = 0; c < 81; c++)
        if (restored.isHinted(c)) c,
    ], hinted);
    // The next hint still takes a video.
    expect(restored.hintsLeft, 0);
    expect(
      find.descendant(
        of: action('hint'),
        matching: find.byIcon(Icons.play_arrow),
      ),
      findsOneWidget,
    );
  });

  testWidgets('settings and statistics survive a forced close', (tester) async {
    final store = await SharedPreferencesStore.open();
    await SettingsController(store).setLanguage(AppLanguage.uk);
    await SettingsController(store).setThemeMode(ThemeMode.dark);
    await StatsStore(store).recordStart(Difficulty.hard);
    await tester.pumpWidget(
      SudokuApp(store: store, ads: FakeAdService(), generate: generateForTests),
    );
    await tester.pumpAndSettle();

    await killAndRestart(tester);

    expect(find.text('Нова гра'), findsOneWidget);
    final context = tester.element(find.text('Нова гра'));
    expect(Theme.of(context).brightness, Brightness.dark);
    await tester.tap(find.text('Статистика'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('stats-hard')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
  });
}
