import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/features/home/home_screen.dart';
import 'package:sudoku/features/settings/settings_screen.dart';
import 'package:sudoku/features/stats/stats_screen.dart';

import 'helpers/pump_app.dart';

void main() {
  group('new game', () {
    testWidgets('reaches the game screen in two taps', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.text('New game'));
      await tester.pumpAndSettle();
      expect(find.text('Choose difficulty'), findsOneWidget);
      for (final level in ['Easy', 'Medium', 'Hard', 'Expert']) {
        expect(find.text(level), findsOneWidget);
      }

      await tester.tap(find.text('Hard'));
      await tester.pumpAndSettle();

      final game = tester.widget<GameScreen>(find.byType(GameScreen));
      expect(game.game.puzzle.difficulty, Difficulty.hard);
      expect(find.widgetWithText(AppBar, 'Hard'), findsOneWidget);
    });

    testWidgets('opens a game for every difficulty', (tester) async {
      await pumpApp(tester);
      const labels = {
        Difficulty.easy: 'Easy',
        Difficulty.medium: 'Medium',
        Difficulty.hard: 'Hard',
        Difficulty.expert: 'Expert',
      };

      for (final MapEntry(key: difficulty, value: label) in labels.entries) {
        await tester.tap(find.text('New game'));
        await tester.pumpAndSettle();
        // After the first game, the unfinished one must be replaced.
        if (difficulty != Difficulty.easy) {
          await tester.tap(find.byKey(const ValueKey('replace-confirm')));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();

        final game = tester.widget<GameScreen>(find.byType(GameScreen));
        expect(game.game.puzzle.difficulty, difficulty);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.byType(GameScreen), findsNothing);
      }
    });

    testWidgets('stays on home when the sheet is dismissed', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.text('New game'));
      await tester.pumpAndSettle();
      // Tap the scrim above the sheet.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.text('Choose difficulty'), findsNothing);
      expect(find.byType(GameScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('shows difficulty names in Ukrainian', (tester) async {
      await pumpApp(tester, locale: const Locale('uk'));

      await tester.tap(find.text('Нова гра'));
      await tester.pumpAndSettle();

      expect(find.text('Оберіть складність'), findsOneWidget);
      for (final level in ['Легкий', 'Середній', 'Складний', 'Експерт']) {
        expect(find.text(level), findsOneWidget);
      }
    });
  });

  testWidgets('opens statistics and returns home', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Statistics'));
    await tester.pumpAndSettle();
    expect(find.byType(StatsScreen), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'Statistics'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(StatsScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('opens settings and returns home', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('home buttons are at least 48 dp tall', (tester) async {
    await pumpApp(tester);

    for (final label in ['New game', 'Statistics', 'Settings']) {
      final button = find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      );
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
    }
  });
}
