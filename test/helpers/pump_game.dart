import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/app.dart';
import 'package:sudoku/core/sudoku/puzzle.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/features/game/game_controller.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/features/settings/settings_controller.dart';
import 'package:sudoku/l10n/app_localizations.dart';
import 'package:sudoku/services/key_value_store.dart';
import 'package:sudoku/theme/app_theme.dart';

import 'generate.dart';

/// Pumps a [GameScreen] for [puzzle] inside a localized app.
///
/// [showErrors] is applied through the settings, as the user would.
Future<void> pumpGame(
  WidgetTester tester,
  Puzzle puzzle, {
  Size size = const Size(412, 915),
  Brightness brightness = Brightness.light,
  bool showErrors = true,
  Clock? clock,
  KeyValueStore? store,
}) async {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
  final storage = store ?? MemoryKeyValueStore();
  if (!showErrors) await SettingsController(storage).setShowErrors(false);
  await tester.pumpWidget(
    AppProviders(
      store: storage,
      generate: generateForTests,
      child: MaterialApp(
        theme: brightness == Brightness.dark
            ? AppTheme.dark()
            : AppTheme.light(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: GameScreen(game: Game.start(puzzle), clock: clock),
      ),
    ),
  );
  await tester.pump();
}
