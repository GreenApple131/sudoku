// Walks through every screen on small and large displays with the system
// font at 100–200 %. Any overflow fails the test; the board and the digit
// buttons must stay fully visible.
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/features/game/widgets/action_bar.dart';
import 'package:sudoku/features/game/widgets/board.dart';
import 'package:sudoku/features/game/widgets/number_pad.dart';
import 'package:sudoku/features/stats/stats_store.dart';
import 'package:sudoku/services/key_value_store.dart';
import 'package:sudoku/theme/app_theme.dart';

import 'helpers/fake_ads.dart';
import 'helpers/pump_app.dart';
import 'helpers/pump_game.dart';
import 'helpers/puzzles.dart';

const sizes = {
  'small phone': Size(320, 568),
  'compact phone': Size(360, 640),
  'phone': Size(412, 915),
  'large phone': Size(448, 998),
  'foldable': Size(673, 841),
  'tablet': Size(800, 1280),
  // Android 16 ignores the portrait lock on large screens.
  'landscape tablet': Size(1280, 800),
};

const textScales = [1.0, 1.3, 2.0];

Finder byKey(String key) => find.byKey(ValueKey(key));

void setScreen(WidgetTester tester, Size size, double textScale) {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Scrolls to [finder] if needed, taps it and waits for animations.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    // Lazy lists build items only once they are scrolled near.
    await tester.scrollUntilVisible(finder, 100);
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  expect(finder.hitTestable(), findsOneWidget);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void expectPlayable(WidgetTester tester, Size screen) {
  final view = Offset.zero & screen;
  final board = tester.getRect(find.byType(Board));
  expect(board.width, moreOrLessEquals(board.height));
  expect(view.contains(board.topLeft), isTrue, reason: 'board $board');
  expect(
    view.contains(board.bottomRight - const Offset(1, 1)),
    isTrue,
    reason: 'board $board',
  );
  for (var digit = 1; digit <= 9; digit++) {
    final button = tester.getRect(byKey('digit-$digit'));
    expect(button.width, greaterThanOrEqualTo(AppTheme.minTapTarget));
    expect(button.height, greaterThanOrEqualTo(AppTheme.minTapTarget));
    expect(byKey('digit-$digit').hitTestable(), findsOneWidget);
  }
  for (final action in ['undo', 'erase', 'notes', 'hint']) {
    final button = byKey('action-$action');
    expect(button.hitTestable(), findsOneWidget);
    // The label is the last text; the hint's count comes before it.
    final label = find.descendant(of: button, matching: find.byType(Text)).last;
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: label, matching: find.byType(RichText)),
    );
    expect(paragraph.didExceedMaxLines, isFalse, reason: '$action label');
    final bounds = tester.getRect(button).inflate(0.5);
    final text = tester.getRect(label);
    expect(
      bounds.contains(text.topLeft) && bounds.contains(text.bottomRight),
      isTrue,
      reason: '$action label $text is outside $bounds',
    );
  }
}

void main() {
  for (final MapEntry(key: name, value: size) in sizes.entries) {
    for (final scale in textScales) {
      final label =
          '$name ${size.width.round()}×${size.height.round()}, '
          'font ${(scale * 100).round()} %';

      testWidgets('every screen fits: $label', (tester) async {
        setScreen(tester, size, scale);
        final store = MemoryKeyValueStore();
        final stats = StatsStore(store);
        await stats.recordStart(Difficulty.expert);
        await stats.recordWin(
          Difficulty.expert,
          const Duration(hours: 1, minutes: 2, seconds: 3),
        );
        final ads = FakeAdService(privacyOptionsRequired: true);
        await pumpApp(tester, store: store, ads: ads);

        await tapVisible(tester, find.text('New game'));
        await tapVisible(tester, find.text('Expert'));
        expectPlayable(tester, size);
        await tapVisible(tester, byKey('action-notes'));
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        await tapVisible(tester, find.text('New game'));
        await tapVisible(tester, byKey('replace-cancel'));
        await tapVisible(tester, byKey('home-continue'));
        expectPlayable(tester, size);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        await tapVisible(tester, find.text('Statistics'));
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        await tapVisible(tester, find.text('Settings'));
        await tapVisible(tester, byKey('show-errors'));
        await tapVisible(tester, byKey('privacy-options'));
        expect(ads.privacyOptionsShown, 1);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      });

      testWidgets('victory dialog fits: $label', (tester) async {
        final puzzle = almostSolved();
        await pumpGame(tester, puzzle, size: size);
        setScreen(tester, size, scale);
        await tester.pumpAndSettle();

        await tapVisible(tester, byKey('cell-$firstEmptyCell'));
        await tapVisible(
          tester,
          byKey('digit-${puzzle.solution[firstEmptyCell]}'),
        );

        expect(byKey('victory-new-game').hitTestable(), findsOneWidget);
      });
    }
  }

  testWidgets('controls stay compact on a landscape tablet', (tester) async {
    const size = Size(1280, 800);
    await pumpGame(tester, wikipedia(), size: size);

    final pad = tester.getRect(find.byType(NumberPad));
    final actions = tester.getRect(find.byType(ActionBar));
    for (final rect in [pad, actions]) {
      expect(rect.width, lessThanOrEqualTo(600));
      expect(rect.center.dx, moreOrLessEquals(size.width / 2));
    }
  });
}
