import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/app.dart';
import 'package:sudoku/features/game/puzzle_cache.dart';
import 'package:sudoku/services/key_value_store.dart';

import 'generate.dart';

/// Pumps [SudokuApp] with the given system locale and theme brightness,
/// storing data in [store] (empty memory by default) and making puzzles
/// with [generate].
Future<void> pumpApp(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  Brightness brightness = Brightness.light,
  KeyValueStore? store,
  GeneratePuzzle generate = generateForTests,
}) async {
  tester.platformDispatcher.localesTestValue = [locale];
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  await tester.pumpWidget(
    SudokuApp(store: store ?? MemoryKeyValueStore(), generate: generate),
  );
  await tester.pumpAndSettle();
}
