import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/features/home/home_screen.dart';

import 'helpers/fake_ads.dart';
import 'helpers/pump_app.dart';

void main() {
  testWidgets('asks for ad consent once per launch', (tester) async {
    final ads = FakeAdService();
    await pumpApp(tester, ads: ads);
    expect(ads.starts, 1);

    // A new theme rebuilds the whole app.
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('theme-dark')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(ads.starts, 1);
  });

  group('ads do not delay the start', () {
    testWidgets('they start only once the home screen is shown', (
      tester,
    ) async {
      bool? homeShown;
      final ads = FakeAdService()
        ..onStart = () {
          homeShown = find.byType(HomeScreen).evaluate().isNotEmpty;
        };

      await pumpApp(tester, ads: ads);

      expect(homeShown, isTrue);
    });

    testWidgets('the app works while the consent request hangs', (
      tester,
    ) async {
      // Offline, the request may never answer.
      final ads = FakeAdService()..startGate = Completer();
      await pumpApp(tester, ads: ads);

      await tester.tap(find.text('New game'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Easy'));
      await tester.pumpAndSettle();

      expect(find.byType(GameScreen), findsOneWidget);
      expect(ads.startGate!.isCompleted, isFalse);
    });
  });
}
