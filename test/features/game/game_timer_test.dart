import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoku/features/game/game.dart';
import 'package:sudoku/features/game/game_controller.dart';
import 'package:sudoku/features/game/widgets/game_timer.dart';

import '../../helpers/pump_game.dart';
import '../../helpers/puzzles.dart';

void main() {
  group('formatPlayTime', () {
    test('uses m:ss below an hour', () {
      expect(formatPlayTime(Duration.zero), '0:00');
      expect(formatPlayTime(const Duration(seconds: 65)), '1:05');
      expect(formatPlayTime(const Duration(minutes: 59, seconds: 59)), '59:59');
    });

    test('adds hours from one hour on', () {
      expect(
        formatPlayTime(const Duration(hours: 1, minutes: 1, seconds: 2)),
        '1:01:02',
      );
    });
  });

  group('controller timer', () {
    var now = Duration.zero;
    GameController controller({Duration elapsed = Duration.zero}) =>
        GameController(
          Game.start(wikipedia()),
          clock: () => now,
          elapsed: elapsed,
        );

    setUp(() => now = Duration.zero);

    test('starts paused', () {
      final timer = controller();
      now = const Duration(seconds: 10);
      expect(timer.isTimerRunning, isFalse);
      expect(timer.elapsed, Duration.zero);
    });

    test('counts only while running', () {
      final timer = controller()..resumeTimer();
      now = const Duration(seconds: 5);
      expect(timer.elapsed, const Duration(seconds: 5));

      timer.pauseTimer();
      now = const Duration(seconds: 100);
      expect(timer.elapsed, const Duration(seconds: 5));

      timer.resumeTimer();
      now = const Duration(seconds: 103);
      expect(timer.elapsed, const Duration(seconds: 8));
    });

    test('repeated resume or pause changes nothing', () {
      final timer = controller()..resumeTimer();
      now = const Duration(seconds: 5);
      timer.resumeTimer();
      now = const Duration(seconds: 7);
      expect(timer.elapsed, const Duration(seconds: 7));
      timer
        ..pauseTimer()
        ..pauseTimer();
      expect(timer.elapsed, const Duration(seconds: 7));
    });

    test('continues from an earlier elapsed time', () {
      final timer = controller(elapsed: const Duration(minutes: 3))
        ..resumeTimer();
      now = const Duration(seconds: 2);
      expect(timer.elapsed, const Duration(minutes: 3, seconds: 2));
    });
  });

  testWidgets('the screen shows play time and pauses it in the background', (
    tester,
  ) async {
    var now = Duration.zero;
    await pumpGame(tester, wikipedia(), clock: () => now);
    expect(find.text('0:00'), findsOneWidget);

    now = const Duration(seconds: 65);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1:05'), findsOneWidget);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    now = const Duration(minutes: 10);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1:05'), findsOneWidget);

    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    now = const Duration(minutes: 10, seconds: 10);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1:15'), findsOneWidget);
  });
}
