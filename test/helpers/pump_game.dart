import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/app.dart';
import 'package:sudoku/core/sudoku/puzzle.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/features/game/game_controller.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/features/settings/settings_controller.dart';
import 'package:sudoku/l10n/app_localizations.dart';
import 'package:sudoku/services/ads/ad_service.dart';
import 'package:sudoku/services/key_value_store.dart';
import 'package:sudoku/theme/app_theme.dart';

import 'fake_ads.dart';
import 'generate.dart';

/// Pumps a [GameScreen] for [puzzle], or for [game] when given, inside a
/// localized app.
///
/// [showErrors] is applied through the settings, as the user would. Ads
/// come from [ads], a [FakeAdService] by default.
Future<void> pumpGame(
  WidgetTester tester,
  Puzzle puzzle, {
  Size size = const Size(412, 915),
  Brightness brightness = Brightness.light,
  bool showErrors = true,
  Clock? clock,
  KeyValueStore? store,
  AdService? ads,
  Game? game,
}) async {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
  final storage = store ?? MemoryKeyValueStore();
  if (!showErrors) await SettingsController(storage).setShowErrors(false);
  await tester.pumpWidget(
    AppProviders(
      store: storage,
      ads: ads ?? FakeAdService(),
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
        home: GameScreen(game: game ?? Game.start(puzzle), clock: clock),
      ),
    ),
  );
  await tester.pump();
}
