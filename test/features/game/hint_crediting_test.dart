// README: one more hint is available for a voluntary video and is credited
// only after the reward. Checked with a fake ad service.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/core/sudoku/units.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/services/ads/ad_service.dart';
import 'package:sudoku/services/key_value_store.dart';

import '../../helpers/fake_ads.dart';
import '../../helpers/pump_game.dart';
import '../../helpers/puzzles.dart';
import '../../helpers/stores.dart';

final hint = find.byKey(const ValueKey('action-hint'));
final watch = find.byKey(const ValueKey('watch-video'));
Finder cell(int index) => find.byKey(ValueKey('cell-$index'));

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Game gameOf(WidgetTester tester) =>
    tester.widget<GameScreen>(find.byType(GameScreen)).game;

List<int> hintedCells(Game game) => [
  for (var c = 0; c < Units.cellCount; c++)
    if (game.isHinted(c)) c,
];

/// The earned hints in the saved game.
int savedEarnedHints(MemoryKeyValueStore store) {
  final game = savedGameJson(store.values)!['game']! as Map<String, Object?>;
  return game['earnedHints']! as int;
}

/// Opens a game saving to [store] and uses up the free hints.
Future<void> useFreeHints(
  WidgetTester tester,
  FakeAdService ads,
  MemoryKeyValueStore store,
) async {
  await pumpGame(tester, wikipedia(), ads: ads, store: store);
  for (var i = 0; i < Game.freeHints; i++) {
    await tap(tester, hint);
  }
  expect(gameOf(tester).hintsLeft, 0);
}

void main() {
  group('no reward, no hint, when', () {
    final cases = <String, FakeAdService Function()>{
      'the player closes the video early': () =>
          FakeAdService(outcome: RewardOutcome.closedEarly),
      'no video loads': () => FakeAdService(videoReady: false),
      'the video fails to show': () =>
          FakeAdService(outcome: RewardOutcome.unavailable),
    };
    for (final MapEntry(key: name, value: makeAds) in cases.entries) {
      testWidgets(name, (tester) async {
        final store = MemoryKeyValueStore();
        await useFreeHints(tester, makeAds(), store);
        final before = hintedCells(gameOf(tester));

        await tap(tester, hint);
        await tap(tester, watch);
        await tap(tester, find.text('Cancel'));

        final game = gameOf(tester);
        expect(game.earnedHints, 0);
        expect(game.hintsLeft, 0);
        expect(hintedCells(game), before);
        expect(savedEarnedHints(store), 0);
      });
    }

    testWidgets('the player declines the video', (tester) async {
      final ads = FakeAdService();
      final store = MemoryKeyValueStore();
      await useFreeHints(tester, ads, store);

      await tap(tester, hint);
      await tap(tester, find.text('Cancel'));

      expect(ads.prepares, 0);
      expect(ads.shows, 0);
      expect(gameOf(tester).earnedHints, 0);
      expect(savedEarnedHints(store), 0);
    });
  });

  testWidgets('each watched video credits exactly one hint', (tester) async {
    final ads = FakeAdService();
    await useFreeHints(tester, ads, MemoryKeyValueStore());

    for (var video = 1; video <= 2; video++) {
      await tap(tester, hint);
      await tap(tester, watch);

      final game = gameOf(tester);
      expect(ads.shows, video);
      expect(game.earnedHints, video);
      expect(game.hintsUsed, Game.freeHints + video);
      expect(game.hintsLeft, 0);
    }
  });

  testWidgets('the credited hint is saved at once', (tester) async {
    final store = MemoryKeyValueStore();
    await useFreeHints(tester, FakeAdService(), store);

    await tap(tester, hint);
    await tap(tester, watch);

    expect(savedEarnedHints(store), 1);
    final saved = Game.fromJson(savedGameJson(store.values)!['game']);
    expect(hintedCells(saved), hintedCells(gameOf(tester)));
    expect(saved.hintsUsed, Game.freeHints + 1);
  });

  testWidgets('with a given selected, the hint goes to a cell that needs '
      'one', (tester) async {
    await useFreeHints(tester, FakeAdService(), MemoryKeyValueStore());
    final game = gameOf(tester);
    expect(game.isGiven(0), isTrue);
    await tap(tester, cell(0));
    final before = hintedCells(game);

    await tap(tester, hint);
    await tap(tester, watch);

    final added = hintedCells(game).toSet().difference(before.toSet());
    expect(added, hasLength(1));
    final revealed = added.single;
    expect(game.valueAt(revealed), game.puzzle.solution[revealed]);
    expect(game.isHinted(0), isFalse);
  });
}
