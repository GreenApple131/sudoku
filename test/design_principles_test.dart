// Checks the design principles from README on every screen, in both themes:
// tap targets of at least 48 dp (board cells may be smaller), readable text
// contrast and a TalkBack label on everything tappable.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/features/game/widgets/action_bar.dart';
import 'package:sudoku/features/game/widgets/board.dart';
import 'package:sudoku/features/stats/stats_store.dart';
import 'package:sudoku/services/key_value_store.dart';

import 'helpers/fake_ads.dart';
import 'helpers/guidelines.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_game.dart';
import 'helpers/puzzles.dart';

Future<void> expectGuidelines(WidgetTester tester) async {
  final semantics = tester.ensureSemantics();
  await expectTapTargets(tester, except: find.byType(Board));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  // Every tappable element has a label for TalkBack.
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  semantics.dispose();
}

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder byKey(String key) => find.byKey(ValueKey(key));

void main() {
  for (final brightness in Brightness.values) {
    group('${brightness.name} theme', () {
      testWidgets('home', (tester) async {
        await pumpApp(tester, brightness: brightness);
        await expectGuidelines(tester);
      });

      testWidgets('difficulty sheet', (tester) async {
        await pumpApp(tester, brightness: brightness);
        await tapAndSettle(tester, find.text('New game'));
        await expectGuidelines(tester);
      });

      testWidgets('home with a saved game and the replace dialog', (
        tester,
      ) async {
        await pumpApp(tester, brightness: brightness);
        await tapAndSettle(tester, find.text('New game'));
        await tapAndSettle(tester, find.text('Easy'));
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(byKey('home-continue'), findsOneWidget);
        await expectGuidelines(tester);

        await tapAndSettle(tester, find.text('New game'));
        expect(byKey('replace-confirm'), findsOneWidget);
        await expectGuidelines(tester);
      });

      testWidgets('game in progress', (tester) async {
        await pumpGame(tester, wikipedia(), brightness: brightness);
        // A wrong digit, notes, a hint and the notes mode switched on.
        await tapAndSettle(tester, byKey('cell-$firstEmptyCell'));
        await tapAndSettle(tester, byKey('digit-5'));
        await tapAndSettle(tester, byKey('action-notes'));
        await tapAndSettle(tester, byKey('cell-3'));
        await tapAndSettle(tester, byKey('digit-1'));
        await tapAndSettle(tester, byKey('digit-2'));
        await tapAndSettle(tester, byKey('cell-5'));
        await tapAndSettle(tester, byKey('action-hint'));
        await tapAndSettle(tester, byKey('cell-$firstEmptyCell'));
        await expectGuidelines(tester);
      });

      testWidgets('video hint offer', (tester) async {
        await pumpGame(tester, wikipedia(), brightness: brightness);
        for (var i = 0; i < 3; i++) {
          await tapAndSettle(tester, byKey('action-hint'));
        }
        // The play sign on the hint button.
        await expectGuidelines(tester);
        await tapAndSettle(tester, byKey('action-hint'));
        expect(byKey('watch-video'), findsOneWidget);
        await expectGuidelines(tester);
      });

      testWidgets('game with completed digits', (tester) async {
        await pumpGame(
          tester,
          almostSolved(missing: [firstEmptyCell, 3, 40]),
          brightness: brightness,
        );
        await tapAndSettle(tester, byKey('cell-40'));
        await expectGuidelines(tester);
      });

      testWidgets('victory dialog', (tester) async {
        final puzzle = almostSolved();
        await pumpGame(tester, puzzle, brightness: brightness);
        await tapAndSettle(tester, byKey('cell-$firstEmptyCell'));
        await tapAndSettle(
          tester,
          byKey('digit-${puzzle.solution[firstEmptyCell]}'),
        );
        expect(byKey('victory-new-game'), findsOneWidget);
        await expectGuidelines(tester);
      });

      testWidgets('statistics', (tester) async {
        final store = MemoryKeyValueStore();
        final stats = StatsStore(store);
        await stats.recordStart(Difficulty.medium);
        await stats.recordWin(Difficulty.medium, const Duration(minutes: 9));
        await stats.recordStart(Difficulty.hard);
        await pumpApp(tester, brightness: brightness, store: store);
        await tapAndSettle(tester, find.text('Statistics'));
        await expectGuidelines(tester);
      });

      testWidgets('settings', (tester) async {
        await pumpApp(
          tester,
          brightness: brightness,
          ads: FakeAdService(privacyOptionsRequired: true),
        );
        await tapAndSettle(tester, find.text('Settings'));
        await expectGuidelines(tester);
        // The ad privacy options at the end of the list.
        await tester.drag(find.byType(ListView), const Offset(0, -2000));
        await tester.pumpAndSettle();
        expect(byKey('privacy-options'), findsOneWidget);
        await expectGuidelines(tester);
      });
    });
  }

  testWidgets('an unfinished game opens in one tap', (tester) async {
    await pumpApp(tester);
    await tapAndSettle(tester, find.text('New game'));
    await tapAndSettle(tester, find.text('Easy'));
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tapAndSettle(tester, byKey('home-continue'));

    expect(find.byType(GameScreen), findsOneWidget);
  });

  testWidgets('the board fills the width of a phone screen', (tester) async {
    await pumpGame(tester, wikipedia());

    final board = tester.getRect(find.byType(Board));
    expect(board.width, board.height);
    expect(board.width, greaterThanOrEqualTo(412 - 16));
  });

  testWidgets('the board sits right above the controls', (tester) async {
    await pumpGame(tester, wikipedia());

    final board = tester.getRect(find.byType(Board));
    final controls = tester.getRect(find.byType(ActionBar));
    expect(controls.top - board.bottom, lessThanOrEqualTo(16));
  });

  test('the app is locked to portrait', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:screenOrientation="portrait"'));
  });
}
