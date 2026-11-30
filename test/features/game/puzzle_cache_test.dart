import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/core/sudoku/generator.dart';
import 'package:sudoku/core/sudoku/puzzle.dart';
import 'package:sudoku/features/game/puzzle_cache.dart';

/// Records requests; answers them at once, on demand, or with an error.
final class FakeGenerator {
  FakeGenerator({this.manual = false, this.error});

  /// Leaves requests open until [finish] is called.
  final bool manual;

  /// Fails every request with this error.
  final Object? error;

  final List<({Difficulty difficulty, int seed})> calls = [];
  final List<Completer<Puzzle>> _open = [];

  int get openCount => _open.where((c) => !c.isCompleted).length;

  Future<Puzzle> call(Difficulty difficulty, int seed) {
    calls.add((difficulty: difficulty, seed: seed));
    if (error case final error?) return Future.error(error);
    final puzzle = Generator.generate(difficulty, seed: seed);
    if (!manual) return Future.value(puzzle);
    final completer = Completer<Puzzle>();
    _open.add(completer);
    return completer.future.then((_) => puzzle);
  }

  /// Answers the oldest open request.
  void finish() => _open
      .firstWhere((c) => !c.isCompleted)
      .complete(Generator.generate(Difficulty.easy, seed: 0));
}

/// Lets pending futures and their callbacks run.
Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  test('fill prepares every level, one at a time', () async {
    final generator = FakeGenerator(manual: true);
    final cache = PuzzleCache(generate: generator.call);

    final filled = cache.fill();
    for (final difficulty in Difficulty.values) {
      await settle();
      expect(generator.openCount, 1, reason: 'one level at a time');
      expect(generator.calls.last.difficulty, difficulty);
      generator.finish();
    }
    await filled;

    expect(Difficulty.values.every(cache.isReady), isTrue);
    expect(generator.calls, hasLength(4));
  });

  test('take hands out the ready puzzle and prepares the next', () async {
    final generator = FakeGenerator();
    final cache = PuzzleCache(generate: generator.call);
    await cache.fill();
    final prepared = generator.calls.singleWhere(
      (call) => call.difficulty == Difficulty.hard,
    );

    final puzzle = await cache.take(Difficulty.hard);

    expect(puzzle.difficulty, Difficulty.hard);
    expect(puzzle.seed, prepared.seed);
    await settle();
    expect(generator.calls, hasLength(5));
    expect(generator.calls.last.difficulty, Difficulty.hard);
    expect(cache.isReady(Difficulty.hard), isTrue);
  });

  test('take generates a puzzle when none is ready', () async {
    final generator = FakeGenerator();
    final cache = PuzzleCache(generate: generator.call);

    final puzzle = await cache.take(Difficulty.expert);

    expect(puzzle.difficulty, Difficulty.expert);
    expect(generator.calls.first.difficulty, Difficulty.expert);
  });

  test(
    'take waits for a puzzle on its way instead of making another',
    () async {
      final generator = FakeGenerator(manual: true);
      final cache = PuzzleCache(generate: generator.call);
      cache.fill().ignore();
      await settle();
      expect(generator.calls.single.difficulty, Difficulty.easy);

      final taken = cache.take(Difficulty.easy);
      await settle();
      expect(generator.calls, hasLength(1));
      generator.finish();
      final puzzle = await taken;

      expect(puzzle.difficulty, Difficulty.easy);
      expect(puzzle.seed, generator.calls.first.seed);
    },
  );

  test('consecutive games get different puzzles', () async {
    final generator = FakeGenerator();
    final cache = PuzzleCache(generate: generator.call, random: Random(1));

    final first = await cache.take(Difficulty.medium);
    await settle();
    final second = await cache.take(Difficulty.medium);

    expect(second.seed, isNot(first.seed));
    expect(second.givens, isNot(first.givens));
  });

  test('a failing background generator does not stop a new game', () async {
    final generator = FakeGenerator(error: StateError('isolate died'));
    final cache = PuzzleCache(generate: generator.call);

    await cache.fill();
    expect(Difficulty.values.any(cache.isReady), isFalse);

    final puzzle = await cache.take(Difficulty.medium);
    expect(puzzle.difficulty, Difficulty.medium);
    expect(puzzle.givens.filledCount, inInclusiveRange(30, 37));
  });

  test('generates in a background isolate', () async {
    final puzzle = await generateInBackground(Difficulty.hard, 42);
    final expected = Generator.generate(Difficulty.hard, seed: 42);

    expect(puzzle.difficulty, Difficulty.hard);
    expect(puzzle.seed, 42);
    expect(puzzle.givens, expected.givens);
    expect(puzzle.solution, expected.solution);
  });
}
