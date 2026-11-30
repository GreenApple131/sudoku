import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/features/game/video_hint.dart';
import 'package:sudoku/features/game/widgets/board.dart';
import 'package:sudoku/services/ads/ad_service.dart';

import '../../helpers/fake_ads.dart';
import '../../helpers/pump_game.dart';
import '../../helpers/puzzles.dart';

final hint = find.byKey(const ValueKey('action-hint'));
final watch = find.byKey(const ValueKey('watch-video'));
final dialog = find.byType(VideoHintDialog);
Finder cell(int index) => find.byKey(ValueKey('cell-$index'));

Game gameOf(WidgetTester tester) =>
    tester.widget<GameScreen>(find.byType(GameScreen)).game;

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Opens a game and uses up the free hints.
Future<FakeAdService> useFreeHints(
  WidgetTester tester, {
  FakeAdService? ads,
}) async {
  final fake = ads ?? FakeAdService();
  await pumpGame(tester, wikipedia(), ads: fake);
  for (var i = 0; i < Game.freeHints; i++) {
    await tap(tester, hint);
  }
  expect(gameOf(tester).hintsLeft, 0);
  return fake;
}

void main() {
  testWidgets('asks first; the video plays only after the player agrees', (
    tester,
  ) async {
    final ads = await useFreeHints(tester);

    await tap(tester, hint);

    expect(dialog, findsOneWidget);
    expect(find.text('Get a hint for a video?'), findsOneWidget);
    expect(
      find.text(
        'The free hints for this game are used up. Watch a short video to '
        'get one more.',
      ),
      findsOneWidget,
    );
    expect(ads.prepares, 0);
    expect(ads.shows, 0);
  });

  testWidgets('cancelling plays nothing and credits nothing', (tester) async {
    final ads = await useFreeHints(tester);

    await tap(tester, hint);
    await tap(tester, find.text('Cancel'));

    expect(dialog, findsNothing);
    expect(ads.shows, 0);
    expect(gameOf(tester).earnedHints, 0);
    expect(gameOf(tester).hintsUsed, Game.freeHints);
  });

  testWidgets('a watched video credits a hint and reveals the selected '
      'cell', (tester) async {
    final ads = await useFreeHints(tester);
    final game = gameOf(tester);
    final target = [
      for (var c = 0; c < 81; c++)
        if (game.canHintAt(c)) c,
    ].last;
    await tap(tester, cell(target));

    await tap(tester, hint);
    await tap(tester, watch);

    expect(ads.shows, 1);
    expect(dialog, findsNothing);
    expect(game.earnedHints, 1);
    expect(game.isHinted(target), isTrue);
    expect(
      tester.widget<BoardCell>(cell(target)).value,
      game.puzzle.solution[target],
    );
    // The next hint takes another video.
    expect(game.hintsLeft, 0);
    expect(
      find.descendant(of: hint, matching: find.byIcon(Icons.play_arrow)),
      findsOneWidget,
    );
  });

  testWidgets('closing the video early credits nothing, says why and lets '
      'the player try again', (tester) async {
    final ads = await useFreeHints(
      tester,
      ads: FakeAdService(outcome: RewardOutcome.closedEarly),
    );

    await tap(tester, hint);
    await tap(tester, watch);

    expect(gameOf(tester).earnedHints, 0);
    expect(gameOf(tester).hintsUsed, Game.freeHints);
    expect(dialog, findsOneWidget);
    expect(
      find.text('Watch the video to the end to get a hint.'),
      findsOneWidget,
    );

    ads.outcome = RewardOutcome.earned;
    await tap(tester, watch);

    expect(ads.shows, 2);
    expect(dialog, findsNothing);
    expect(gameOf(tester).earnedHints, 1);
  });

  final closers = <String, Future<void> Function(WidgetTester)>{
    'the cancel button': (tester) => tester.tap(find.text('Cancel')),
    'a tap outside': (tester) => tester.tapAt(const Offset(8, 8)),
  };
  for (final MapEntry(key: name, value: close) in closers.entries) {
    testWidgets('waits for the video to load; closing with $name meanwhile '
        'keeps it from playing', (tester) async {
      final ads = await useFreeHints(tester);
      ads.videoGate = Completer();

      await tap(tester, hint);
      await tester.tap(watch);
      await tester.pump();

      expect(find.bySemanticsLabel('Loading the video'), findsOneWidget);
      expect(tester.widget<FilledButton>(watch).onPressed, isNull);

      await close(tester);
      await tester.pump();
      ads.videoGate!.complete();
      await tester.pumpAndSettle();

      expect(dialog, findsNothing);
      expect(ads.shows, 0);
      expect(gameOf(tester).earnedHints, 0);
    });
  }

  group('the next video is loaded ahead', () {
    testWidgets('once the free hints run out, not before', (tester) async {
      final ads = FakeAdService();
      await pumpGame(tester, wikipedia(), ads: ads);
      for (var i = 0; i < Game.freeHints - 1; i++) {
        await tap(tester, hint);
      }
      expect(ads.preloads, 0);

      await tap(tester, hint);
      expect(ads.preloads, 1);

      // Moves that leave the hints alone do not ask again.
      await tap(tester, cell(firstEmptyCell));
      await tap(tester, find.byKey(const ValueKey('digit-1')));
      expect(ads.preloads, 1);
    });

    testWidgets('after every video', (tester) async {
      final ads = await useFreeHints(tester);
      final before = ads.preloads;

      await tap(tester, hint);
      await tap(tester, watch);

      expect(ads.preloads, before + 1);
    });

    testWidgets('when a game opens with no hints left', (tester) async {
      final game = Game.start(wikipedia());
      for (var i = 0; i < Game.freeHints; i++) {
        game.hint(nextInt: (_) => 0);
      }
      final ads = FakeAdService();
      await pumpGame(tester, game.puzzle, game: game, ads: ads);
      expect(ads.preloads, 1);
    });
  });
}
