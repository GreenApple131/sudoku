import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/app.dart';
import 'package:sudoku/features/home/home_screen.dart';

Future<void> pumpApp(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  Brightness brightness = Brightness.light,
}) async {
  tester.platformDispatcher.localesTestValue = [locale];
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  await tester.pumpWidget(const SudokuApp());
  await tester.pumpAndSettle();
}

void main() {
  group('localization', () {
    testWidgets('uses English for an English system locale', (tester) async {
      await pumpApp(tester);
      expect(find.text('Sudoku'), findsOneWidget);
    });

    testWidgets('uses Ukrainian for a Ukrainian system locale', (
      tester,
    ) async {
      await pumpApp(tester, locale: const Locale('uk', 'UA'));
      expect(find.text('Судоку'), findsOneWidget);
    });

    testWidgets('falls back to English for an unsupported locale', (
      tester,
    ) async {
      await pumpApp(tester, locale: const Locale('de'));
      expect(find.text('Sudoku'), findsOneWidget);
    });
  });

  group('theme', () {
    Brightness brightnessOfHome(WidgetTester tester) =>
        Theme.of(tester.element(find.byType(HomeScreen))).brightness;

    testWidgets('follows a light system theme', (tester) async {
      await pumpApp(tester);
      expect(brightnessOfHome(tester), Brightness.light);
    });

    testWidgets('follows a dark system theme', (tester) async {
      await pumpApp(tester, brightness: Brightness.dark);
      expect(brightnessOfHome(tester), Brightness.dark);
    });
  });
}
