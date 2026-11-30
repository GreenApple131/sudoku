// README: the game works fully without the internet. Ads need the network:
// without it the banner stays empty and the video is unavailable with a
// short explanation.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/core/sudoku/units.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/features/game/widgets/victory_dialog.dart';
import 'package:sudoku/services/ads/ad_service.dart';

import 'helpers/fake_ads.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_game.dart';
import 'helpers/puzzles.dart';

Finder byKey(String key) => find.byKey(ValueKey(key));

const unavailable =
    'The video is unavailable. Check your internet connection and try '
    'again later.';

/// Ads as they behave in airplane mode: the consent request never
/// answers, no banner arrives and no video loads.
FakeAdService offlineAds() => FakeAdService(videoReady: false)
  ..startGate = Completer()
  ..bannerLoaded = false;

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('no video: a short explanation, and nothing is credited', (
    tester,
  ) async {
    final ads = FakeAdService(videoReady: false);
    await pumpGame(tester, wikipedia(), ads: ads);
    for (var i = 0; i < Game.freeHints; i++) {
      await tap(tester, byKey('action-hint'));
    }

    await tap(tester, byKey('action-hint'));
    await tap(tester, byKey('watch-video'));

    // Said in the dialog: a message at the bottom would cover the digits.
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(unavailable),
      ),
      findsOneWidget,
    );
    final game = tester.widget<GameScreen>(find.byType(GameScreen)).game;
    expect(game.earnedHints, 0);
    expect(game.hintsUsed, Game.freeHints);
    expect(ads.shows, 0);

    // Trying again once the network is back.
    final preloads = ads.preloads;
    await tap(tester, find.text('Cancel'));
    expect(ads.preloads, preloads + 1);
    ads.videoReady = true;
    await tap(tester, byKey('action-hint'));
    await tap(tester, byKey('watch-video'));
    expect(game.earnedHints, 1);
  });

  testWidgets('a video that fails to show is explained the same way', (
    tester,
  ) async {
    await pumpGame(
      tester,
      wikipedia(),
      ads: FakeAdService(outcome: RewardOutcome.unavailable),
    );
    for (var i = 0; i < Game.freeHints; i++) {
      await tap(tester, byKey('action-hint'));
    }

    await tap(tester, byKey('action-hint'));
    await tap(tester, byKey('watch-video'));

    expect(find.text(unavailable), findsOneWidget);
    expect(
      tester.widget<GameScreen>(find.byType(GameScreen)).game.earnedHints,
      0,
    );
  });

  testWidgets('in airplane mode a whole game is played to victory', (
    tester,
  ) async {
    tester.view.physicalSize =
        const Size(412, 915) * tester.view.devicePixelRatio;
    addTearDown(tester.view.resetPhysicalSize);
    // Nothing may cover what the player taps, such as a message.
    WidgetController.hitTestWarningShouldBeFatal = true;
    addTearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);
    final ads = offlineAds();
    await pumpApp(tester, ads: ads);

    await tap(tester, find.text('New game'));
    await tap(tester, find.text('Easy'));
    final game = tester.widget<GameScreen>(find.byType(GameScreen)).game;

    // The banner's place is kept, empty.
    expect(find.byKey(FakeAdService.bannerKey), findsNothing);
    // Free hints still work; the next one has no video to offer.
    for (var i = 0; i < Game.freeHints; i++) {
      await tap(tester, byKey('action-hint'));
    }
    await tap(tester, byKey('action-hint'));
    await tap(tester, byKey('watch-video'));
    expect(find.text(unavailable), findsOneWidget);
    await tap(tester, find.text('Cancel'));

    for (var cell = 0; cell < Units.cellCount; cell++) {
      if (!game.isEditable(cell) || game.valueAt(cell) != 0) continue;
      await tester.tap(byKey('cell-$cell'));
      await tester.pump();
      await tester.tap(byKey('digit-${game.puzzle.solution[cell]}'));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.byType(VictoryDialog), findsOneWidget);
    expect(game.earnedHints, 0);
  });
}
