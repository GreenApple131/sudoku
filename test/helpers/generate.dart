import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/core/sudoku/generator.dart';
import 'package:sudoku/core/sudoku/puzzle.dart';

final Map<Difficulty, Puzzle> _made = {};

/// Generates on the test's own isolate, which widget tests can wait for,
/// and reuses one puzzle per level so that tests stay fast.
Future<Puzzle> generateForTests(Difficulty difficulty, int seed) async =>
    _made[difficulty] ??= Generator.generate(
      difficulty,
      seed: difficulty.index,
    );
