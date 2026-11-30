import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/core/sudoku/generator.dart';
import 'package:sudoku/core/sudoku/puzzle.dart';
import 'package:sudoku/features/game/game_screen.dart';
import 'package:sudoku/features/home/home_screen.dart';

import '../../helpers/pump_app.dart';

typedef Call = ({Difficulty difficulty, int seed, bool homeShown});

void main() {
  late List<Call> calls;

  Future<Puzzle> recordingGenerator(Difficulty difficulty, int seed) async {
    calls.add((
      difficulty: difficulty,
      seed: seed,
      homeShown: find.byType(HomeScreen).evaluate().isNotEmpty,
    ));
    return Generator.generate(difficulty, seed: seed);
  }

  setUp(() => calls = []);

  testWidgets('prepares every level once the home screen is shown', (
    tester,
  ) async {
    await pumpApp(tester, generate: recordingGenerator);

    expect([for (final call in calls) call.difficulty], Difficulty.values);
    expect(calls.every((call) => call.homeShown), isTrue);
  });

  testWidgets('a new game opens the prepared puzzle and prepares another', (
    tester,
  ) async {
    await pumpApp(tester, generate: recordingGenerator);
    final prepared = calls.singleWhere(
      (call) => call.difficulty == Difficulty.hard,
    );

    await tester.tap(find.text('New game'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hard'));
    await tester.pumpAndSettle();

    final game = tester.widget<GameScreen>(find.byType(GameScreen)).game;
    expect(game.puzzle.difficulty, Difficulty.hard);
    expect(game.puzzle.seed, prepared.seed);
    expect(calls, hasLength(5));
    expect(calls.last.difficulty, Difficulty.hard);
    expect(calls.last.seed, isNot(prepared.seed));
  });
}
