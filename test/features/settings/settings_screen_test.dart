import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/features/game/widgets/board.dart';
import 'package:sudoku/features/home/home_screen.dart';
import 'package:sudoku/features/settings/settings_controller.dart';
import 'package:sudoku/services/key_value_store.dart';

import '../../helpers/pump_app.dart';

Future<void> openSettings(
  WidgetTester tester, {
  String label = 'Settings',
}) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> tapOption(WidgetTester tester, String key) async {
  final option = find.byKey(ValueKey(key));
  await tester.scrollUntilVisible(option, 100);
  await tester.tap(option);
  await tester.pumpAndSettle();
}

/// Taps the app bar back button; unlike pageBack() it does not depend on
/// the English tooltip.
Future<void> goBack(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}

Brightness homeBrightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(HomeScreen))).brightness;

void main() {
  testWidgets('lists theme, language and mistakes options', (tester) async {
    await pumpApp(tester);
    await openSettings(tester);
    expect(find.text('Theme'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Same as system'), findsNWidgets(2));
    expect(find.text('Українська'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Show mistakes'), 100);
    expect(find.text('Show mistakes'), findsOneWidget);
  });

  testWidgets('the theme overrides the system and is remembered', (
    tester,
  ) async {
    final memory = MemoryKeyValueStore();
    await pumpApp(tester, store: memory);
    expect(homeBrightness(tester), Brightness.light);

    await openSettings(tester);
    await tapOption(tester, 'theme-dark');
    await goBack(tester);
    expect(homeBrightness(tester), Brightness.dark);
    expect(SettingsController(memory).themeMode, ThemeMode.dark);

    await openSettings(tester);
    await tapOption(tester, 'theme-system');
    await goBack(tester);
    expect(homeBrightness(tester), Brightness.light);
  });

  testWidgets('a dark system theme still allows forcing light', (tester) async {
    final memory = MemoryKeyValueStore();
    await SettingsController(memory).setThemeMode(ThemeMode.light);
    await pumpApp(tester, store: memory, brightness: Brightness.dark);
    expect(homeBrightness(tester), Brightness.light);
  });

  testWidgets('the language overrides the system language', (tester) async {
    await pumpApp(tester);
    await openSettings(tester);
    await tapOption(tester, 'language-uk');
    expect(find.text('Налаштування'), findsOneWidget);
    await goBack(tester);
    expect(find.text('Нова гра'), findsOneWidget);

    await openSettings(tester, label: 'Налаштування');
    await tapOption(tester, 'language-system');
    await goBack(tester);
    expect(find.text('New game'), findsOneWidget);
  });

  testWidgets('a saved language applies at start', (tester) async {
    final memory = MemoryKeyValueStore();
    await SettingsController(memory).setLanguage(AppLanguage.en);
    await pumpApp(tester, store: memory, locale: const Locale('uk'));
    expect(find.text('New game'), findsOneWidget);
  });

  testWidgets('turning off mistakes hides them on the board', (tester) async {
    await pumpApp(tester);
    await openSettings(tester);
    final toggle = find.byKey(const ValueKey('show-errors'));
    await tester.scrollUntilVisible(toggle, 100);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    await goBack(tester);

    await tester.tap(find.text('New game'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Easy'));
    await tester.pumpAndSettle();

    // Enter a wrong digit into the first empty cell.
    final cells = tester.widgetList<BoardCell>(find.byType(BoardCell)).toList();
    final empty = cells.indexWhere((cell) => cell.value == 0);
    await tester.tap(find.byKey(ValueKey('cell-$empty')));
    for (var digit = 1; digit <= 9; digit++) {
      await tester.tap(find.byKey(ValueKey('digit-$digit')));
      await tester.pump();
      final cell = tester.widget<BoardCell>(
        find.byKey(ValueKey('cell-$empty')),
      );
      expect(cell.isError, isFalse, reason: 'digit $digit');
    }
  });
}
