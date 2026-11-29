import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/app.dart';
import 'package:sudoku/core/sudoku/puzzle.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/features/game/game_controller.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/l10n/app_localizations.dart';
import 'package:sudoku/services/key_value_store.dart';
import 'package:sudoku/theme/app_theme.dart';

/// Pumps a [GameScreen] for [puzzle] inside a localized app.
Future<void> pumpGame(
  WidgetTester tester,
  Puzzle puzzle, {
  Size size = const Size(412, 915),
  bool showErrors = true,
  Clock? clock,
  KeyValueStore? store,
}) async {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    AppProviders(
      store: store ?? MemoryKeyValueStore(),
      child: MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: GameScreen(
          game: Game.start(puzzle),
          showErrors: showErrors,
          clock: clock,
        ),
      ),
    ),
  );
  await tester.pump();
}
