import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/app.dart';
import 'package:sudoku/services/key_value_store.dart';

/// Pumps [SudokuApp] with the given system locale and theme brightness,
/// storing data in [store] (empty memory by default).
Future<void> pumpApp(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  Brightness brightness = Brightness.light,
  KeyValueStore? store,
}) async {
  tester.platformDispatcher.localesTestValue = [locale];
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  await tester.pumpWidget(SudokuApp(store: store ?? MemoryKeyValueStore()));
  await tester.pumpAndSettle();
}
