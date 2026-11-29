import 'package:sudoku/core/sudoku/difficulty.dart';
import 'package:sudoku/core/sudoku/grid.dart';

/// A puzzle together with its unique solution.
final class Puzzle {
  const Puzzle({
    required this.givens,
    required this.solution,
    required this.difficulty,
    required this.seed,
  });

  /// The digits shown at the start; empty cells are 0.
  final Grid givens;

  /// The only solution of [givens].
  final Grid solution;

  final Difficulty difficulty;

  /// The seed this puzzle was generated from.
  final int seed;
}
